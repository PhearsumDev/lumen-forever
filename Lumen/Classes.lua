-- Lumen - Classes.lua
-- A look for each class, and "Match my class", which gives every class its own.
-- The looks are ready-made looks like any other (ns.PRESETS), marked with their
-- class; the Looks page keeps them on a card of their own.
local ADDON, ns = ...

local RETICLE, RUNES, VINE = 8, 9, 13
local EMBER, MOTE, ARROW, SMOKE, FEATHER, SHARD, LEAF, LIGHTNING = 11, 12, 13, 14, 15, 16, 17, 18

local function Ring(style, size, r, g, b, spin)
    return { style = style, size = size, r = r, g = g, b = b, rainbow = false, pulse = false, spin = spin or 0,
             halo = style ~= RETICLE, shadow = true, additive = false }
end
local function Trail(style, size, life, spacing, r, g, b, additive, shrink)
    return { enabled = true, style = style, size = size, life = life, spacing = spacing, matchRing = false, r = r, g = g, b = b,
             rainbow = false, drift = false, additive = additive, shrink = shrink }
end

-- in the order the game lists them
local LOOKS = {
    { name = "Warrior", class = "WARRIOR", desc = "Embers and a shockwave", ring = Ring(3, 46, 0.92, 0.28, 0.17),
      trail = Trail(EMBER, 19, 0.75, 7, 1.0, 0.42, 0.14, true, true),
      sonar = { enabled = true, interval = 0, size = 210, matchRing = true } },           -- the shockwave: only on a shake
    { name = "Paladin", class = "PALADIN", desc = "Rising motes of light", ring = Ring(5, 50, 1.0, 0.84, 0.43),
      trail = Trail(MOTE, 18, 1.25, 13, 1.0, 0.86, 0.48, true, true) },
    { name = "Hunter", class = "HUNTER", desc = "A reticle and arrowheads", ring = Ring(RETICLE, 60, 1.0, 0.70, 0.26),
      trail = Trail(ARROW, 17, 0.35, 16, 1.0, 0.73, 0.31, false, true) },
    { name = "Rogue", class = "ROGUE", desc = "A thin ring and smoke", ring = Ring(1, 44, 0.80, 0.80, 0.86),
      trail = Trail(SMOKE, 16, 1.15, 9, 0.72, 0.72, 0.80, false, false) },
    { name = "Priest", class = "PRIEST", desc = "Falling feathers", ring = Ring(4, 48, 1.0, 0.98, 0.93),
      trail = Trail(FEATHER, 16, 1.5, 30, 1.0, 1.0, 1.0, false, false) },
    { name = "Shaman", class = "SHAMAN", desc = "Crackling lightning", ring = Ring(7, 50, 0.29, 0.59, 1.0, 35),
      trail = Trail(LIGHTNING, 21, 0.7, 6, 0.40, 0.68, 1.0, true, true) },
    { name = "Mage", class = "MAGE", desc = "Glittering ice shards", ring = Ring(6, 50, 0.50, 0.81, 1.0, -15),
      trail = Trail(SHARD, 17, 1.05, 14, 0.69, 0.89, 1.0, true, true) },
    { name = "Warlock", class = "WARLOCK", desc = "Fel runes and shadow", ring = Ring(RUNES, 80, 0.43, 1.0, 0.27, 15),
      trail = Trail(SMOKE, 18, 1.15, 9, 0.60, 0.28, 0.90, false, false) },
    { name = "Druid", class = "DRUID", desc = "Vines and falling leaves", ring = Ring(VINE, 52, 0.50, 0.82, 0.36, 5),
      trail = Trail(LEAF, 16, 1.5, 25, 0.48, 0.78, 0.33, false, false) },
}
ns.CLASS_LOOKS = {}                      -- where each is in ns.PRESETS, in order
local BY_CLASS = {}
for _, p in ipairs(LOOKS) do
    p.color = { p.ring.r, p.ring.g, p.ring.b }
    ns.PRESETS[#ns.PRESETS + 1] = p
    ns.CLASS_LOOKS[#ns.CLASS_LOOKS + 1] = #ns.PRESETS
    BY_CLASS[p.class] = #ns.PRESETS
end

-- the game's colour for a class, for the dots
local FALLBACK = { WARRIOR = { 0.78, 0.61, 0.43 }, PALADIN = { 0.96, 0.55, 0.73 }, HUNTER = { 0.67, 0.83, 0.45 }, ROGUE = { 1, 0.96, 0.41 },
    PRIEST = { 1, 1, 1 }, SHAMAN = { 0, 0.44, 0.87 }, MAGE = { 0.25, 0.78, 0.92 }, WARLOCK = { 0.53, 0.53, 0.93 }, DRUID = { 1, 0.49, 0.04 } }
function ns.ClassDot(class)
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c and type(c.r) == "number" then return c.r, c.g, c.b end
    return unpack(FALLBACK[class])
end

-- this character's class ("HUNTER") and its look's place in ns.PRESETS, or nil if it hasn't got one
local BY_ID = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", [7] = "SHAMAN", [8] = "MAGE", [9] = "WARLOCK", [11] = "DRUID" }
local function Mine()
    local ok, _, file, id = pcall(UnitClass, "player")
    if ok and type(file) ~= "string" and type(id) == "number" then file = BY_ID[id] end
    if ok and type(file) == "string" and BY_CLASS[file] then return file, BY_CLASS[file] end
end
function ns.MyClassLook() local _, i = Mine(); return i end

------------------------------------------------------------------------
-- Match my class. While it's on, each class has a look of its own: the one
-- above to begin with, and after that however you leave it. Only the look
-- changes; timers and behaviour stay with the profile.
--   LumenDB.classMatch = { on, looks = { CLASS = look }, worn = { profile = CLASS }, before = { profile = your own look } }
------------------------------------------------------------------------
local function State()
    if type(LumenDB.classMatch) ~= "table" then LumenDB.classMatch = {} end
    local s = LumenDB.classMatch
    for _, k in ipairs({ "looks", "worn", "before" }) do if type(s[k]) ~= "table" then s[k] = {} end end
    return s
end
function ns.MatchingClass() return State().on and true or false end

-- remember how this class's look was left (logging out, or changing profile).
-- A Winter Veil look is only borrowed, so it isn't kept.
function ns.KeepClassLook()
    local s, class = State(), Mine()
    if s.on and class and s.worn[ns.CurrentProfile()] == class and not ns.WearingFestive() then
        s.looks[class] = { look = ns.CurrentLook(), sword = ns.db.sword.enabled and true or false }
    end
end

local function Wear(e)
    ns.ApplyLook(e.look)
    if e.sword then ns.SetSword(true) end
end

-- put this profile right: this class's look while it's on, your own once it's off
function ns.MatchClass()
    local s, profile = State(), ns.CurrentProfile()
    if s.on then
        local class, preset = Mine()
        if not class or s.worn[profile] == class then return end
        if not s.worn[profile] then
            s.before[profile] = { look = ns.CurrentLook(), sword = ns.db.sword.enabled and true or false }
        end
        s.worn[profile] = class
        if s.looks[class] then Wear(s.looks[class]) else ns.ApplyPreset(preset, true) end
    elseif s.worn[profile] then
        local e = s.before[profile]
        s.worn[profile], s.before[profile] = nil, nil
        if e then Wear(e) end
    end
end

-- the switch. Undo takes the look back as well, in case you've changed your mind
function ns.SetMatchClass(on)
    local change = ns.BeginChange()
    ns.KeepClassLook()
    State().on = on and true or nil
    ns.MatchClass()
    ns.EndChange(change)
end

-- a copied profile is wearing what the original was; a deleted one is forgotten
function ns.CopyClassLook(to)
    local s, from = State(), ns.CurrentProfile()
    s.worn[to], s.before[to] = s.worn[from], s.before[from]
end
function ns.ForgetClassLook(name)
    local s = State()
    s.worn[name], s.before[name] = nil, nil
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGOUT")
f:SetScript("OnEvent", function() if ns.db then ns.KeepClassLook() end end)
