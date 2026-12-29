-- Lumen - Report.lua
-- /lumen report (or Behaviour > Copy a report): everything needed to
-- reproduce a player's problem, as text they can copy and paste into a
-- comment or message. Versions, class, screen, what Lumen has worked out
-- (settings panel, GCD spell, swing timer), other addons, the profile's
-- settings and any recent recordings. No character or realm names.
local ADDON, ns = ...

local function Safe(f, ...)
    if type(f) ~= "function" then return nil end
    local ok, a, b, c, d = pcall(f, ...)
    if ok then return a, b, c, d end
end

local function Num(v)
    local ok, n = pcall(function() return v + 0 end)
    if ok and type(n) == "number" then return n end
end

local function GameName(toc)
    toc = tonumber(toc) or 0
    if toc >= 16000 and toc < 17000 then return "Forever" end
    if toc >= 100000 then return "Retail" end
    if toc >= 50000 then return "Mists Classic" end
    if toc >= 40000 then return "Cataclysm Classic" end
    if toc >= 30000 then return "Wrath Classic" end
    if toc >= 20000 then return "Burning Crusade Classic" end
    if toc >= 10000 then return "Classic Era" end
    return "unknown game"
end

local function Speed(v)
    if v == nil then return "none" end
    local n = Num(v)
    return n and string.format("%.2f", n) or "locked"
end

-- Lumen's own Lua errors. Most players have script errors switched off, so
-- they never see them. Keep the last few that come from Lumen's files (kept
-- across reloads, dropped on update), plus any blocked-action warnings.
local MAX_ERRORS = 10
local caught = {}

local function Mine(s) return type(s) == "string" and s:find("[\\/]Lumen[\\/]") ~= nil end
local function Clip(s) s = tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""); return (s:sub(1, 300)) end

local function Store(msg, where, count)
    msg = Clip(msg)
    for _, e in ipairs(caught) do
        if e.msg == msg then e.count = (e.count or 1) + (count or 1); return end
    end
    if #caught >= MAX_ERRORS then table.remove(caught, 1) end
    caught[#caught + 1] = { msg = msg, where = where and Clip(where) or nil, count = count or 1, v = ns.VERSION }
end

-- first line of a stack that's in Lumen's code, not this handler
local function LumenLine(stack)
    if type(stack) ~= "string" then return end
    for line in stack:gmatch("[^\n]+") do
        if Mine(line) and not line:find("Report%.lua") then return (line:gsub("^%s+", "")) end
    end
end

local function OnError(msg)
    pcall(function()
        if Mine(msg) then Store(msg); return end
        local where = LumenLine(debugstack and debugstack(3, 20, 0))
        if where then Store(msg, where) end
    end)
end

if type(seterrorhandler) == "function" and type(geterrorhandler) == "function" then
    local prev = geterrorhandler()
    seterrorhandler(function(msg, ...)
        OnError(msg)
        if prev then return prev(msg, ...) end
    end)
end

local watcher = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do pcall(watcher.RegisterEvent, watcher, e) end
watcher:RegisterEvent("PLAYER_LOGIN")
watcher:SetScript("OnEvent", function(self, event, addon, func)
    if event == "PLAYER_LOGIN" then
        if type(LumenDB) ~= "table" then return end
        local saved = type(LumenDB.errors) == "table" and LumenDB.errors or {}
        local now = caught
        caught = {}
        for _, e in ipairs(saved) do
            if type(e) == "table" and e.v == ns.VERSION and e.msg then Store(e.msg, e.where, e.count) end
        end
        if now ~= saved then
            for _, e in ipairs(now) do Store(e.msg, e.where, e.count) end
        end
        LumenDB.errors = caught
    elseif (event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN") and addon == ADDON then
        Store(("%s: %s"):format(event == "ADDON_ACTION_BLOCKED" and "Blocked" or "Forbidden", tostring(func)))
    end
end)

-- BugSack/BugGrabber stop other addons replacing the error handler, so read theirs too
local function FromBugGrabber()
    local out, bg = {}, _G.BugGrabber
    if not (type(bg) == "table" and type(bg.GetDB) == "function") then return out end
    local ok, db = pcall(bg.GetDB, bg)
    if not ok or type(db) ~= "table" then return out end
    for i = #db, 1, -1 do
        local e = db[i]
        if type(e) == "table" and (Mine(e.message) or LumenLine(e.stack)) then
            local mine = false
            for _, c in ipairs(caught) do if c.msg == Clip(e.message) then mine = true end end
            if not mine then out[#out + 1] = { msg = Clip(e.message), where = not Mine(e.message) and LumenLine(e.stack) or nil, count = e.counter } end
            if #out >= MAX_ERRORS then break end
        end
    end
    return out
end
ns.ReportErrors = function() return caught end

local CURSOR = { [-1] = "auto", [0] = "32x32", [1] = "48x48", [2] = "64x64", [3] = "96x96", [4] = "128x128" }

local function Tail(lines, n)
    local out = {}
    if type(lines) ~= "table" then return out end
    for i = math.max(1, #lines - n + 1), #lines do out[#out + 1] = tostring(lines[i]) end
    return out
end

function ns.BuildReport()
    local L = {}
    local function add(s) L[#L + 1] = s end

    add("Lumen report")
    local version, build, _, toc = Safe(GetBuildInfo)
    add(("Lumen %s | %s %s (build %s, interface %s)"):format(tostring(ns.VERSION), GameName(toc),
        tostring(version or "?"), tostring(build or "?"), tostring(toc or "?")))
    local _, file = Safe(UnitClass, "player")
    add("Class: " .. (type(file) == "string" and (file:sub(1, 1) .. file:sub(2):lower()) or "unknown"))

    local sw, sh = Safe(GetScreenWidth), Safe(GetScreenHeight)
    local scale = UIParent and Safe(UIParent.GetEffectiveScale, UIParent)
    local getCVar = (C_CVar and C_CVar.GetCVar) or GetCVar
    local pw, ph = Safe(GetPhysicalScreenSize)
    local res = (Num(pw) and Num(pw) > 0 and Num(ph)) and ("%dx%d"):format(Num(pw), Num(ph)) or "unknown resolution"
    add(("Screen %s, UI scale %.2f (%dx%d UI units)"):format(res, Num(scale) or 0,
        math.floor(Num(sw) or 0), math.floor(Num(sh) or 0)))
    local cs = Safe(getCVar, "cursorSizePreferred")
    local csn = tonumber(cs)
    add(("Cursor size: %s (%s)"):format(csn and CURSOR[csn] or "unknown", tostring(cs or "?")))
    add("Settings open in: " .. (ns.SettingsMode and ns.SettingsMode() or "?"))

    local profiles = 0
    if type(LumenDB) == "table" and type(LumenDB.profiles) == "table" then
        for _ in pairs(LumenDB.profiles) do profiles = profiles + 1 end
    end
    add(("Profiles: %d, this character uses %s"):format(profiles,
        (ns.CurrentProfile and ns.CurrentProfile() == "Default") and "Default" or "one of its own"))
    add("In combat: " .. (Safe(InCombatLockdown) and "yes" or "no"))

    -- what Lumen has worked out
    local ref = ns.GCDReference and ns.GCDReference()
    if ref then
        local name = C_Spell and Safe(C_Spell.GetSpellName, ref)
        add(("GCD ring: timing from %s (spell %s)"):format(tostring(name or "?"), tostring(ref)))
    else
        add("GCD ring: no spell learned yet")
    end
    if ns.cast and ns.db then
        add(("Casts: %s; last cast timed %s"):format(ns.db.cast.enabled and "on" or "off",
            tostring(ns.cast.lastTiming or "(none yet)")))
    end
    local s = ns.swing
    if s then
        local a, b = Safe(UnitAttackSpeed, "player")
        local r = Safe(UnitRangedDamage, "player")
        add(("Swing timer: auto-attack %s, shooting %s; weapon speeds main %s, off hand %s, ranged %s"):format(
            s.melee and "on" or "off", s.ranged and "on" or "off", Speed(a), Speed(b), Speed(r)))
    end

    -- power: what the game lets Lumen read (Forever locks the amount)
    do
        local function state(v)
            if v == nil then return "missing" end
            return Num(v) and "readable" or "locked"
        end
        local ptype = Safe(UnitPowerType, "player")
        local p = ns.db and ns.db.power
        add(("Power: type %s, amount %s, combo points %s; display %s"):format(tostring(Num(ptype) or "locked"),
            state(Safe(UnitPower, "player")), state(Safe(UnitPower, "player", (Enum and Enum.PowerType and Enum.PowerType.ComboPoints) or 4)),
            p and (p.enabled and "on" or "off") or "?"))
    end

    -- hovering: whether the game says who's an enemy or a friend, seen since logging in
    if ns.hoverSeen and ns.db and ns.db.hover then
        local function state(s)
            if s.ok == 0 and s.locked == 0 then return "not seen yet" end
            return s.locked == 0 and "readable" or s.ok == 0 and "locked" or "sometimes locked"
        end
        local h, k = ns.db.hover, ns.db.keys
        add(("Hovering: grow %s, colour %s; who's who %s out of combat, %s in combat; key pings %s"):format(h.grow and "on" or "off",
            h.colour and "on" or "off", state(ns.hoverSeen.calm), state(ns.hoverSeen.combat), k.enabled and "on" or "off"))
    end

    -- other addons (clashes are a common cause of odd behaviour)
    local names = {}
    local num = (C_AddOns and C_AddOns.GetNumAddOns) or GetNumAddOns
    local info = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    for i = 1, Num(Safe(num)) or 0 do
        local n = Safe(info, i)
        if type(n) == "string" and n ~= ADDON and Safe(loaded, i) then names[#names + 1] = n end
    end
    add(("Other addons loaded (%d): %s"):format(#names, #names > 0 and table.concat(names, ", ") or "none"))

    -- Lumen's own errors: the most useful thing when something's actually broken
    add("")
    add(("-- Lumen errors (%s)"):format(tostring(ns.VERSION)))
    local bg = FromBugGrabber()
    if #caught == 0 and #bg == 0 then add("none caught") end
    for _, list in ipairs({ caught, bg }) do
        for _, e in ipairs(list) do
            add(("x%d  %s%s"):format(Num(e.count) or 1, e.msg, list == bg and "  (from BugSack)" or ""))
            if e.where then add("    in " .. e.where) end
        end
    end

    -- the settings in use, in the same form as Save to file
    add("")
    add("-- settings")
    local ok, exp = pcall(ns.ExportSettings)
    if ok and type(exp) == "string" then
        for line in exp:gmatch("[^\n]+") do
            if not line:find("^%-%-") then add(line) end
        end
    else
        add("(couldn't read the settings)")
    end

    -- recent recordings, if any
    if type(LumenDB) == "table" then
        local sl = LumenDB.swinglog
        if type(sl) == "table" and type(sl.lines) == "table" and #sl.lines > 0 then
            add("")
            add(("-- swing log (last %d of %d lines)"):format(math.min(60, #sl.lines), #sl.lines))
            for _, line in ipairs(Tail(sl.lines, 60)) do add(line) end
        end
        local pt = LumenDB.powertest
        if type(pt) == "table" and type(pt.lines) == "table" and #pt.lines > 0 then
            add("")
            add(("-- power test (last %d lines)"):format(math.min(40, #pt.lines)))
            for _, line in ipairs(Tail(pt.lines, 40)) do add(line) end
        end
        local gt = LumenDB.gcdtest
        if type(gt) == "table" and type(gt.lines) == "table" and #gt.lines > 0 then
            add("")
            add(("-- GCD test (last %d lines)"):format(math.min(20, #gt.lines)))
            for _, line in ipairs(Tail(gt.lines, 20)) do add(line) end
        end
    end
    return table.concat(L, "\n")
end
