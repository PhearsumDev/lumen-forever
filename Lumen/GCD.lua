-- Lumen - GCD.lua
-- The GCD ring. Forever has no GCD dummy spell and locks cooldown timings in
-- combat, but each spell's "on GCD" flag stays readable. So Lumen learns one
-- ordinary spell (no cooldown of its own) from your casts and watches its flag
-- every frame: flag on = GCD started, flag off = GCD over. Out of combat, when
-- the game lets us read the real timings, those are used instead.
local ADDON, ns = ...
local MEDIA = ns.MEDIA
local host = ns.host
local GetTime, min, max, pcall = GetTime, math.min, math.max, pcall

local THICKNESS = { "ring_thin", "ring_classic", "ring_bold" }
local DEFAULT_LENGTH = 1.5

local state = { active = false, start = 0, expected = DEFAULT_LENGTH, progress = nil, flashAt = nil, exact = false }
ns.gcd = state
local refSpell

------------------------------------------------------------------------
-- Reading the game
------------------------------------------------------------------------
local function Info(spellID)
    if not (spellID and C_Spell and C_Spell.GetSpellCooldown) then return nil end
    local ok, info = pcall(C_Spell.GetSpellCooldown, spellID)
    if ok and type(info) == "table" then return info end
    return nil
end

-- true / false, or nil if we can't tell (unknown spell)
local function OnGCD(spellID)
    local info = Info(spellID)
    if not info then return nil end
    local ok, on = pcall(function() return info.isOnGCD == true end)
    if not ok then return nil end
    return on
end

-- The real start and length, when they aren't locked.
local function Exact(spellID)
    local info = Info(spellID)
    if not info then return nil end
    local ok, s, d = pcall(function()
        local s, d = info.startTime + 0, info.duration + 0
        if d > 0 and s > 0 then return s, d end
    end)
    if ok and s then return s, d end
    return nil
end

local function Learn(spellID)
    if OnGCD(spellID) == true then
        refSpell = spellID
        if type(LumenCharDB) == "table" then LumenCharDB.gcdRef = spellID end
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("UNIT_SPELLCAST_START")
events:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
events:SetScript("OnEvent", function(self, event, unit, castGUID, spellID)
    if event == "PLAYER_LOGIN" then
        if type(LumenCharDB) == "table" and LumenCharDB.gcdRef then refSpell = LumenCharDB.gcdRef end
        return
    end
    if unit ~= "player" then return end
    if not pcall(function() return spellID + 0 end) then return end                            -- locked spell id: ignore
    -- cast-time spells show "on GCD" while the cast starts; instants right after
    if not refSpell or OnGCD(refSpell) == nil then Learn(spellID) end
end)

------------------------------------------------------------------------
-- Tracking, once per frame
------------------------------------------------------------------------
-- Play one GCD for the menu's Preview button.
function ns.PreviewGCD()
    local now = GetTime()
    state.active, state.start, state.exact = true, now, false
    state.expected = state.lastLength or DEFAULT_LENGTH
    state.previewUntil = now + state.expected
end

function ns.GCDTick()
    local now = GetTime()
    if state.previewUntil then
        if now < state.previewUntil then
            state.progress = min(1, (now - state.start) / max(state.expected, 0.1))
            return
        end
        state.previewUntil = nil
        state.active, state.progress, state.flashAt = false, nil, now
        return
    end
    local on = refSpell and OnGCD(refSpell)
    if on == true then
        if not state.active then
            state.active, state.start = true, now
            state.expected = state.lastLength or DEFAULT_LENGTH
            state.exact = false
        end
        local s, d = Exact(refSpell)
        if s then state.start, state.expected, state.exact = s, d, true end
        state.progress = min(1, (now - state.start) / max(state.expected, 0.1))
    elseif state.active then
        local length = now - state.start
        if length > 0.4 and length < 3 then state.lastLength = length end
        state.active, state.progress, state.flashAt = false, nil, now
        if ns.GCDReport then ns.GCDReport(length, state.exact) end
    end
end

function ns.GCDReference() return refSpell end

------------------------------------------------------------------------
-- Drawing
------------------------------------------------------------------------
local track = host:CreateTexture(nil, "ARTWORK", nil, 3)
local full = host:CreateTexture(nil, "ARTWORK", nil, 4)
local flash = host:CreateTexture(nil, "ARTWORK", nil, 5)
flash:SetBlendMode("ADD")
track:Hide(); full:Hide(); flash:Hide()

local cd
local ok = pcall(function() cd = CreateFrame("Cooldown", nil, host) end)
if ok and cd then
    cd:SetFrameLevel(host:GetFrameLevel() + 2)
    if cd.SetDrawEdge then cd:SetDrawEdge(false) end
    if cd.SetDrawBling then cd:SetDrawBling(false) end
    if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
    if cd.SetReverse then cd:SetReverse(true) end        -- fill the elapsed part
    cd:Hide()
else
    cd = nil
end
local cdStart, cdLength, cdTex

local function Place(tex, x, y, size)
    tex:ClearAllPoints()
    tex:SetPoint("CENTER", host, "BOTTOMLEFT", x, y)
    tex:SetSize(size, size)
end

local function HideAll()
    track:Hide(); full:Hide(); flash:Hide()
    if cd and cd:IsShown() then
        if cd.Clear then cd:Clear() end
        cd:Hide()
        cdStart = nil
    end
end
ns.HideGCD = HideAll

-- Is the reticle standing in for the GCD ring (brackets tighten instead)?
function ns.GCDOnReticle(db)
    local g, r = db.gcd, db.ring
    if not (g.enabled and g.reticleTighten and r.enabled) then return false end
    local style = ns.RING_STYLES[r.style]
    return style and style.kind == "reticle" or false
end

-- the GCD ring's visible diameter: inside or just outside your ring
function ns.GCDDiameter(db)
    local size, g = ns.RingSize(db), db.gcd
    local style = ns.RING_STYLES[db.ring.style] or ns.RING_STYLES[1]
    if g.placement == "inside" then
        return size * (style.kind == "runes" and 0.5 or 0.66)
    end
    return size * (style.kind == "runes" and 1.12 or 1.28) + 6
end

-- Is anything using the GCD ring's spot: the GCD ring itself, or casts?
function ns.GCDOrbitUsed(db)
    return (db.gcd.enabled and not ns.GCDOnReticle(db)) or (db.cast and db.cast.enabled) or false
end

function ns.UpdateGCD(self, x, y, show, visAlpha)
    local db = ns.db
    local g = db.gcd
    if ns.CastShowing and ns.CastShowing() then HideAll() return end         -- a cast has the spot
    local previewing = state.previewUntil or (state.flashAt and GetTime() - state.flashAt < 0.3 and not g.enabled)
    if not ((g.enabled or previewing) and show and visAlpha > 0.01) or ns.GCDOnReticle(db) then HideAll() return end

    local size = ns.GCDDiameter(db) / ns.RING_FRACTION
    local tex = MEDIA .. (THICKNESS[g.thickness] or THICKNESS[2])
    local cr, cg, cb
    if g.matchRing then cr, cg, cb = ns.RingColor() else cr, cg, cb = g.r, g.g, g.b end
    local a = g.alpha * visAlpha
    local now = GetTime()

    if state.active then
        track:SetTexture(tex); Place(track, x, y, size)
        track:SetVertexColor(cr, cg, cb, a * 0.18); track:Show()
        local overtime = state.progress and state.progress >= 1
        if cd and not overtime then
            if cdTex ~= tex then cd:SetSwipeTexture(tex); cdTex = tex end
            cd:SetSwipeColor(cr, cg, cb, a)
            cd:ClearAllPoints()
            cd:SetPoint("CENTER", host, "BOTTOMLEFT", x, y)
            cd:SetSize(size, size)
            if cdStart ~= state.start or cdLength ~= state.expected then
                cd:SetCooldown(state.start, state.expected)
                cdStart, cdLength = state.start, state.expected
            end
            cd:Show()
            full:Hide()
        else
            -- running longer than expected (or no Cooldown widget): hold a full ring
            if cd and cd:IsShown() then cd:Hide() end
            full:SetTexture(tex); Place(full, x, y, size)
            full:SetVertexColor(cr, cg, cb, a * (overtime and 1 or (state.progress or 0))); full:Show()
        end
        flash:Hide()
    else
        track:Hide(); full:Hide()
        if cd and cd:IsShown() then
            if cd.Clear then cd:Clear() end
            cd:Hide()
            cdStart = nil
        end
        local t = state.flashAt and (now - state.flashAt) or 99
        if g.flash and t < 0.3 then
            local k = t / 0.3
            flash:SetTexture(tex); Place(flash, x, y, size * (1 + 0.35 * k))
            flash:SetVertexColor(cr, cg, cb, a * (1 - k)); flash:Show()
        else
            flash:Hide()
        end
    end
end
