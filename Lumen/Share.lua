-- Lumen - Share.lua
-- Look codes: your look as a short string that someone else can paste in,
-- in the same spirit as talent strings and wago.io imports:
--
--   !LUMEN:1!C0VtYmVyIFJpbmchAZ...
--
-- A code holds the look only (ring, trail, extras, sword, and how the GCD
-- ring, swing timer and power are drawn), never behaviour (only in combat,
-- hide while turning, idle fade) or which timers are switched on.
--
-- Inside: the name, then each setting that differs from the defaults as its
-- number in FIELDS plus a byte or two for the value, then a check value, all
-- packed as base64. Every value is checked on the way in: numbers are kept
-- inside the ranges the sliders allow, and a code that's been cut short or
-- changed is caught by the check.
local ADDON, ns = ...

local HEADER, VERSION = "!LUMEN:", 1
local SECTIONS = { "ring", "trail", "sonar", "fireworks", "gcd", "cast", "swing", "power", "sword" }

-- Every shareable setting, numbered by its place in this list. APPEND ONLY:
-- codes already shared refer to these numbers. Kinds: b on/off, c colour
-- (one byte), i small whole number, n number (two bytes, hundredths), s choice.
local FIELDS = {
    { "ring", "additive", "b" },
    { "ring", "alpha", "n" },
    { "ring", "b", "c" },
    { "ring", "classColour", "b" },
    { "ring", "enabled", "b" },
    { "ring", "g", "c" },
    { "ring", "halo", "b" },
    { "ring", "haloAlpha", "n" },
    { "ring", "offsetX", "n" },
    { "ring", "offsetY", "n" },
    { "ring", "pulse", "b" },
    { "ring", "pulseDepth", "n" },
    { "ring", "pulseSpeed", "n" },
    { "ring", "r", "c" },
    { "ring", "rainbow", "b" },
    { "ring", "rainbowSpeed", "n" },
    { "ring", "shadow", "b" },
    { "ring", "shadowAlpha", "n" },
    { "ring", "size", "n" },
    { "ring", "spin", "n" },
    { "ring", "style", "i" },
    { "trail", "additive", "b" },
    { "trail", "alpha", "n" },
    { "trail", "b", "c" },
    { "trail", "drift", "b" },
    { "trail", "enabled", "b" },
    { "trail", "followRing", "b" },
    { "trail", "g", "c" },
    { "trail", "life", "n" },
    { "trail", "matchRing", "b" },
    { "trail", "offsetX", "n" },
    { "trail", "offsetY", "n" },
    { "trail", "r", "c" },
    { "trail", "rainbow", "b" },
    { "trail", "shrink", "b" },
    { "trail", "size", "n" },
    { "trail", "spacing", "n" },
    { "trail", "style", "i" },
    { "sonar", "alpha", "n" },
    { "sonar", "b", "c" },
    { "sonar", "enabled", "b" },
    { "sonar", "g", "c" },
    { "sonar", "interval", "n" },
    { "sonar", "matchRing", "b" },
    { "sonar", "r", "c" },
    { "sonar", "size", "n" },
    { "fireworks", "b", "c" },
    { "fireworks", "colourful", "b" },
    { "fireworks", "enabled", "b" },
    { "fireworks", "g", "c" },
    { "fireworks", "interval", "n" },
    { "fireworks", "levelUp", "b" },
    { "fireworks", "matchRing", "b" },
    { "fireworks", "r", "c" },
    { "fireworks", "size", "n" },
    { "gcd", "alpha", "n" },
    { "gcd", "b", "c" },
    { "gcd", "flash", "b" },
    { "gcd", "g", "c" },
    { "gcd", "matchRing", "b" },
    { "gcd", "placement", "s" },
    { "gcd", "r", "c" },
    { "gcd", "reticleTighten", "b" },
    { "gcd", "thickness", "i" },
    { "swing", "alpha", "n" },
    { "swing", "flash", "b" },
    { "swing", "m_b", "c" },
    { "swing", "m_g", "c" },
    { "swing", "m_matchRing", "b" },
    { "swing", "m_r", "c" },
    { "swing", "o_b", "c" },
    { "swing", "o_g", "c" },
    { "swing", "o_matchRing", "b" },
    { "swing", "o_r", "c" },
    { "swing", "thickness", "i" },
    { "power", "alpha", "n" },
    { "power", "b_auto", "b" },
    { "power", "b_b", "c" },
    { "power", "b_g", "c" },
    { "power", "b_matchRing", "b" },
    { "power", "b_r", "c" },
    { "power", "c_auto", "b" },
    { "power", "c_b", "c" },
    { "power", "c_g", "c" },
    { "power", "c_matchRing", "b" },
    { "power", "c_r", "c" },
    { "power", "pipShape", "i" },
    { "power", "pulse", "b" },
    { "power", "thickness", "i" },
    { "sword", "angle", "n" },
    { "sword", "b", "c" },
    { "sword", "ball", "b" },
    { "sword", "g", "c" },
    { "sword", "length", "n" },
    { "sword", "matchRing", "b" },
    { "sword", "r", "c" },
    { "sword", "trail", "b" },
    -- 1.17 casts on the GCD ring
    { "cast", "drain", "b" }, { "cast", "flash", "b" }, { "cast", "failFlash", "b" },
    { "cast", "c_matchRing", "b" }, { "cast", "c_r", "c" }, { "cast", "c_g", "c" }, { "cast", "c_b", "c" },
    { "cast", "h_matchRing", "b" }, { "cast", "h_r", "c" }, { "cast", "h_g", "c" }, { "cast", "h_b", "c" },
    { "cast", "f_matchRing", "b" }, { "cast", "f_r", "c" }, { "cast", "f_g", "c" }, { "cast", "f_b", "c" },
}
local FIELD_ID = {}
for i, f in ipairs(FIELDS) do FIELD_ID[f[1] .. "." .. f[2]] = i end
local CHOICES = { ["gcd.placement"] = { "inside", "outside" } }

-- the slider ranges; anything else that's a number is a colour or an opacity (0 to 1)
local RANGE = {
    ring = { size = { 16, 140 }, pulseSpeed = { 0.2, 3 }, pulseDepth = { 0, 0.3 }, spin = { -180, 180 },
             rainbowSpeed = { 0.02, 1 }, offsetX = { -60, 60 }, offsetY = { -60, 60 }, style = { 1, 99 } },
    trail = { size = { 4, 48 }, life = { 0.1, 1.5 }, spacing = { 2, 30 }, offsetX = { -60, 60 }, offsetY = { -60, 60 },
              style = { 1, 99 } },
    sonar = { interval = { 0, 10 }, size = { 60, 260 } },
    fireworks = { interval = { 0, 10 }, size = { 0.6, 1.6 } },
    gcd = { thickness = { 1, 3 } },
    swing = { thickness = { 1, 3 } },
    power = { thickness = { 1, 3 }, pipShape = { 1, 3 } },
    sword = { length = { 24, 160 }, angle = { 0, 355 } },
}

local function Included(sec, key)
    return FIELD_ID[sec .. "." .. key] ~= nil and ns.defaults[sec] and ns.defaults[sec][key] ~= nil
end

------------------------------------------------------------------------
-- base64 (plain Lua 5.1, no bit library)
------------------------------------------------------------------------
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64_VAL = {}
for i = 1, 64 do B64_VAL[B64:byte(i)] = i - 1 end

local function ToBase64(bytes)
    local out = {}
    for i = 1, #bytes, 3 do
        local a, b, c = bytes[i], bytes[i + 1], bytes[i + 2]
        local n = a * 65536 + (b or 0) * 256 + (c or 0)
        local c1, c2 = math.floor(n / 262144) % 64, math.floor(n / 4096) % 64
        local c3, c4 = math.floor(n / 64) % 64, n % 64
        out[#out + 1] = B64:sub(c1 + 1, c1 + 1) .. B64:sub(c2 + 1, c2 + 1)
            .. (b and B64:sub(c3 + 1, c3 + 1) or "") .. (c and B64:sub(c4 + 1, c4 + 1) or "")
    end
    return table.concat(out)
end

local function FromBase64(text)
    local bytes = {}
    local n, bits = 0, 0
    for i = 1, #text do
        local v = B64_VAL[text:byte(i)]
        if not v then return nil end
        n, bits = n * 64 + v, bits + 6
        if bits >= 8 then
            bits = bits - 8
            local p = 2 ^ bits
            bytes[#bytes + 1] = math.floor(n / p)
            n = n % p
        end
    end
    return bytes
end

local function Check(bytes, upto)
    local sum = 7
    for i = 1, upto do sum = (sum * 31 + bytes[i]) % 65521 end
    return sum
end

function ns.CleanLookName(name)
    name = tostring(name or ""):gsub("[^%w %-'!%.&]", ""):gsub("%s+", " "):match("^%s*(.-)%s*$")
    return name:sub(1, 24)
end

-- the look currently in use, as plain values (also used to undo a preview)
function ns.CurrentLook()
    local db = ns.db
    local look = {}
    for _, sec in ipairs(SECTIONS) do
        look[sec] = {}
        for key in pairs(ns.defaults[sec]) do
            if Included(sec, key) then look[sec][key] = db[sec][key] end
        end
    end
    -- with the sword out, the other effects are only switched off for now
    local saved = db.sword.enabled and db.sword.saved
    if type(saved) == "table" then
        for _, sec in ipairs({ "ring", "trail", "sonar", "fireworks" }) do
            if saved[sec] ~= nil then look[sec].enabled = saved[sec] end
        end
    end
    return look
end

function ns.EncodeLook(name)
    local look = ns.CurrentLook()
    name = ns.CleanLookName(name)
    if name == "" then name = "Shared look" end
    local bytes = { #name }
    for i = 1, #name do bytes[#bytes + 1] = name:byte(i) end
    for id, f in ipairs(FIELDS) do
        local sec, key, kind = f[1], f[2], f[3]
        local v, d = look[sec] and look[sec][key], ns.defaults[sec] and ns.defaults[sec][key]
        local differs = v ~= nil and v ~= d
        if kind == "c" or kind == "n" then differs = v ~= nil and math.abs(v - d) > 0.0005 end
        if differs then
            bytes[#bytes + 1] = id
            if kind == "b" then
                bytes[#bytes + 1] = v and 1 or 0
            elseif kind == "c" then
                bytes[#bytes + 1] = math.max(0, math.min(255, math.floor(v * 255 + 0.5)))
            elseif kind == "i" then
                bytes[#bytes + 1] = math.max(0, math.min(255, math.floor(v + 0.5)))
            elseif kind == "n" then
                local u = math.max(0, math.min(65535, math.floor(v * 100 + 0.5) + 20000))
                bytes[#bytes + 1] = math.floor(u / 256); bytes[#bytes + 1] = u % 256
            elseif kind == "s" then
                local idx = 1
                for j, c in ipairs(CHOICES[sec .. "." .. key] or {}) do if c == v then idx = j end end
                bytes[#bytes + 1] = idx
            end
        end
    end
    local sum = Check(bytes, #bytes)
    bytes[#bytes + 1] = math.floor(sum / 256); bytes[#bytes + 1] = sum % 256
    return HEADER .. VERSION .. "!" .. ToBase64(bytes)
end

-- for the tests: wrap raw bytes (name length, name, fields) up as a code
function ns.PackLookBytes(bytes)
    local b = {}
    for i, v in ipairs(bytes) do b[i] = v end
    local sum = Check(b, #b)
    b[#b + 1] = math.floor(sum / 256); b[#b + 1] = sum % 256
    return HEADER .. VERSION .. "!" .. ToBase64(b)
end

-- Returns the look, its name and how many settings were left out, or nil and a reason to show the player.
function ns.DecodeLook(code)
    code = tostring(code or ""):gsub("%s", "")
    if code == "" then return nil, "Paste a code into the box first." end
    local version, body = code:match("^!LUMEN:(%d+)!(.*)$")
    if not version then return nil, "That isn't a Lumen look code." end
    if tonumber(version) > VERSION then return nil, "That code is from a newer Lumen. Update Lumen to use it." end
    local bytes = FromBase64(body)
    local broken = "That code has been changed or cut short. Copy the whole thing and try again."
    if not bytes or #bytes < 3 then return nil, broken end
    local n = #bytes
    if Check(bytes, n - 2) ~= bytes[n - 1] * 256 + bytes[n] then return nil, broken end

    local nameLen = bytes[1]
    if nameLen + 1 > n - 2 then return nil, broken end
    local chars = {}
    for i = 2, nameLen + 1 do chars[#chars + 1] = string.char(bytes[i]) end
    local name = ns.CleanLookName(table.concat(chars))
    if name == "" then name = "Shared look" end

    local look, skipped = {}, 0
    for _, sec in ipairs(SECTIONS) do look[sec] = {} end
    local i, last = nameLen + 2, n - 2
    while i <= last do
        local f = FIELDS[bytes[i]]
        if not f then return nil, "That code is from a newer Lumen. Update Lumen to use it." end
        local sec, key, kind = f[1], f[2], f[3]
        local size = (kind == "n") and 2 or 1
        if i + size > last then return nil, broken end
        local raw = bytes[i + 1]
        local v
        if kind == "b" then
            v = raw == 1
        elseif kind == "c" then
            v = math.floor(raw / 255 * 1000 + 0.5) / 1000
        elseif kind == "i" or kind == "n" then
            v = raw
            if kind == "n" then v = (raw * 256 + bytes[i + 2] - 20000) / 100 end
            local r = RANGE[sec] and RANGE[sec][key]
            local lo, hi = 0, 1
            if r then lo, hi = r[1], r[2] end
            if sec == "ring" and key == "style" then hi = #ns.RING_STYLES end
            if sec == "trail" and key == "style" then hi = #ns.TRAIL_STYLES end
            if v < lo or v > hi then skipped = skipped + 1 end
            v = math.max(lo, math.min(hi, v))
        elseif kind == "s" then
            v = (CHOICES[sec .. "." .. key] or {})[raw]
            if v == nil then skipped = skipped + 1 end
        end
        if v ~= nil and Included(sec, key) then look[sec][key] = v end
        i = i + 1 + size
    end
    return look, name, skipped
end

-- Puts a look on the current profile. Settings the look doesn't mention go
-- back to their defaults, so you see exactly what was shared. Like picking
-- one of the ready-made looks, it puts the sword away.
function ns.ApplyLook(look)
    local db = ns.db
    db.sword.enabled = false
    db.sword.saved = nil
    for _, sec in ipairs(SECTIONS) do
        local given = look[sec] or {}
        for key, d in pairs(ns.defaults[sec]) do
            if Included(sec, key) then
                local v = given[key]
                if v == nil then v = d end
                db[sec][key] = v
            end
        end
    end
    ns.ApplySettings()
end

------------------------------------------------------------------------
-- Surprise me colours the timers to match the ring. The colours you had are
-- kept, so picking a ready-made look (which leaves timers alone) puts them
-- back rather than leaving the rolled ones behind.
------------------------------------------------------------------------
local TIMER_KEYS = { gcd = { "" }, cast = { "c_", "h_" }, swing = { "m_", "o_" }, power = { "b_", "c_" } }
local function TimerColours()
    local out = {}
    for sec, prefixes in pairs(TIMER_KEYS) do
        for _, p in ipairs(prefixes) do
            for _, k in ipairs({ "r", "g", "b", "matchRing", "auto" }) do
                out[sec .. "." .. p .. k] = ns.db[sec][p .. k]           -- (only power has "auto")
            end
        end
    end
    return out
end
local function Same(a, b)
    for k, v in pairs(a) do if b[k] ~= v then return false end end
    for k, v in pairs(b) do if a[k] ~= v then return false end end
    return true
end
local function Rolled()                      -- { mine = before the first roll, roll = as rolled }, while the roll's still on
    local e = type(LumenDB.rolled) == "table" and LumenDB.rolled[ns.CurrentProfile()]
    if e and Same(e.roll, TimerColours()) then return e end
end
-- put a rolled look on
function ns.WearRoll(look)
    local e = Rolled()
    local mine = e and e.mine or TimerColours()
    ns.ApplyLook(look)
    if type(LumenDB.rolled) ~= "table" then LumenDB.rolled = {} end
    LumenDB.rolled[ns.CurrentProfile()] = { mine = mine, roll = TimerColours() }
end
function ns.DropRolledTimers()
    local e = Rolled()
    if not e then return end
    for k, v in pairs(e.mine) do
        local sec, key = k:match("^(%a+)%.(.+)$")
        ns.db[sec][key] = v
    end
    LumenDB.rolled[ns.CurrentProfile()] = nil
end

------------------------------------------------------------------------
-- Surprise me: a random look that still looks good. One colour drives
-- everything, with the timers in colours that go with it, styles come from
-- the full lists, and the extras turn up now and then rather than every time.
-- Where your ring sits, opacity and how the timers are drawn stay yours.
-- Returns the look and a name for it.
------------------------------------------------------------------------
local ADJECTIVES = { "Drifting", "Quiet", "Bright", "Wild", "Frosted", "Burning", "Velvet", "Electric", "Hollow",
    "Golden", "Midnight", "Lucky", "Restless", "Gentle", "Stormy", "Twinkling", "Silent", "Wandering" }
local NOUNS = {        -- by colour, going round the colour wheel
    { "Ember", "Flare", "Ruby" }, { "Comet", "Marigold", "Torch" }, { "Sun", "Spark", "Lantern" },
    { "Wisp", "Jade", "Fern" }, { "Tide", "Frost", "Lagoon" }, { "Moon", "Sapphire", "Star" },
    { "Sigil", "Amethyst", "Nebula" }, { "Blossom", "Heart", "Petal" },
}
local SPINNERS = { Dotted = true, Dashed = true, Runes = true, Vine = true }

function ns.SurpriseLook(rand)
    rand = rand or math.random
    local function pick(t) return t[rand(1, #t)] end
    local function between(lo, hi, step) return lo + rand(0, math.floor((hi - lo) / step + 0.5)) * step end
    local function chance(p) return rand(1, 100) <= p * 100 end
    local function round(v) return math.floor(v * 100 + 0.5) / 100 end

    local look = {}
    for _, sec in ipairs(SECTIONS) do look[sec] = {} end
    local hue = rand(0, 359) / 360
    local r, g, b = ns.HSV(hue, between(0.45, 0.8, 0.05), 1)
    r, g, b = round(r), round(g), round(b)
    local rainbow = chance(0.1)

    -- the festive styles bring their own colours, so a random tint would spoil them
    local styleIndex = rand(1, #ns.RING_STYLES)
    for _ = 1, 20 do
        if not ns.RING_STYLES[styleIndex].fullColour then break end
        styleIndex = rand(1, #ns.RING_STYLES)
    end
    local style = ns.RING_STYLES[styleIndex]
    look.ring = { enabled = true, style = styleIndex, size = between(36, 64, 2), r = r, g = g, b = b,
        rainbow = rainbow, pulse = chance(0.6), halo = chance(0.8), haloAlpha = between(0.3, 0.7, 0.05),
        spin = SPINNERS[style.name] and pick({ 0, 20, 45, -30 }) or 0 }

    local t = look.trail
    t.enabled = chance(0.85)
    t.style = rand(1, #ns.TRAIL_STYLES)
    for _ = 1, 20 do
        if not ns.TRAIL_STYLES[t.style].fullColour then break end
        t.style = rand(1, #ns.TRAIL_STYLES)
    end
    t.size, t.life, t.spacing = between(10, 22, 1), between(0.35, 0.8, 0.05), between(4, 12, 1)
    t.drift = chance(0.3)
    for k, v in pairs(ns.TRAIL_STYLES[t.style].roll or {}) do t[k] = v end      -- feathers and the like need room
    if chance(0.25) then                                 -- now and then the trail takes a neighbouring colour
        t.matchRing = false
        t.r, t.g, t.b = ns.HSV(hue + pick({ 0.08, -0.08, 0.5 }), 0.6, 1)
        t.r, t.g, t.b = round(t.r), round(t.g), round(t.b)
    end
    t.rainbow = not rainbow and chance(0.08)
    -- yours to keep: positions, opacity, and the timers' thickness, placement and so on
    local now = ns.CurrentLook()
    for _, k in ipairs({ "alpha", "offsetX", "offsetY" }) do look.ring[k], t[k] = now.ring[k], now.trail[k] end
    t.followRing = now.trail.followRing
    for _, sec in ipairs({ "gcd", "cast", "swing", "power", "sword" }) do look[sec] = now[sec] end
    -- the timers: neighbouring colours, or ones from across the wheel. Two
    -- colours mean something, so they're left alone: the power arc (red rage,
    -- gold energy, blue mana) and the interrupted flash.
    local wheel = pick({ { 0.10, -0.10, 0.20 }, { 0.33, 0.67, 0.50 }, { 0.42, 0.58, -0.10 }, { 0.12, 0.50, 0.62 } })
    local function Colour(sec, prefix, turn)
        local s = look[sec]
        local cr, cg, cb = ns.HSV((hue + turn) % 1, 0.6, 1)
        s[prefix .. "r"], s[prefix .. "g"], s[prefix .. "b"], s[prefix .. "matchRing"] = round(cr), round(cg), round(cb), false
    end
    look.gcd.matchRing = true
    Colour("cast", "c_", wheel[2]); Colour("cast", "h_", wheel[3])      -- not the swing timer's, which sits beside it
    Colour("swing", "m_", wheel[1]); Colour("swing", "o_", wheel[2])
    Colour("power", "c_", wheel[1])
    look.power.c_auto = false
    local e = Rolled()                                   -- 1.20.2 did roll the arc: back to how it was
    if e then for _, k in ipairs({ "b_r", "b_g", "b_b", "b_matchRing", "b_auto" }) do look.power[k] = e.mine["power." .. k] end end

    look.sonar.enabled = chance(0.15)
    look.fireworks.enabled = chance(0.1)

    local noun = rainbow and "Prism" or pick(NOUNS[math.floor(((hue + 1 / 16) % 1) * 8) + 1])
    return look, pick(ADJECTIVES) .. " " .. noun
end
