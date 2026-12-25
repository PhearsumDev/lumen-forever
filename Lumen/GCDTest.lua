-- Lumen - GCDTest.lua
-- /lumen gcdtest : reports every GCD the GCD ring engine sees (its length,
-- whether exact timings were readable, and where you were), so we can check
-- the ring is timed right. Results are kept in LumenDB.gcdtest.
local ADDON, ns = ...

local running, log, lengths = false, nil, nil
local MAX_LINES = 60

local function Print(msg) ns.Print("|cff9fe8ffgcdtest|r " .. msg) end

local function Context()
    local parts = { InCombatLockdown() and "combat" or "no combat" }
    if IsInInstance then
        local ok, inInstance, kind = pcall(IsInInstance)
        if ok and inInstance then parts[#parts + 1] = tostring(kind or "instance") end
    end
    if IsEncounterInProgress then
        local ok, e = pcall(IsEncounterInProgress)
        if ok and e == true then parts[#parts + 1] = "boss" end
    end
    return table.concat(parts, ", ")
end

local function Record(line)
    log[#log + 1] = line
    if #log > MAX_LINES then table.remove(log, 1) end
    if LumenDB then LumenDB.gcdtest = { lines = log, lengths = lengths, client = ns.VERSION } end
end

-- called by GCD.lua whenever a GCD ends
function ns.GCDReport(length, exact)
    if not running then return end
    lengths[#lengths + 1] = math.floor(length * 1000 + 0.5) / 1000
    local line = ("GCD %.2fs (%s) [%s]"):format(length, exact and "exact" or "timed from the flag", Context())
    Print(line)
    Record(line)
end

function ns.ToggleGCDTest()
    running = not running
    if running then
        log, lengths = {}, {}
        local ref = ns.GCDReference and ns.GCDReference()
        local name = ref and C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(ref)
        Print("on. Timing the GCD from: " .. (name and ("|cffffffff" .. tostring(name) .. "|r")
            or "nothing yet (cast any spell that has no cooldown of its own)"))
        Record("client " .. tostring(ns.VERSION))
    else
        if #lengths > 0 then
            local lo, hi, sum = 99, 0, 0
            for _, v in ipairs(lengths) do lo = math.min(lo, v); hi = math.max(hi, v); sum = sum + v end
            Print(("%d GCDs: %.2fs to %.2fs, average %.2fs"):format(#lengths, lo, hi, sum / #lengths))
        else
            Print("no GCDs seen.")
        end
        Print("off.")
    end
end
