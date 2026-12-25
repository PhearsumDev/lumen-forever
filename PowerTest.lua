-- Lumen - PowerTest.lua
-- /lumen powertest : before building resource pips, find out whether this
-- client lets an addon read your own power (rage, energy, mana) and combo
-- points, in and out of combat. For each reading it notes whether the value
-- was readable, locked, or only usable by the game's own bars (the fallback
-- the pips would use). Results are kept in LumenDB.powertest and go into
-- /lumen report.
local ADDON, ns = ...

local running = false
local log, stats
local MAX_LINES = 80
local COMBO = (Enum and Enum.PowerType and Enum.PowerType.ComboPoints) or 4
local events = CreateFrame("Frame")
local probe                                                          -- a hidden bar, to see if locked values still draw

local function Print(msg) ns.Print("|cff9fe8ffpowertest|r " .. msg) end

-- "n" when it's a plain number, "locked" when the game hides it, nil when missing
local function Read(f, ...)
    if type(f) ~= "function" then return nil, "missing" end
    local ok, v = pcall(f, ...)
    if not ok then return nil, "error" end
    if v == nil then return nil, "nil" end
    local okN, n = pcall(function() return v + 0 end)
    if okN and type(n) == "number" then return n, "ok" end
    return v, "locked"
end

-- can a hidden status bar take the value anyway? (what the pips would fall back on)
local function BarTakes(v, maxV)
    if not probe then
        probe = CreateFrame("StatusBar", nil, UIParent)
        probe:Hide()
    end
    if not pcall(probe.SetMinMaxValues, probe, 0, maxV or 100) then pcall(probe.SetMinMaxValues, probe, 0, 100) end
    return (pcall(probe.SetValue, probe, v))
end

local function Context()
    local c = InCombatLockdown and InCombatLockdown()
    return c and "combat" or "no combat"
end

local function Record(line)
    log[#log + 1] = line
    if #log > MAX_LINES then table.remove(log, 1) end
    if LumenDB then LumenDB.powertest = { lines = log, client = ns.VERSION } end
end

local function Tally(key, state, combat)
    local k = key .. (combat and "_combat" or "_calm")
    stats[k] = stats[k] or {}
    stats[k][state] = (stats[k][state] or 0) + 1
end

local lastLine, lastAt = nil, 0
local function Sample(why)
    local combat = InCombatLockdown and InCombatLockdown() and true or false
    local typeN, typeState = Read(UnitPowerType, "player")
    local cur, curState = Read(UnitPower, "player")
    local maxV, maxState = Read(UnitPowerMax, "player")
    local cp, cpState = Read(UnitPower, "player", COMBO)
    local gcp, gcpState = Read(GetComboPoints, "player", "target")
    Tally("power", curState, combat)
    Tally("combo", cpState == "ok" and cpState or gcpState, combat)

    local bar = ""
    if curState == "locked" then
        local took = BarTakes(cur, maxV)
        bar = took and " (a bar can still draw it)" or " (a bar can't draw it either)"
        Tally("bar", took and "ok" or "no", combat)
    end
    local function show(v, st) return st == "ok" and tostring(v) or st end
    local line = ("%s: type %s, power %s/%s%s, combo %s (target %s) [%s]"):format(why,
        show(typeN, typeState), show(cur, curState), show(maxV, maxState), bar,
        show(cp, cpState), show(gcp, gcpState), Context())
    -- don't flood: identical readings are skipped, and changes at most 4 times a second
    local now = GetTime()
    local key = line:gsub("^[^:]+: ", "")
    if key == lastLine then return end
    if why == "change" and now - lastAt < 0.25 then return end
    lastLine, lastAt = key, now
    Record(line)
end

local function OnEvent(_, event, unit)
    if unit and unit ~= "player" and event ~= "PLAYER_TARGET_CHANGED" then return end
    if event == "PLAYER_REGEN_DISABLED" then Sample("combat start")
    elseif event == "PLAYER_REGEN_ENABLED" then Sample("combat end")
    elseif event == "UPDATE_SHAPESHIFT_FORM" or event == "UNIT_DISPLAYPOWER" then Sample("form")
    elseif event == "PLAYER_TARGET_CHANGED" then Sample("target")
    else Sample("change") end
end
events:SetScript("OnEvent", OnEvent)

local EVENTS = { "UNIT_POWER_UPDATE", "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER", "UPDATE_SHAPESHIFT_FORM",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_TARGET_CHANGED", "UNIT_COMBO_POINTS", "PLAYER_COMBO_POINTS" }

local function Verdict(key)
    local calm, fight = stats[key .. "_calm"], stats[key .. "_combat"]
    local function say(t)
        if not t then return "not seen" end
        if (t.locked or 0) == 0 and (t.ok or 0) > 0 then return "readable" end
        if (t.ok or 0) == 0 and (t.locked or 0) > 0 then return "locked" end
        if (t.ok or 0) > 0 and (t.locked or 0) > 0 then return "sometimes locked" end
        return "missing"
    end
    return say(calm), say(fight)
end

function ns.TogglePowerTest()
    running = not running
    if running then
        log, stats, lastLine = {}, {}, nil
        for _, e in ipairs(EVENTS) do
            if not (events.RegisterUnitEvent and e:find("^UNIT_") and pcall(events.RegisterUnitEvent, events, e, "player")) then
                pcall(events.RegisterEvent, events, e)
            end
        end
        Record("client " .. tostring(ns.VERSION))
        Sample("start")
        Print("on. Fight something for a minute (build combo points if you have them), then type |cffffffff/lumen powertest|r again.")
    else
        events:UnregisterAllEvents()
        local pc, pf = Verdict("power")
        local cc, cf = Verdict("combo")
        local line1 = ("power: %s out of combat, %s in combat"):format(pc, pf)
        local line2 = ("combo points: %s out of combat, %s in combat"):format(cc, cf)
        Record("result " .. line1); Record("result " .. line2)
        local b = stats.bar_combat or stats.bar_calm
        if b then
            local line3 = "locked power on a bar: " .. (((b.ok or 0) > 0) and "draws" or "doesn't draw")
            Record("result " .. line3); Print(line3)
        end
        Print(line1)
        Print(line2)
        Print("off. Send the results with |cffffffff/lumen report|r.")
    end
end
