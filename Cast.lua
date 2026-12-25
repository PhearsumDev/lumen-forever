-- Lumen - Cast.lua
-- Casts on the GCD ring: while you cast, the GCD ring's spot shows the cast
-- instead (you can't press anything else then, so the GCD has nothing to say).
-- Casts fill, channels empty, a cast that lands gives a quick flash, and an
-- interrupted one flashes red.
--
-- The timing comes from the game's cast info when it can be read. If it's
-- locked, Lumen uses how long that spell took last time, then the spell's
-- listed cast time; failing all of those, the ring glows steadily until the
-- cast ends.
local ADDON, ns = ...
local MEDIA = ns.MEDIA
local host = ns.host
local GetTime, min, max, pcall = GetTime, math.min, math.max, pcall

local THICKNESS = { "ring_thin", "ring_classic", "ring_bold" }
local SKIP_SPELLS = { [75] = true, [5019] = true }   -- Auto Shot and wand Shoot: the swing timer's job
local FLASH, FAIL_FLASH = 0.3, 0.45

local function Num(v)
    if v == nil then return nil end
    local ok, n = pcall(function() return v + 0 end)
    if ok and type(n) == "number" then return n end
end

local state = { active = false, kind = nil, start = 0, duration = nil, spell = nil, timing = nil,
                result = nil, resultAt = nil, previewUntil = nil }
ns.cast = state
local learned = {}               -- spell id -> how long it took last time (this session)

------------------------------------------------------------------------
-- Reading the game
------------------------------------------------------------------------
local function GameTimes(channel)
    local f = channel and UnitChannelInfo or UnitCastingInfo
    if type(f) ~= "function" then return nil end
    local ok, _, _, _, s, e = pcall(f, "player")
    if not ok then return nil end
    local sN, eN = Num(s), Num(e)
    if sN and eN and eN > sN then return sN / 1000, (eN - sN) / 1000 end
end

local function ListedCastTime(spell)
    if not spell then return nil end
    local ms
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, spell)
        if ok and type(info) == "table" then ms = Num(info.castTime) end
    elseif GetSpellInfo then
        local ok, _, _, _, castTime = pcall(GetSpellInfo, spell)
        if ok then ms = Num(castTime) end
    end
    if ms and ms > 0 then return ms / 1000 end
end

local function Start(kind, spell)
    local now = GetTime()
    local s, d = GameTimes(kind == "channel")
    state.active, state.kind, state.spell, state.result = true, kind, spell, nil
    if s then
        state.start, state.duration, state.timing = s, d, "exact"
    else
        state.start = now
        state.duration = spell and learned[kind .. spell]
        state.timing = state.duration and "learned" or nil
        if not state.duration and kind == "cast" then
            state.duration = ListedCastTime(spell)
            state.timing = state.duration and "listed" or "unknown"
        end
        state.timing = state.timing or "unknown"
    end
    state.lastTiming = state.timing
end

local function Finish(result)
    if not state.active then return end
    local now = GetTime()
    local took = now - state.start
    if state.spell and result == "done" and took > 0.2 and took < 20 then learned[state.kind .. state.spell] = took end
    state.active, state.result, state.resultAt = false, result, now
end

local events = CreateFrame("Frame")
for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_INTERRUPTED",
                     "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START",
                     "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_CHANNEL_UPDATE" }) do
    if not (events.RegisterUnitEvent and pcall(events.RegisterUnitEvent, events, e, "player")) then
        pcall(events.RegisterEvent, events, e)
    end
end
local function Same(a, b)
    local ok, same = pcall(function() return a ~= nil and a == b end)
    return ok and same
end

events:SetScript("OnEvent", function(_, event, unit, castGUID, spellID)
    if unit ~= "player" then return end
    local spell = Num(spellID)
    if spell and SKIP_SPELLS[spell] then return end
    if event == "UNIT_SPELLCAST_START" then
        Start("cast", spell)
        state.guid = castGUID
    elseif event == "UNIT_SPELLCAST_CHANNEL_START" then
        Start("channel", spell)
    elseif event == "UNIT_SPELLCAST_DELAYED" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
        -- pushed back by a hit, or a channel shortened: take the new times if we can see them
        if state.active then
            local s, d = GameTimes(state.kind == "channel")
            if s then state.start, state.duration = s, d end
        end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if state.active and state.kind == "cast" then Finish("done") end
    elseif event == "UNIT_SPELLCAST_INTERRUPTED" then
        Finish("fail")
    elseif event == "UNIT_SPELLCAST_FAILED" then
        -- only for this cast: trying another spell mid-cast fails that one, not ours
        if state.active and state.kind == "cast" and Same(castGUID, state.guid) then Finish("fail") end
    elseif event == "UNIT_SPELLCAST_STOP" then
        Finish(nil)                                     -- stopped with no word on how: no flash
    elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then
        -- a channel that ran (nearly) its course counts as landed; one cut short just ends
        local ranOut = not state.duration or (GetTime() - state.start) >= state.duration - 0.3
        Finish(ranOut and "done" or nil)
    end
end)

-- Play one cast for the menu's Preview button.
function ns.PreviewCast(kind)
    local now = GetTime()
    state.active, state.kind, state.start, state.duration, state.timing = true, kind or "cast", now, 2.0, "preview"
    state.result, state.previewUntil = nil, now + 2.0
end

local function Tick(now)
    if state.previewUntil and now >= state.previewUntil then
        state.previewUntil = nil
        state.active, state.result, state.resultAt = false, "done", now
    end
end

-- Is the cast using the GCD ring's spot right now (casting, or its flash)?
function ns.CastShowing()
    local db = ns.db
    if not (db and (db.cast.enabled or state.previewUntil or state.timing == "preview")) then return false end
    if state.active then return true end
    local t = state.resultAt and GetTime() - state.resultAt
    return t ~= nil and ((state.result == "done" and db.cast.flash and t < FLASH)
        or (state.result == "fail" and db.cast.failFlash and t < FAIL_FLASH))
end

function ns.CastColour(db, which)
    local c = db.cast
    local p = (which == "channel" and "h_") or (which == "fail" and "f_") or "c_"
    if c[p .. "matchRing"] then return ns.RingColor() end
    return c[p .. "r"], c[p .. "g"], c[p .. "b"]
end

------------------------------------------------------------------------
-- Drawing, on the GCD ring's spot
------------------------------------------------------------------------
local track = host:CreateTexture(nil, "ARTWORK", nil, 3)
local full = host:CreateTexture(nil, "ARTWORK", nil, 4)
local flash = host:CreateTexture(nil, "ARTWORK", nil, 5)
flash:SetBlendMode("ADD")
track:Hide(); full:Hide(); flash:Hide()

local cd
if pcall(function() cd = CreateFrame("Cooldown", nil, host) end) and cd then
    cd:SetFrameLevel(host:GetFrameLevel() + 2)
    if cd.SetDrawEdge then cd:SetDrawEdge(false) end
    if cd.SetDrawBling then cd:SetDrawBling(false) end
    if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
    cd:Hide()
else
    cd = nil
end
local cdStart, cdLength, cdTex, cdReverse

local function Place(tex, x, y, size)
    tex:ClearAllPoints()
    tex:SetPoint("CENTER", host, "BOTTOMLEFT", x, y)
    tex:SetSize(size, size)
end

local function HideSwipe()
    if cd and cd:IsShown() then
        if cd.Clear then cd:Clear() end
        cd:Hide()
        cdStart = nil
    end
end

local function HideAll()
    track:Hide(); full:Hide(); flash:Hide()
    HideSwipe()
end
ns.HideCast = HideAll

function ns.UpdateCast(self, x, y, show, visAlpha)
    local db = ns.db
    local now = GetTime()
    Tick(now)
    if not (db.enabled and show and visAlpha > 0.01 and ns.CastShowing()) then HideAll() return end

    local g, c = db.gcd, db.cast
    local size = ns.GCDDiameter(db) / ns.RING_FRACTION
    local tex = MEDIA .. (THICKNESS[g.thickness] or THICKNESS[2])
    local a = g.alpha * visAlpha

    if state.active then
        local channel = state.kind == "channel"
        local cr, cg, cb = ns.CastColour(db, channel and "channel" or "cast")
        local drain = channel and c.drain
        track:SetTexture(tex); Place(track, x, y, size)
        track:SetVertexColor(cr, cg, cb, a * 0.18); track:Show()
        flash:Hide()
        local d = state.duration
        local over = d and (now - state.start) >= d
        if cd and d and not over then
            if cdTex ~= tex then cd:SetSwipeTexture(tex); cdTex = tex end
            if cdReverse ~= (not drain) then
                if cd.SetReverse then cd:SetReverse(not drain) end      -- reverse: colour the elapsed part
                cdReverse = not drain
            end
            cd:SetSwipeColor(cr, cg, cb, a)
            cd:ClearAllPoints()
            cd:SetPoint("CENTER", host, "BOTTOMLEFT", x, y)
            cd:SetSize(size, size)
            if cdStart ~= state.start or cdLength ~= d then
                cd:SetCooldown(state.start, d)
                cdStart, cdLength = state.start, d
            end
            cd:Show()
            full:Hide()
        else
            -- no timing (or running over): a steady, breathing ring until the cast ends
            HideSwipe()
            local k = d and 1 or (0.55 + 0.25 * math.sin(now * 5))
            full:SetTexture(tex); Place(full, x, y, size)
            full:SetVertexColor(cr, cg, cb, a * (drain and over and 0.3 or k)); full:Show()
        end
        return
    end

    -- the flash after a cast
    track:Hide(); full:Hide(); HideSwipe()
    local t = now - (state.resultAt or 0)
    if state.result == "done" then
        local k = t / FLASH
        local cr, cg, cb = ns.CastColour(db, state.kind == "channel" and "channel" or "cast")
        flash:SetTexture(tex); Place(flash, x, y, size * (1 + 0.3 * k))
        flash:SetVertexColor(0.5 + cr * 0.5, 0.5 + cg * 0.5, 0.5 + cb * 0.5, a * (1 - k)); flash:Show()
    elseif state.result == "fail" then
        local k = t / FAIL_FLASH
        local cr, cg, cb = ns.CastColour(db, "fail")
        flash:SetTexture(tex); Place(flash, x, y, size * (1 + 0.08 * math.sin(k * 18) * (1 - k)))
        flash:SetVertexColor(cr, cg, cb, a * (1 - k)); flash:Show()
    else
        flash:Hide()
    end
end
