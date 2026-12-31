-- Lumen - Reactions.lua
-- Things Lumen does in response to you.
--   Hovering: the ring grows over things you can click, and takes on a colour
--   for enemies, neutral creatures and friends.
--   Key pings: hold Shift, Ctrl or Alt and Lumen shows you where your cursor is.
-- The settings page draws its picture with the same code (StepReaction and
-- BuildPings), so what you see there is what you get.
local ADDON, ns = ...
local MEDIA = ns.MEDIA
local host = ns.host
local min, max, sin, exp, pi, pcall, type = math.min, math.max, math.sin, math.exp, math.pi, pcall, type

------------------------------------------------------------------------
-- What's under the cursor. The game can lock what it says about a unit
-- (Forever does this in combat for some things), and a locked value can't be
-- tested or compared, so every answer is tried first. nil means "can't tell".
------------------------------------------------------------------------
local function Locked(v) return issecretvalue ~= nil and issecretvalue(v) and true or false end
local function Test(v) if v then return true end return false end
local function AddZero(v) return v + 0 end

local function Truth(f, ...)
    if type(f) ~= "function" then return nil end
    local ok, v = pcall(f, ...)
    if not ok or Locked(v) then return nil end
    ok, v = pcall(Test, v)
    if ok then return v end
end

-- "enemy", "neutral", "friend", or nil when the game won't say
local function Standing()
    if type(UnitReaction) == "function" then
        local ok, n = pcall(UnitReaction, "mouseover", "player")
        if ok and not Locked(n) then ok, n = pcall(AddZero, n) else ok = false end
        if ok then return n <= 3 and "enemy" or n == 4 and "neutral" or "friend" end
    end
    local enemy = Truth(UnitIsEnemy, "player", "mouseover")
    if enemy then return "enemy" end
    local friend = Truth(UnitIsFriend, "player", "mouseover")
    if friend then return "friend" end
    if enemy == false and friend == false then return "neutral" end
end

local function ButtonUnderMouse()
    local f
    if GetMouseFoci then f = GetMouseFoci()[1] elseif GetMouseFocus then f = GetMouseFocus() end
    if not f or f == WorldFrame or (f.IsForbidden and f:IsForbidden()) then return false end
    return f:IsObjectType("Button") and f:IsEnabled() and true or false
end

-- what the game says about people's standing, for /lumen report and the settings page
local seen = { calm = { ok = 0, locked = 0 }, combat = { ok = 0, locked = 0 } }
ns.hoverSeen = seen

-- Returns "enemy", "neutral", "friend", "object" (clickable, but nobody's
-- side), "ui", or nil for nothing. Nameplates and unit frames count as the
-- unit they show.
local tipFromUnit, lastKind = false, nil
local function Hovered(h)
    if Truth(UnitExists, "mouseover") then
        tipFromUnit = true
        -- a corpse is something to loot, not an enemy
        if Truth(UnitIsDead, "mouseover") and not Truth(UnitIsPlayer, "mouseover") then return "object" end
        local kind = Standing()
        if h.colour and (kind or "locked") ~= lastKind then
            local s = InCombatLockdown() and seen.combat or seen.calm
            if kind then s.ok = s.ok + 1 else s.locked = s.locked + 1 end
        end
        lastKind = kind or "locked"
        return kind or "object"
    end
    lastKind = nil
    -- herbs, chests, mailboxes: the world tooltip is up and it isn't a unit's.
    -- A unit's tooltip lingers as it fades, so it doesn't count until it's gone.
    if GameTooltip and Truth(GameTooltip.IsShown, GameTooltip) then
        if tipFromUnit then
            local ok, name = pcall(GameTooltip.GetUnit, GameTooltip)
            if ok and not Locked(name) and name == nil then tipFromUnit = false end
        end
        if not tipFromUnit then
            local ok, owner = pcall(GameTooltip.GetOwner, GameTooltip)
            if ok and owner == UIParent and ns.OverWorld() then return "object" end
        end
    else
        tipFromUnit = false
    end
    if h.ui then
        local ok, over = pcall(ButtonUnderMouse)
        if ok and over then return "ui" end
    end
end
ns.Hovered = function() return Hovered(ns.db.hover) end

------------------------------------------------------------------------
-- Holding a key
------------------------------------------------------------------------
ns.PING_KEYS = { { "shift", "Shift" }, { "ctrl", "Ctrl" }, { "alt", "Alt" } }
ns.PING_EFFECTS = { "ping", "light", "lines" }
local HELD = { shift = "IsShiftKeyDown", ctrl = "IsControlKeyDown", alt = "IsAltKeyDown" }

local held = { shift = 0, ctrl = 0, alt = 0 }
local effects = {}                       -- the effects being asked for right now

local function Typing()                  -- capital letters in chat aren't a ping
    if not GetCurrentKeyBoardFocus then return false end
    local ok, f = pcall(GetCurrentKeyBoardFocus)
    return ok and f ~= nil
end

-- Called first thing each frame. True while a held key is showing something,
-- so it can wake Lumen up after fading out when idle.
function ns.KeysTick(elapsed)
    local k = ns.db.keys
    local any = false
    for _, e in ipairs(ns.PING_EFFECTS) do effects[e] = false end
    local typing
    for key, fn in pairs(HELD) do
        if k.enabled and k[key] ~= "none" and Truth(_G[fn]) then
            if typing == nil then typing = Typing() end
            held[key] = typing and 0 or held[key] + elapsed
            if held[key] > 0 and held[key] >= k.hold and effects[k[key]] ~= nil then effects[k[key]] = true; any = true end
        else
            held[key] = 0
        end
    end
    return any
end

------------------------------------------------------------------------
-- Easing in and out. s is a reaction in progress: how far the ring has grown
-- and coloured (0 to 1), and how strongly each ping shows.
------------------------------------------------------------------------
function ns.NewReaction() return { grow = 0, tint = 0, r = 1, g = 1, b = 1, ping = 0, light = 0, lines = 0, at = 0, pop = 0 } end

local PREFIX = { enemy = "e_", neutral = "n_", friend = "f_" }
function ns.HoverColour(h, kind)
    local x = PREFIX[kind]
    if x then return h[x .. "r"], h[x .. "g"], h[x .. "b"] end
end

-- grow: true to grow; kind: whose colour to take, or nil; want: { ping =, light =, lines = }
function ns.StepReaction(s, h, elapsed, grow, kind, want)
    local e = 1 - exp(-elapsed * 16)
    s.grow = s.grow + ((grow and 1 or 0) - s.grow) * e
    if s.grow < 0.003 then s.grow = 0 end
    local r, g, b = ns.HoverColour(h, kind)
    s.pop = max(0, s.pop - elapsed * 3)
    if r and kind ~= s.kind then                          -- a red ring turning red needs something more
        local mr, mg, mb = ns.RingColor()
        if (mr - r) ^ 2 + (mg - g) ^ 2 + (mb - b) ^ 2 < 0.2 then s.pop = 0.9 end
    end
    s.kind = kind
    if r then
        if s.tint < 0.02 then s.r, s.g, s.b = r, g, b             -- nothing showing yet: start from the right colour
        else s.r, s.g, s.b = s.r + (r - s.r) * e, s.g + (g - s.g) * e, s.b + (b - s.b) * e end
    end
    s.tint = s.tint + ((r and 1 or 0) - s.tint) * e
    if s.tint < 0.003 then s.tint = 0 end
    for _, k in ipairs(ns.PING_EFFECTS) do
        local on = want and want[k]
        s[k] = s[k] + ((on and 1 or 0) - s[k]) * (1 - exp(-elapsed * (on and 18 or 9)))
        if s[k] < 0.01 then s[k] = 0 end
    end
    s.at = s.ping > 0 and s.at + elapsed or 0
end

------------------------------------------------------------------------
-- Drawing the pings
------------------------------------------------------------------------
local WHITE = "Interface\\Buttons\\WHITE8X8"

function ns.BuildPings(parent)
    local function New(layer, sub, path, add)
        local t = parent:CreateTexture(nil, layer, nil, sub)
        t:SetTexture(path)
        if add then t:SetBlendMode("ADD") end
        t:Hide()
        return t
    end
    local glow = New("BACKGROUND", -4, MEDIA .. "p_glow", true)
    local core = New("BACKGROUND", -3, MEDIA .. "p_glow", true)
    local rings = { New("ARTWORK", -1, MEDIA .. "ring_classic"), New("ARTWORK", -1, MEDIA .. "ring_classic") }
    local lines = {}
    for i = 1, 4 do                                       -- left, right, up, down
        lines[i] = { glow = New("BORDER", -2, MEDIA .. "fx_beam", true), core = New("BORDER", -1, WHITE) }
        if i > 2 then lines[i].glow:SetTexCoord(0, 0, 1, 0, 0, 1, 1, 1) end      -- the beam turned on its side
    end
    local P = {}
    local shown = false

    function P.Hide()
        if not shown then return end
        shown = false
        glow:Hide(); core:Hide(); rings[1]:Hide(); rings[2]:Hide()
        for _, l in ipairs(lines) do l.glow:Hide(); l.core:Hide() end
    end

    -- x, y: the ring's middle from `anchor`'s `point`. radius: the ring's.
    -- outer: the outermost ring's. scale: how much bigger than life (the
    -- settings picture). L, R, U, D: how far the lines run.
    function P.Draw(s, anchor, point, x, y, radius, outer, scale, L, R, U, D, r, g, b, alpha)
        if alpha <= 0.01 or (s.ping == 0 and s.light == 0 and s.lines == 0) then P.Hide() return end
        shown = true
        local function Put(t, w, h, px, py, a)
            t:ClearAllPoints()
            t:SetPoint("CENTER", anchor, point, px, py)
            t:SetSize(w, h)
            t:SetVertexColor(r, g, b, a * alpha)
            t:Show()
        end
        -- light: a glow that only ever brightens what's under it
        if s.light > 0 then
            local d = max(outer * 5, 260 * scale)
            Put(glow, d, d, x, y, 0.42 * s.light)
            Put(core, d * 0.5, d * 0.5, x, y, 0.22 * s.light)
        else
            glow:Hide(); core:Hide()
        end
        -- ping: rings closing in on the cursor, one after another
        local reach = max(radius * 4, 110 * scale)
        for i, t in ipairs(rings) do
            local at = s.at - (i - 1) * 0.45
            if s.ping > 0 and at >= 0 then
                local k = (at % 0.9) / 0.9
                local d = 2 * (radius + (1 - k) * (1 - k) * reach) / ns.RING_FRACTION
                Put(t, d, d, x, y, 0.95 * s.ping * sin(pi * min(1, k * 1.05)))
            else
                t:Hide()
            end
        end
        -- lines: crosshairs from the rings to the edges
        if s.lines > 0 then
            local gap = outer + 7 * scale
            for i, far in ipairs({ L, R, U, D }) do
                local l, len = lines[i], far - gap
                if len > 1 then
                    local mid = gap + len / 2
                    local px = x + (i == 1 and -mid or i == 2 and mid or 0)
                    local py = y + (i == 3 and mid or i == 4 and -mid or 0)
                    if i <= 2 then
                        Put(l.glow, len, 11, px, py, 0.4 * s.lines); Put(l.core, len, 1.6, px, py, 0.9 * s.lines)
                    else
                        Put(l.glow, 11, len, px, py, 0.4 * s.lines); Put(l.core, 1.6, len, px, py, 0.9 * s.lines)
                    end
                else
                    l.glow:Hide(); l.core:Hide()
                end
            end
        else
            for _, l in ipairs(lines) do l.glow:Hide(); l.core:Hide() end
        end
    end
    return P
end

-- the outermost ring that's on, as a radius
function ns.OuterRadius(D)
    local r = ns.RingSize(D) / 2
    if D.gcd.placement ~= "inside" and ns.GCDOrbitUsed(D) then r = max(r, ns.GCDDiameter(D) / 2) end
    if D.swing.enabled then r = max(r, ns.SwingDiameter(D) / 2) end
    if D.power.enabled then r = max(r, ns.PowerRadius(D) + 8) end
    return r
end

------------------------------------------------------------------------
-- On your cursor, once per frame, before anything else is drawn
------------------------------------------------------------------------
local live = ns.NewReaction()
local pings = ns.BuildPings(host)
ns.reaction = live

function ns.UpdateReactions(self, x, y, elapsed, show, visAlpha)
    local db = ns.db
    local h = db.hover
    local over = show and (h.grow or h.colour) and Hovered(h) or nil
    ns.StepReaction(live, h, elapsed, over and h.grow, h.colour and over or nil, show and effects or nil)
    ns.SetHover(1 + live.grow * h.by / 100, live.tint, live.r, live.g, live.b, h.trail, live.pop)
    local r, g, b = ns.Tint(false, ns.RingColor())
    pings.Draw(live, self, "BOTTOMLEFT", x, y, ns.RingSize(db) / 2, ns.OuterRadius(db), 1,
        x, self:GetWidth() - x, self:GetHeight() - y, y, r, g, b, visAlpha)
end
