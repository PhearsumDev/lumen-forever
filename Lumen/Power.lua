-- Lumen - Power.lua
-- Resource pips: your power (rage, energy, mana...) as an arc under the
-- cursor, and combo points as pips across the top, just outside the other
-- rings.
--
-- Forever doesn't let addons read your power, only draw it: the number is
-- locked, but the game's own bars still accept it. So the arc is a status
-- bar with an arc-shaped texture, and each pip is a tiny bar that's full when
-- you have at least that many points. Combo points can be read, so they also
-- glow and pulse once when you reach the most you can have.
local ADDON, ns = ...
local MEDIA = ns.MEDIA
local host = ns.host
local GetTime, pcall, cos, sin, pi, max, min = GetTime, pcall, math.cos, math.sin, math.pi, math.max, math.min

local COMBO = (Enum and Enum.PowerType and Enum.PowerType.ComboPoints) or 4
local ARC = { "pw_arc1", "pw_arc2", "pw_arc3" }
local PIP = { "pw_dot", "pw_diamond", "pw_bar" }
local PIP_SIZE = { 7, 9, 11 }
local MAX_PIPS = 7

-- colours for "By type": the game's own power colours, made a little easier to see
local TYPE_COLOUR = {
    [0] = { 0.30, 0.58, 1.00 },   -- mana
    [1] = { 1.00, 0.27, 0.22 },   -- rage
    [2] = { 1.00, 0.55, 0.25 },   -- focus
    [3] = { 1.00, 0.80, 0.25 },   -- energy (warmer than pure yellow, so a yellow class ring doesn't swallow it)
    [6] = { 0.00, 0.82, 1.00 },   -- runic power
}
local OTHER_COLOUR = { 0.80, 0.80, 0.85 }
local COMBO_COLOUR = { 1.00, 0.47, 0.24 }
ns.POWER_TYPE_COLOUR, ns.COMBO_COLOUR = TYPE_COLOUR, COMBO_COLOUR

local function Call(f, ...)
    if type(f) ~= "function" then return nil end
    local ok, a, b = pcall(f, ...)
    if ok then return a, b end
end

local function Num(v)
    if v == nil then return nil end
    local ok, n = pcall(function() return v + 0 end)
    if ok and type(n) == "number" then return n end
end

local classFile
local function Class()
    if not classFile then
        local _, file = Call(UnitClass, "player")
        if type(file) == "string" then classFile = file end
    end
    return classFile
end

-- the power type when it can't be read: what this class starts with
local CLASS_POWER = { WARRIOR = 1, ROGUE = 3 }
local function PowerType()
    local t = Num((Call(UnitPowerType, "player")))
    if t then return t, true end
    return CLASS_POWER[Class() or ""] or 0, false
end

local function UsesCombo(ptype)
    local c = Class()
    return c == "ROGUE" or (c == "DRUID" and ptype == 3)
end
ns.PowerUsesCombo = function() return UsesCombo((PowerType())) end
ns.PowerType = PowerType

local function Colour(p, prefix, auto)
    if p[prefix .. "auto"] then return auto[1], auto[2], auto[3] end
    if p[prefix .. "matchRing"] then return ns.RingColor() end
    return p[prefix .. "r"], p[prefix .. "g"], p[prefix .. "b"]
end
function ns.PowerArcColour(p, ptype)
    return Colour(p, "b_", TYPE_COLOUR[ptype or (PowerType())] or OTHER_COLOUR)
end
function ns.PowerComboColour(p) return Colour(p, "c_", COMBO_COLOUR) end

-- how far out the arc and pips sit: just outside whatever's outermost
function ns.PowerRadius(db)
    local d
    if db.swing.enabled then
        d = ns.SwingDiameter(db)
    elseif db.gcd.placement ~= "inside" and ns.GCDOrbitUsed(db) then
        d = ns.GCDDiameter(db)
    else
        local style = ns.RING_STYLES[db.ring.style] or ns.RING_STYLES[1]
        d = ns.RingSize(db) * (style.kind == "runes" and 1.12 or 1.28) - 4
    end
    return d / 2 + 6 + (db.power.thickness or 2) * 1.5
end

-- the spacing of the pips along their circle, in radians
function ns.PipStep(size, radius) return size * 1.6 / max(radius, 1) end

------------------------------------------------------------------------
-- Drawing
------------------------------------------------------------------------
local arcTrack = host:CreateTexture(nil, "ARTWORK", nil, 2)
local arcBar = CreateFrame("StatusBar", nil, host)
arcBar:SetMinMaxValues(0, 1)
arcTrack:Hide(); arcBar:Hide()

local pips = {}
local function Pip(i)
    local p = pips[i]
    if p then return p end
    p = {}
    p.glow = host:CreateTexture(nil, "ARTWORK", nil, 1)
    p.glow:SetTexture(MEDIA .. "p_glow"); p.glow:SetBlendMode("ADD")
    p.bg = host:CreateTexture(nil, "ARTWORK", nil, 2)
    p.bar = CreateFrame("StatusBar", nil, host)
    p.bar:SetMinMaxValues(i - 1, i)                  -- full once you have i points, empty below
    p.glow:Hide(); p.bg:Hide(); p.bar:Hide()
    pips[i] = p
    return p
end

local function HidePips(from)
    for i = from or 1, #pips do
        local p = pips[i]
        p.glow:Hide(); p.bg:Hide(); p.bar:Hide()
    end
end
local function HideAll()
    arcTrack:Hide(); arcBar:Hide()
    HidePips(1)
end
ns.HidePower = HideAll

local state = { previewUntil = nil, wasFull = false, pulseAt = nil, arcTex = nil, pipTex = {} }
ns.powerState = state

function ns.PreviewPower()
    state.previewUntil = GetTime() + 5
    state.previewStart = GetTime()
end

local function DrawArc(p, x, y, radius, ptype, cur, maxV, a)
    local path = MEDIA .. (ARC[p.thickness] or ARC[2])
    local f = radius / 140                           -- the texture's circle has a radius of 140
    local w, h = 256 * f, 128 * f
    local r, g, b = ns.PowerArcColour(p, ptype)

    arcTrack:SetTexture(path)
    arcTrack:ClearAllPoints()
    arcTrack:SetPoint("TOPLEFT", host, "BOTTOMLEFT", x - w / 2, y - 20 * f)
    arcTrack:SetSize(w, h)
    arcTrack:SetVertexColor(r, g, b, a * 0.18)
    arcTrack:Show()

    if state.arcTex ~= path then arcBar:SetStatusBarTexture(path); state.arcTex = path end
    arcBar:ClearAllPoints()
    arcBar:SetPoint("TOPLEFT", host, "BOTTOMLEFT", x - w / 2, y - 20 * f)
    arcBar:SetSize(w, h)
    arcBar:SetStatusBarColor(r, g, b, a)
    -- the values may be locked: the bar can still take them, Lumen just can't look
    if not pcall(arcBar.SetMinMaxValues, arcBar, 0, maxV) then arcBar:SetMinMaxValues(0, 100) end
    if not pcall(arcBar.SetValue, arcBar, cur) then arcBar:Hide() return end
    arcBar:Show()
end

local function DrawPips(p, x, y, radius, n, cp, a, now)
    local size = PIP_SIZE[p.thickness] or PIP_SIZE[2]
    local path = MEDIA .. (PIP[p.pipShape] or PIP[1])
    local step = ns.PipStep(size, radius)
    local r, g, b = ns.PowerComboColour(p)

    -- full: a steady glow, and one pulse the moment you get there (only when the count can be read)
    local cpN = Num(cp)
    local full = cpN ~= nil and cpN >= n
    if full and not state.wasFull then state.pulseAt = now end
    state.wasFull = full
    local pulse = (p.pulse and state.pulseAt and now - state.pulseAt < 0.6) and (1 - (now - state.pulseAt) / 0.6) or 0
    local glowA = (p.pulse and full) and (0.45 + 0.55 * pulse) or 0

    local tex = size / 0.75 * (1 + 0.3 * pulse)     -- the shape fills three quarters of its texture
    for i = 1, n do
        local ang = pi / 2 + ((n + 1) / 2 - i) * step
        local px, py = x + cos(ang) * radius, y + sin(ang) * radius
        local pp = Pip(i)
        pp.bg:SetTexture(path)
        pp.bg:ClearAllPoints(); pp.bg:SetPoint("CENTER", host, "BOTTOMLEFT", px, py)
        pp.bg:SetSize(tex, tex)
        pp.bg:SetVertexColor(r, g, b, a * 0.25)
        pp.bg:Show()
        if state.pipTex[i] ~= path then pp.bar:SetStatusBarTexture(path); state.pipTex[i] = path end
        pp.bar:ClearAllPoints(); pp.bar:SetPoint("CENTER", host, "BOTTOMLEFT", px, py)
        pp.bar:SetSize(tex, tex)
        pp.bar:SetStatusBarColor(r, g, b, a)
        if pcall(pp.bar.SetValue, pp.bar, cp) then pp.bar:Show() else pp.bar:Hide() end
        if glowA > 0 then
            pp.glow:ClearAllPoints(); pp.glow:SetPoint("CENTER", host, "BOTTOMLEFT", px, py)
            pp.glow:SetSize(tex * 2.6, tex * 2.6)
            pp.glow:SetVertexColor(r, g, b, a * glowA)
            pp.glow:Show()
        else
            pp.glow:Hide()
        end
    end
    HidePips(n + 1)
end

function ns.UpdatePower(self, x, y, show, visAlpha)
    local db = ns.db
    local p = db.power
    local now = GetTime()
    local pv = state.previewUntil
    if pv and now > pv then state.previewUntil, pv = nil, nil end
    if not (db.enabled and (p.enabled or pv) and show and visAlpha > 0.01) then HideAll() return end
    if p.inCombatOnly and not pv and not (InCombatLockdown and InCombatLockdown()) then HideAll() return end

    local radius = ns.PowerRadius(db)
    local a = p.alpha * visAlpha
    local ptype = PowerType()

    -- the arc
    local cur, maxV
    if pv then
        local t = now - state.previewStart
        cur, maxV = 25 + 75 * ((t / 4) % 1), 100
    else
        cur, maxV = Call(UnitPower, "player"), Call(UnitPowerMax, "player")
    end
    local maxN = Num(maxV)
    local arcOn = p.bar and (pv or ptype ~= 0 or p.mana) and maxV ~= nil and not (maxN and maxN <= 0) and cur ~= nil
    if arcOn then DrawArc(p, x, y, radius, ptype, cur, maxV, a) else arcTrack:Hide(); arcBar:Hide() end

    -- the pips
    if p.combo and (pv or UsesCombo(ptype)) then
        local n, cp
        if pv then
            n, cp = 5, math.floor(((now - state.previewStart) * 1.5) % 6)
        else
            n = Num((Call(UnitPowerMax, "player", COMBO)))
            if not n or n <= 0 or n > MAX_PIPS then n = 5 end
            cp = Call(UnitPower, "player", COMBO)
            if cp == nil then cp = Call(GetComboPoints, "player", "target") end
        end
        if cp ~= nil then DrawPips(p, x, y, radius, n, cp, a, now) else HidePips(1) end
    else
        HidePips(1)
        state.wasFull = false
    end
end
