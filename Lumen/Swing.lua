-- Lumen - Swing.lua
-- Swing timer: an outer ring split in two. The left half fills up for your
-- main hand (or ranged), the right half for your off hand; each swings when
-- it reaches the top. With one weapon both halves fill together.
--
-- Forever blocks the combat log for addons, so melee is timed from what is
-- left: auto-attack switching on and off, the hits your target takes, and
-- your weapon speed (readable out of combat, often locked in it). Lumen keeps
-- a clock per hand and re-syncs it on every hit that lands where it expects
-- one, learning your real speed from the gaps. Ranged is exact: every Auto
-- Shot and wand shot reports itself as a cast.
local ADDON, ns = ...
local MEDIA = ns.MEDIA
local host = ns.host
local GetTime, min, max, abs, pcall, cos, pi = GetTime, math.min, math.max, math.abs, pcall, math.cos, math.pi

local THICKNESS = { "ring_thin", "ring_classic", "ring_bold" }
local AUTO_SHOT, WAND_SHOOT, AUTO_ATTACK = 75, 5019, 6603
local DEFAULT_SPEED = 2.0

local function Num(v)
    if v == nil then return nil end
    local ok, n = pcall(function() return v + 0 end)
    if ok and type(n) == "number" then return n end
    return nil
end

local function Str(v)
    if v == nil then return nil end
    local ok, s = pcall(function() return v .. "" end)
    if ok then return s end
    return nil
end

------------------------------------------------------------------------
-- State
------------------------------------------------------------------------
local function NewHand() return { speed = nil, last = nil, nextAt = nil, flashAt = nil, loose = 0, looseAt = 0 } end
local hands = { main = NewHand(), off = NewHand(), ranged = NewHand() }
local state = { melee = false, ranged = false, hands = hands }
ns.swing = state
local cached = {}            -- weapon speeds, from the last time the game let us read them

local function ReadSpeeds()
    local changed = false
    if UnitAttackSpeed then
        local ok, a, b = pcall(UnitAttackSpeed, "player")
        if ok then
            local m = Num(a)
            if m and m > 0 then
                if cached.main ~= m then changed = true end
                cached.main = m
                local o = Num(b)
                cached.off = (o and o > 0) and o or nil
            end
        end
    end
    if UnitRangedDamage then
        local ok, s = pcall(UnitRangedDamage, "player")
        local r = ok and Num(s)
        if r and r > 0 then cached.ranged = r end
    end
    return changed
end

local function Reset(h)
    h.last, h.nextAt, h.flashAt, h.loose, h.sure = nil, nil, nil, 0, false
end

local function StartMelee()
    ReadSpeeds()
    state.melee = true
    local main, off = hands.main, hands.off
    Reset(main); Reset(off)
    main.speed = cached.main or main.speed or DEFAULT_SPEED
    off.speed = cached.off                                    -- nil = no off hand
end

local function StopMelee()
    state.melee = false
    Reset(hands.main); Reset(hands.off)
end

------------------------------------------------------------------------
-- Syncing to hits
--
-- Your target's hit events include everyone's hits: yours, your pet's,
-- party members', arrows still in flight. So Lumen doesn't trust any single
-- hit. It keeps the last few seconds of hits and looks for the steady beat
-- that matches your weapon speed: the run of hits spaced one swing apart
-- that is still going. That run is your swings; everything else is noise.
------------------------------------------------------------------------
local floor = math.floor
local hits = {}                  -- target hit times since melee started
local TOL = 0.12                 -- how far a swing may land from the beat (lag)
local lastShotAt                 -- your last Auto Shot / wand shot
local ARROW_FLIGHT = 1.0         -- hits this soon after a shot are probably the arrow

local function OnBeat(t, anchor, speed, tol)
    local d = (t - anchor) / speed
    return abs(d - floor(d + 0.5)) * speed <= (tol or TOL)
end

-- The best-supported beat at this speed. Returns its newest hit, how many
-- hits it has, and an anchor on it. A beat whose expected swings have gone
-- by with no hit loses points, so a stale beat gives way to a fresh one.
local function Solve(speed, now, taken, current)
    local bestScore, bestNewest, bestCount, bestAnchor = -99
    for i = #hits, 1, -1 do
        if not (taken and taken[i]) then
            local a = hits[i]
            local count, newest = 0, a
            for j = 1, #hits do
                if not (taken and taken[j]) and OnBeat(hits[j], a, speed) then
                    count = count + 1
                    if hits[j] > newest then newest = hits[j] end
                end
            end
            local missed = max(0, floor((now - newest - TOL) / speed))
            local score = count - 1.5 * missed
            -- on a tie, keep the beat we're already on: a lone stray hit (often
            -- your pet) mustn't restart the clock before your next swing proves it
            if current and count == 1 and OnBeat(current, a, speed) then score = score + 0.25 end
            if score > bestScore then bestScore, bestNewest, bestCount, bestAnchor = score, newest, count, a end
        end
    end
    return bestNewest, bestCount, bestAnchor
end

-- After a locked speed change (a haste buff...), find the new speed from the
-- gaps between the hits since: the gap that lines up the most of them.
local function LearnSpeed(h)
    local recent = {}
    for _, t in ipairs(hits) do if t >= h.looseAt - 0.05 then recent[#recent + 1] = t end end
    if #recent < 3 then return end
    local bestS, bestN
    for i = 1, #recent - 1 do
        for j = i + 1, #recent do
            local g = recent[j] - recent[i]
            if g > h.speed * 0.55 and g < h.speed * 1.45 then
                local n = 0
                for _, t in ipairs(recent) do if OnBeat(t, recent[j], g, 0.08) then n = n + 1 end end
                if n >= 3 and (not bestN or n > bestN) then bestS, bestN = g, n end
            end
        end
    end
    if bestS then
        h.speed, h.loose = bestS, 0
        local keep = {}
        for _, t in ipairs(hits) do if t >= h.looseAt - 0.05 then keep[#keep + 1] = t end end
        hits = keep
    end
end

-- Fit a straight line through the beat's hits (one per swing, the one
-- closest to the line), so one stray hit can't drag the clock around.
local function Fit(anchor, speed, taken)
    local slots = {}
    for i, t in ipairs(hits) do
        if not (taken and taken[i]) and OnBeat(t, anchor, speed) then
            local k = floor((t - anchor) / speed + 0.5)
            local cur = slots[k]
            local err = abs(t - (anchor + k * speed))
            if not cur or err < cur.err then slots[k] = { t = t, err = err } end
        end
    end
    local n, sk, st, skk, skt, kmax = 0, 0, 0, 0, 0, nil
    for k, v in pairs(slots) do
        n = n + 1
        sk, st, skk, skt = sk + k, st + v.t, skk + k * k, skt + k * v.t
        if not kmax or k > kmax then kmax = k end
    end
    local slope = speed
    local den = n * skk - sk * sk
    if n >= 3 and den > 0 then slope = (n * skt - sk * st) / den end
    local icpt = (st - slope * sk) / n
    return icpt + kmax * slope, slope, n, slots[kmax].t       -- fitted last swing, speed, swings, its hit
end

local function Apply(h, anchor, now, taken)
    local lastSwing, slope, n, hitT = Fit(anchor, h.speed, taken)
    if n >= 3 and h.loose == 0 and abs(slope / h.speed - 1) < 0.1 then
        h.speed = h.speed + (slope - h.speed) * 0.3            -- drift towards the real speed
    end
    h.last, h.nextAt = hitT, lastSwing + h.speed
    if h.sure and now - hitT < 0.05 and h.flashedFor ~= hitT then
        h.flashAt, h.flashedFor = now, hitT
        state.meleeAt = now
    end
end

local function OnTargetHit(now)
    if lastShotAt and now - lastShotAt < ARROW_FLIGHT then return end
    hits[#hits + 1] = now
    local main, off = hands.main, hands.off
    local keep = 4.5 * max(main.speed or DEFAULT_SPEED, off.speed or 0)
    while hits[1] and (hits[1] < now - keep or #hits > 60) do table.remove(hits, 1) end

    if main.loose > 0 then LearnSpeed(main) end
    local newest, count, anchor = Solve(main.speed, now, nil, main.last)
    if newest then main.sure = count >= 2; Apply(main, anchor, now) end
    if off.speed and anchor then
        local taken = {}
        for i, t in ipairs(hits) do if OnBeat(t, anchor, main.speed) then taken[i] = true end end
        local n2, c2, a2 = Solve(off.speed, now, taken, off.last)
        if n2 then off.sure = c2 >= 2; Apply(off, a2, now, taken) end
    end
end

-- a ranged shot
local function Shot(h, now)
    if h.last and h.speed then
        local gap = now - h.last
        local ratio = gap / h.speed
        if ratio > 0.8 and ratio < 1.25 then h.speed = h.speed + (gap - h.speed) * 0.3 end
    end
    if not h.speed then h.speed = cached.ranged or DEFAULT_SPEED end
    h.last, h.nextAt, h.flashAt, h.sure = now, now + h.speed, now, true
    lastShotAt = now
    hits = {}                                                  -- shooting: melee starts over
end

-- you parried: your next main-hand swing comes sooner (parry haste)
local function OnParry(now)
    local h = hands.main
    if not (h.nextAt and h.speed) then return end
    local left = (h.nextAt - now) / h.speed
    if left > 0.6 then
        h.nextAt = h.nextAt - 0.4 * h.speed
    elseif left > 0.2 then
        h.nextAt = now + 0.2 * h.speed
    end
end

-- weapon speed changed (haste, a new weapon...)
local function OnSpeedChanged(now)
    local oldMain, oldOff = cached.main, cached.off
    local readable = ReadSpeeds()
    for key, old in pairs({ main = oldMain, off = oldOff }) do
        local h = hands[key]
        local new = cached[key]
        if h.speed then
            if readable and new and old and new ~= old then
                if h.nextAt and h.nextAt > now then h.nextAt = now + (h.nextAt - now) * new / h.speed end
                h.speed = new
                if h.last then
                    local keep = {}
                    for _, t in ipairs(hits) do if t >= h.last - 0.01 then keep[#keep + 1] = t end end
                    hits = keep
                end
            elseif not readable then
                h.loose, h.looseAt = 1, now                    -- locked: learn it from the next swings
            end
        end
    end
end

-- Which clock to show. Auto Shot often stays switched on in melee range,
-- where it can't fire, so "shooting" means a shot went off recently.
function state.Mode(now, s)
    local r = hands.ranged
    local shooting = state.ranged and lastShotAt and now - lastShotAt < (r.speed or DEFAULT_SPEED) * 1.4 + 0.2
    if shooting and s.ranged then return "ranged" end
    if state.melee and s.melee then return "melee" end
    if state.ranged and s.ranged then return "ranged" end
    return nil
end

------------------------------------------------------------------------
-- Recorder: /lumen swinglog saves every event the swing timer hears and
-- what the ring shows (10 times a second) to LumenDB.swinglog, so a
-- problem seen in game can be replayed exactly.
------------------------------------------------------------------------
local fmt = string.format
local rec
local REC_MAX = 4000
local EXTRA = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_FAILED_QUIET",
    "UNIT_SPELLCAST_INTERRUPTED", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_DISABLED" }

local function Rec(line)
    if not rec then return end
    local L = rec.lines
    L[#L + 1] = fmt("%.3f %s", GetTime() - rec.t0, line)
    if #L > REC_MAX then table.remove(L, 1) end
end

local function Clock(h, now)
    if not h.nextAt then return "-" end
    return fmt("%.2f/%.2f", h.nextAt - now, h.speed or 0)
end

------------------------------------------------------------------------
-- Events
------------------------------------------------------------------------
local events = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTER_COMBAT", "PLAYER_LEAVE_COMBAT", "PLAYER_REGEN_ENABLED",
    "START_AUTOREPEAT_SPELL", "STOP_AUTOREPEAT_SPELL", "PLAYER_EQUIPMENT_CHANGED" }) do
    pcall(events.RegisterEvent, events, e)
end
local function UnitEvent(e, ...)
    if events.RegisterUnitEvent and pcall(events.RegisterUnitEvent, events, e, ...) then return end
    pcall(events.RegisterEvent, events, e)
end
UnitEvent("UNIT_ATTACK_SPEED", "player")
UnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
UnitEvent("UNIT_COMBAT", "target", "player")

local function OnEvent(self, event, unit, a2, a3)
    local now = GetTime()
    if event == "UNIT_COMBAT" then
        if not state.melee then return end
        local action = Str(a2)                                  -- locked counts as a hit
        if unit == "target" then
            if action == "HEAL" or action == "ENERGIZE" then return end
            OnTargetHit(now)
        elseif unit == "player" and action == "PARRY" then
            OnParry(now)
        end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if unit ~= "player" then return end
        local id = Num(a3)
        if id == AUTO_SHOT or id == WAND_SHOOT then
            state.ranged = true
            if not hands.ranged.speed then ReadSpeeds() end
            Shot(hands.ranged, now)
        end
    elseif event == "PLAYER_ENTER_COMBAT" then             -- auto-attack on
        StartMelee()
        hits = {}
    elseif event == "PLAYER_LEAVE_COMBAT" then             -- auto-attack off
        StopMelee()
        hits = {}
    elseif event == "START_AUTOREPEAT_SPELL" then
        state.ranged = true
        ReadSpeeds()
        local h = hands.ranged
        Reset(h)
        h.speed = cached.ranged or h.speed
        lastShotAt = now                                       -- the first shot is on its way
    elseif event == "STOP_AUTOREPEAT_SPELL" then
        state.ranged = false
        Reset(hands.ranged)
    elseif event == "UNIT_ATTACK_SPEED" then
        if unit == "player" then OnSpeedChanged(now) end
    elseif event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_EQUIPMENT_CHANGED" then
        ReadSpeeds()
        if not state.melee then hands.main.speed, hands.off.speed = cached.main, cached.off end
        if not state.ranged then hands.ranged.speed = cached.ranged end
    elseif event == "PLAYER_LOGIN" then
        ReadSpeeds()
        local f = IsCurrentSpell or (C_Spell and C_Spell.IsCurrentSpell)
        if f then
            local ok, on = pcall(f, AUTO_ATTACK)
            local ok2, isOn = pcall(function() return on == true end)
            if ok and ok2 and isOn then StartMelee() end
        end
    end
end

events:SetScript("OnEvent", function(self, event, unit, a2, a3, a4)
    if rec then
        local now = GetTime()
        local id = Num(a3)
        local detail
        if event:find("^UNIT_SPELLCAST") then
            local name = id and C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
            detail = fmt("%s %s", tostring(id or "locked"), Str(name) or "")
        elseif event == "UNIT_COMBAT" then
            detail = fmt("%s %s %s", tostring(unit), Str(a2) or "locked", tostring(Num(a4) or "locked"))
        else
            detail = tostring(unit or "")
        end
        Rec(fmt("E %s %s", event, detail))
        OnEvent(self, event, unit, a2, a3)
        Rec(fmt("  melee=%s ranged=%s lastShot=%s main=%s off=%s rng=%s hits=%d", tostring(state.melee), tostring(state.ranged),
            lastShotAt and fmt("%.2f", now - lastShotAt) or "-", Clock(hands.main, now), Clock(hands.off, now),
            Clock(hands.ranged, now), #hits))
        return
    end
    OnEvent(self, event, unit, a2, a3)
end)

function ns.ToggleSwingLog()
    if rec then
        for _, e in ipairs(EXTRA) do pcall(events.UnregisterEvent, events, e) end
        Rec("stop")
        rec = nil
        ns.Print("swing log |cffffffffoff|r. Saved; log out (or /reload) and I can read it.")
        return
    end
    ReadSpeeds()
    rec = { t0 = GetTime(), lines = {}, client = ns.VERSION, lastF = 0 }
    if type(LumenDB) == "table" then LumenDB.swinglog = rec end
    for _, e in ipairs(EXTRA) do pcall(events.RegisterEvent, events, e) end
    Rec(fmt("start: speeds main %s off %s ranged %s, melee=%s ranged=%s", tostring(cached.main), tostring(cached.off),
        tostring(cached.ranged), tostring(state.melee), tostring(state.ranged)))
    ns.Print("swing log |cffffffffon|r. Do the thing that looks wrong a few times, then type /lumen swinglog again.")
end

-- Play a few swings for the menu's Preview button.
function ns.PreviewSwing()
    local s = ns.db.swing
    if not (s.melee or s.ranged) then return end            -- nothing chosen: nothing to play
    ReadSpeeds()
    local now = GetTime()
    local m, off = cached.main or DEFAULT_SPEED, cached.off
    if not s.melee then m, off = cached.ranged or DEFAULT_SPEED, nil end      -- both halves together, like a bow
    state.preview = { start = now, stop = now + m * 2 + 0.05, main = m, off = off }
end

------------------------------------------------------------------------
-- Drawing
------------------------------------------------------------------------
local track = host:CreateTexture(nil, "ARTWORK", nil, 2)
local fill = { L = host:CreateTexture(nil, "ARTWORK", nil, 3), R = host:CreateTexture(nil, "ARTWORK", nil, 3) }
local glow = { L = host:CreateTexture(nil, "ARTWORK", nil, 5), R = host:CreateTexture(nil, "ARTWORK", nil, 5) }
glow.L:SetBlendMode("ADD"); glow.R:SetBlendMode("ADD")
track:Hide(); fill.L:Hide(); fill.R:Hide(); glow.L:Hide(); glow.R:Hide()

local function HideAll()
    track:Hide(); fill.L:Hide(); fill.R:Hide(); glow.L:Hide(); glow.R:Hide()
end
ns.HideSwing = HideAll

-- the ring only covers the middle of its texture
local MARGIN = (1 - ns.RING_FRACTION) / 2 - 0.02

-- one half of the ring, filled from the bottom up to progress p (0..1)
local function Half(tex, side, path, x, y, size, p, r, g, b, a)
    if p <= 0.001 or a <= 0.005 then tex:Hide() return end
    local h = 1
    if p < 1 then h = MARGIN + (1 - 2 * MARGIN) * (1 - cos(p * pi)) / 2 end
    tex:SetTexture(path)
    if side == "L" then
        tex:SetTexCoord(0, 0.5, 1 - h, 1)
    else
        tex:SetTexCoord(0.5, 1, 1 - h, 1)
    end
    tex:ClearAllPoints()
    tex:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", side == "L" and (x - size / 2) or x, y - size / 2)
    tex:SetSize(size / 2, size * h)
    tex:SetVertexColor(r, g, b, a)
    tex:Show()
end

local function Progress(h, now)
    if not h.nextAt then return 1 end                          -- waiting for the first swing: ready
    if now >= h.nextAt then return 1 end                       -- overdue: ready
    return 1 - (h.nextAt - now) / h.speed
end

local function Colour(s, prefix)
    if s[prefix .. "matchRing"] then return ns.RingColor() end
    return s[prefix .. "r"], s[prefix .. "g"], s[prefix .. "b"]
end

-- the diameter: just outside your ring, or outside the GCD ring when that's outside too
local function Diameter(db)
    local size = ns.RingSize(db)
    local style = ns.RING_STYLES[db.ring.style] or ns.RING_STYLES[1]
    local k = style.kind == "runes" and 1.12 or 1.28
    local g = db.gcd
    if g.placement ~= "inside" and ns.GCDOrbitUsed(db) then
        return size * (k + 0.3) + 14
    end
    return size * k + 6
end
ns.SwingDiameter = Diameter
ns.SwingColour = Colour

function ns.UpdateSwing(self, x, y, show, visAlpha)
    local db = ns.db
    local s = db.swing
    local now = GetTime()
    local pv = state.preview
    if pv and now > pv.stop then state.preview, pv = nil, nil end

    local left, right, leftKey, rightKey     -- progress per half, and whose colour
    local flashL, flashR, mode
    local dimL, dimR = 1, 1                  -- faint until two swings line up
    if pv and db.enabled then
        local t = now - pv.start
        left = (t % pv.main) / pv.main
        flashL = t % pv.main
        if pv.off then
            local to = t + pv.off * 0.4
            right, rightKey = (to % pv.off) / pv.off, "o_"
            flashR = to % pv.off
        else
            right, flashR = left, flashL
        end
        leftKey, rightKey = "m_", rightKey or "m_"
    elseif s.enabled and show then
        mode = state.Mode(now, s)
        if mode == "ranged" then
            local h = hands.ranged
            left = Progress(h, now); right = left
            local f = h.flashAt and now - h.flashAt
            flashL, flashR = f, f
            leftKey, rightKey = "m_", "m_"
        elseif mode == "melee" then
            local m, o = hands.main, hands.off
            left = Progress(m, now)
            flashL = m.flashAt and now - m.flashAt
            leftKey = "m_"
            if m.nextAt and not m.sure then dimL = 0.35 end
            if o.speed then
                right, rightKey = Progress(o, now), "o_"
                flashR = o.flashAt and now - o.flashAt
                if o.nextAt and not o.sure then dimR = 0.35 end
            else
                right, rightKey, flashR, dimR = left, "m_", flashL, dimL
            end
        end
    end
    if rec and now - rec.lastF >= 0.1 then
        rec.lastF = now
        Rec(fmt("F %s %s %s", pv and "preview" or tostring(mode), left and fmt("%.2f", left) or "-", right and fmt("%.2f", right) or "-"))
    end
    if not left or visAlpha <= 0.01 then HideAll() return end

    local size = Diameter(db) / ns.RING_FRACTION
    local path = MEDIA .. (THICKNESS[s.thickness] or THICKNESS[2])
    local a = s.alpha * visAlpha
    local lr, lg, lb = Colour(s, leftKey)
    local rr, rg, rb = Colour(s, rightKey)

    track:SetTexture(path)
    track:ClearAllPoints()
    track:SetPoint("CENTER", host, "BOTTOMLEFT", x, y)
    track:SetSize(size, size)
    track:SetVertexColor(lr, lg, lb, a * 0.14)
    track:Show()

    Half(fill.L, "L", path, x, y, size, left, lr, lg, lb, a * dimL)
    Half(fill.R, "R", path, x, y, size, right, rr, rg, rb, a * dimR)
    -- a quick flash of the half that just swung
    local fl = (s.flash and flashL and flashL < 0.25) and (1 - flashL / 0.25) or 0
    local fr = (s.flash and flashR and flashR < 0.25) and (1 - flashR / 0.25) or 0
    Half(glow.L, "L", path, x, y, size, 1, lr, lg, lb, a * fl)
    Half(glow.R, "R", path, x, y, size, 1, rr, rg, rb, a * fr)
end
