-- the class looks, their trails, and Match my class
dofile("test/mock.lua")
function date() return { year = 2027, month = 3, day = 1, hour = 1, min = 1, sec = 1 } end
MockMethods.SetStartPoint = function(s, p, rel, x, y) assert(x == x and y == y); s._a = { x, y } end
MockMethods.SetEndPoint = function(s, p, rel, x, y) s._b = { x, y } end
CLASS = "HUNTER"
function UnitClass() return "Someone", CLASS, 1 end
local function LogIn(class) if class then CLASS = class end LoadLumen(); Fire("ADDON_LOADED", "Lumen"); Fire("PLAYER_LOGIN"); RunTimers(); RunTimers(); if LumenNotice then LumenNotice:Hide() end end
local function LogOut() Fire("PLAYER_LOGOUT") end
LogIn()

-- 1. nine looks, one for each class, added after the ones people already have
assert(#NS.CLASS_LOOKS == 9 and NS.CLASS_LOOKS[1] == 15 and NS.PRESETS[14].name == "Fairy Lights")
local seen = {}
for _, i in ipairs(NS.CLASS_LOOKS) do
    local p = NS.PRESETS[i]; assert(p.class and not seen[p.class] and p.desc); seen[p.class] = true
    assert(io.open("Lumen/Media/" .. NS.RING_STYLES[p.ring.style].tex .. ".tga") and io.open("Lumen/Media/" .. NS.TRAIL_STYLES[p.trail.style].tex .. ".tga"), "art for " .. p.name)
    NS.ApplyPreset(i); Tick(40, 9, 5); Tick(120)
    assert(NS.WearingLook() == i); local look = NS.DecodeLook(NS.EncodeLook("x")); assert((look.ring.style or 4) == p.ring.style and (look.trail.style or 2) == p.trail.style, "can be shared")      -- (codes leave out defaults)
    -- every value is one the sliders can reach
    assert(p.ring.size >= 16 and p.ring.size <= 140 and p.trail.size >= 4 and p.trail.size <= 48 and p.trail.life <= 1.5 and p.trail.spacing >= 2 and p.trail.spacing <= 30, p.name)
end

-- 2. each trail moves the way it should
local DB = NS.db
local pos = {}
MockMethods.SetPoint = function(s, a, rel, b, x, y) if type(x) == "number" then pos[s] = { x, y } end end
local function Bits(tex) local t = {}; for _, o in ipairs(ALL) do if o._kind == "Texture" and rawget(o, "_parent") == LumenHost and o._shown and o._tex and o._tex:find(tex, 1, true) and o._layer == "BACKGROUND" and pos[o] then t[#t + 1] = o end end return t end
local function Lines() local n = 0; for _, o in ipairs(ALL) do if o._kind == "Line" and o._shown and rawget(o, "_parent") == LumenHost then n = n + 1 end end return n end
local function Drift(style, tex) DB.trail.style, DB.trail.life, DB.trail.spacing = style, 1.5, 20; NS.ApplySettings(); Tick(200); Tick(20, 12, 0)
    local b = Bits(tex); assert(#b > 5, tex .. " " .. #b); local y = {}; for _, o in ipairs(b) do y[o] = pos[o][2] end Tick(20); local up = 0; for _, o in ipairs(b) do up = up + pos[o][2] - y[o] end return up / #b end
NS.ResetAll(); DB = NS.db; DB.ring.enabled = false
assert(Drift(11, "p_spark") > 4 and Drift(12, "p_glow") > 5, "embers and motes rise"); assert(Drift(14, "p_smoke") > 1, "smoke rises")
assert(Drift(15, "p_feather") < -4 and Drift(16, "p_shard") < -3 and Drift(17, "p_leaf") < -4, "feathers, shards and leaves fall"); assert(math.abs(Drift(13, "p_arrow")) < 0.01 and math.abs(Drift(1, "p_glow")) < 0.01)
-- arrowheads point the way you went
local rot; local set = MockMethods.SetTexCoord; MockMethods.SetTexCoord = function(s, a, b, c, d, e, f, g, h) if e and s._tex:find("p_arrow") then rot = math.deg(math.atan2(-(f - b), e - a)) end end
DB.trail.style = 13; NS.ApplySettings(); Tick(200); Tick(8, 0, 12); local up = rot; Tick(8, 12, 0); assert(math.abs(rot) < 1 and math.abs(math.abs(up) - 90) < 1, "aim " .. rot .. " " .. up); MockMethods.SetTexCoord = set
-- lightning: lines, not particles; gone when you stop, switch style or switch off; crackles while turning the camera
DB.trail.style = 18; NS.ApplySettings(); Tick(200); assert(Lines() == 0); Tick(20, 12, 4); assert(Lines() > 8 and #Bits("p_bolt") == 0); Tick(200); assert(Lines() == 0)
Tick(20, 12, 4); DB.trail.style = 1; Tick(1, 5, 0); assert(Lines() == 0, "style changed"); DB.trail.style = 18; Tick(20, 12, 4); DB.trail.enabled = false; Tick(1); assert(Lines() == 0); DB.trail.enabled = true
DB.general.hideMouselook = false; MOUSELOOK = true; Tick(60); assert(Lines() > 4, "a crackle where the cursor will come back"); MOUSELOOK = false; DB.general.hideMouselook = true; Tick(200)
DB.trail.rainbow = true; Tick(20, 12, 4); assert(Lines() > 8); DB.trail.rainbow = false
-- the sword still has its own
NS.SetSword(true); Tick(20, 12, 4); assert(Lines() > 8); Tick(100); NS.SetSword(false); Tick(5); assert(Lines() == 0)

-- 3. a hover colour close to the ring's own flashes, so you can tell; one that isn't doesn't
NS.ApplyPreset(15); NS.db.hover.colour = true
local R, KIND = NS.reaction, 2; function UnitExists() return KIND ~= nil end; function UnitReaction() return KIND end
KIND = nil; Tick(30); KIND = 2; Tick(2); assert(R.pop > 0.7, "red on red"); Tick(60); assert(R.pop == 0); KIND = 5; Tick(2); assert(R.pop == 0, "green on red is plain enough")
KIND = nil; UnitExists = function() return false end; Tick(60)

-- 4. Match my class. Two characters sharing a profile, and one on its own.
LumenDB, LumenCharDB = nil, nil; LogIn("HUNTER")
local function Wearing() local i = NS.WearingLook(); return i and NS.PRESETS[i].name end
NS.db.ring.size, NS.db.ring.r = 77, 0.123; NS.db.gcd.enabled = true; local own = NS.EncodeLook("x")
assert(not NS.MatchingClass()); NS.SetMatchClass(true); assert(NS.MatchingClass() and Wearing() == "Hunter" and NS.db.gcd.enabled, "on: the hunter look, timers left alone")
NS.db.ring.size = 66; local mine = NS.EncodeLook("x"); LogOut()
local hunter = LumenCharDB; LumenCharDB = nil; LogIn("MAGE"); assert(Wearing() == "Mage", "the mage gets its own"); assert(NS.CurrentProfile() == "Default")
NS.ApplyPreset(5); local magePick = NS.EncodeLook("x"); LogOut()
local mage = LumenCharDB; LumenCharDB = hunter; LogIn("HUNTER"); assert(NS.EncodeLook("x") == mine, "the hunter's changes are remembered"); LogOut()
LumenCharDB = mage; LogIn("MAGE"); assert(NS.EncodeLook("x") == magePick, "and the mage's"); LogOut(); LogIn("MAGE"); assert(NS.EncodeLook("x") == magePick, "logging in again changes nothing")
-- another character of the same class shares it
LogOut(); LumenCharDB = nil; LogIn("HUNTER"); assert(NS.EncodeLook("x") == mine)
-- a new profile, copied or from defaults
assert(NS.NewProfile("Copy", true)); assert(NS.EncodeLook("x") == mine); assert(NS.NewProfile("Blank", false)); assert(NS.EncodeLook("x") == mine, "still a hunter")
NS.SetProfile("Default"); NS.DeleteProfile("Blank"); assert(not LumenDB.classMatch.worn.Blank)
-- a class without a look (retail's monk) is left as it is
LogOut(); LumenCharDB = nil; LogIn("MONK"); assert(NS.EncodeLook("x") == mine and not NS.MyClassLook()); LogOut()
-- off: your own look, exactly, on every profile as it's next used
LumenCharDB = hunter; LogIn("HUNTER"); NS.SetMatchClass(false); assert(NS.EncodeLook("x") == own, "your own look back"); assert(NS.Undo() and NS.EncodeLook("x") == mine, "undo"); NS.Undo()
NS.SetProfile("Copy"); assert(NS.EncodeLook("x") == own, "and on the copy"); NS.SetProfile("Default")
-- never switched on: nothing is touched by logging in as another class
LumenDB, LumenCharDB = nil, nil; LogIn("ROGUE"); NS.db.ring.size = 88; local o2 = NS.EncodeLook("x"); LogOut(); LogIn("DRUID"); assert(NS.EncodeLook("x") == o2)
-- Winter Veil: a festive look is only borrowed, so it isn't remembered as the class's
NS.SetMatchClass(true); assert(Wearing() == "Druid"); NS.ApplyPreset(13); LogOut(); assert(not LumenDB.classMatch.looks.DRUID)
-- the sword survives it too
LumenDB, LumenCharDB = nil, nil; LogIn("PRIEST"); NS.SetSword(true); NS.SetMatchClass(true); assert(not NS.db.sword.enabled and Wearing() == "Priest"); NS.SetMatchClass(false); assert(NS.db.sword.enabled and not NS.db.ring.enabled); NS.SetSword(false); assert(NS.db.ring.enabled)

-- 5. the card
LumenDB, LumenCharDB = nil, nil; LogIn("WARLOCK"); LumenDB.notices.editor = true; SlashCmdList.LUMEN("window"); NS.OpenTab("Looks"); Tick(1)
local page = LumenOptions.pages[LumenOptions.tab]; local cc = page.classCard; local n = 0; for _ in pairs(page.cards) do n = n + 1 end; assert(n == 14, "the others are all still there")
local function Name() for _, o in ipairs(ALL) do if o._kind == "FontString" and rawget(o, "_parent") == cc and NS.PRESETS[22].name == o._text then return true end end end
assert(Name() and not cc.on, "opens on your own class"); cc._scripts.OnClick(cc); assert(Wearing() == "Warlock" and cc.on)
cc.dots[9]._scripts.OnClick(cc.dots[9]); assert(Wearing() == "Druid" and cc.on); page.cards[3].b._scripts.OnClick(page.cards[3].b); assert(Wearing() == "Fel Ember" and not cc.on and page.cards[3].b.on)
for _ = 1, 3 do page.undo._scripts.OnClick(page.undo) end
print("CLASSES OK")
-- 6. the card marks your own class; an odd client that only gives the class's number still works
do
    local tag, dots = nil, cc.dots
    for _, o in ipairs(ALL) do if o._kind == "FontString" and rawget(o, "_parent") == cc and o._text == "Your class" then tag = o end end
    assert(tag, "tag"); dots[9]._scripts.OnClick(dots[9]); assert(not tag._shown, "a druid's look on a warlock"); dots[8]._scripts.OnClick(dots[8]); assert(tag._shown)
    function UnitClass() return "Druid", nil, 11 end
    assert(NS.PRESETS[NS.MyClassLook()].name == "Druid")
end
print("CARD OK")
