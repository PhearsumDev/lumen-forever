-- hovering, key pings and the Reactions page
dofile("test/mock.lua")
-- the unit under the mouse, and a value the game won't let addons look at
MOUSE = nil
local LOCKED = setmetatable({}, { __add = function() error("locked") end, __lt = function() error("locked") end, __le = function() error("locked") end })
function issecretvalue(v) return v == LOCKED end
function UnitExists(u) return u == "mouseover" and MOUSE ~= nil end
function UnitReaction(a, b) assert(a == "mouseover" and b == "player"); return MOUSE.reaction end
function UnitIsDead() return MOUSE.dead or false end
function UnitIsPlayer() return MOUSE.player or false end
function UnitIsEnemy(a, b) return MOUSE.enemy end
function UnitIsFriend(a, b) return MOUSE.friend end
SHIFT, CTRL, ALT, CHAT_BOX = false, false, false, nil
function IsShiftKeyDown() return SHIFT end
function IsControlKeyDown() return CTRL end
function IsAltKeyDown() return ALT end
function GetCurrentKeyBoardFocus() return CHAT_BOX end
GameTooltip._shown = false
GameTooltip.GetOwner = function(s) return s.owner end
GameTooltip.GetUnit = function(s) return s.unit end
MockMethods.IsObjectType = function(s, k) return s._kind == k end
MockMethods.IsEnabled = function(s) return not rawget(s, "_disabled") end
MockMethods.IsForbidden = function() return false end

LoadLumen(); Fire("ADDON_LOADED", "Lumen"); Fire("PLAYER_LOGIN"); RunTimers(); RunTimers()
local H, K, R = NS.db.hover, NS.db.keys, NS.reaction
local function Tex(name, blend) for _, o in ipairs(ALL) do if o._kind == "Texture" and rawget(o, "_parent") == LumenHost and o._tex and o._tex:find(name, 1, true) and (not blend or o._blend == blend) then return o end end end
local function Shown(name) for _, o in ipairs(ALL) do if o._kind == "Texture" and rawget(o, "_parent") == LumenHost and o._shown and o._tex and o._tex:find(name, 1, true) and (o._vc and o._vc[4] or 0) > 0.02 then return true end end return false end
local ring = Tex("ring_soft")                      -- the default style: drawn first, before sonar's
NS.db.ring.pulse, NS.db.ring.halo = false, false
Tick(5); local size = ring._w
local function Near(a, b, e) return math.abs(a - b) < (e or 0.02) end
local function Colour(r, g, b) return Near(ring._vc[1], r) and Near(ring._vc[2], g) and Near(ring._vc[3], b) end

-- 1. everything is off to begin with: nothing reacts
assert(not H.grow and not H.colour and not K.enabled, "off by default")
MOUSE = { reaction = 2 }; SHIFT = true; Tick(60)
assert(ring._w == size and Colour(0.55, 0.78, 1), "off means off"); assert(not Shown("WHITE8X8") and R.ping == 0)
SHIFT = false

-- 2. growing and colours
H.grow, H.colour = true, true
Tick(60); assert(Near(ring._w / size, 1.25), "grows by 25%: " .. ring._w / size); assert(Colour(H.e_r, H.e_g, H.e_b), "enemy")
MOUSE = { reaction = 4 }; Tick(60); assert(Colour(H.n_r, H.n_g, H.n_b), "neutral")
MOUSE = { reaction = 5 }; Tick(60); assert(Colour(H.f_r, H.f_g, H.f_b), "friendly")
H.by = 60; Tick(60); assert(Near(ring._w / size, 1.6)); H.by = 25
MOUSE = nil; Tick(90); assert(ring._w == size and Colour(0.55, 0.78, 1), "back to normal, exactly")
-- a corpse grows it but isn't an enemy; a dead player still is who they are
MOUSE = { reaction = 2, dead = true }; Tick(60); assert(Near(ring._w / size, 1.25) and Colour(0.55, 0.78, 1), "corpse")
MOUSE = { reaction = 5, dead = true, player = true }; Tick(60); assert(Colour(H.f_r, H.f_g, H.f_b), "dead friend")
-- one without the other
H.grow = false; Tick(90); assert(ring._w == size and Colour(H.f_r, H.f_g, H.f_b)); H.grow, H.colour = true, false; Tick(90); assert(Near(ring._w / size, 1.25) and Colour(0.55, 0.78, 1)); H.colour = true

-- 3. the timers grow with the ring, and only while drawing on your cursor
NS.db.gcd.enabled, NS.db.swing.enabled, NS.db.power.enabled = true, true, true
MOUSE = nil; Tick(90); local g, s, p = NS.GCDDiameter(NS.db), NS.SwingDiameter(NS.db), NS.PowerRadius(NS.db)
MOUSE = { reaction = 2 }; Tick(60)
assert(NS.GCDDiameter(NS.db) == g and NS.SwingDiameter(NS.db) == s and NS.PowerRadius(NS.db) == p, "nothing left behind for the settings to see")
local cr = { NS.RingColor() }; assert(cr[1] == 0.55, "the ring's own colour never changes")
NS.db.gcd.enabled, NS.db.swing.enabled, NS.db.power.enabled = false, false, false

-- 4. the trail
local function TrailVC() for _, o in ipairs(ALL) do if o._layer == "BACKGROUND" and o._shown and rawget(o, "_parent") == LumenHost and o._tex and o._tex:find("p_spark") then return o._vc end end end
Tick(10, 6, 0); assert(Near(TrailVC()[1], H.e_r), "trail takes the colour")
H.trail = false; Tick(10, 6, 0); assert(Near(TrailVC()[1], 0.55), "or keeps its own"); H.trail = true

-- 5. when the game locks who's who: no errors, still grows, no colour, and it's noted
MOUSE = { reaction = LOCKED, enemy = LOCKED, friend = LOCKED, dead = LOCKED }; IN_COMBAT = true; Tick(60)
assert(Near(ring._w / size, 1.25) and Colour(0.55, 0.78, 1), "locked: grows, no colour"); assert(NS.hoverSeen.combat.locked == 1, "noted once, not every frame")
assert(NS.BuildReport():find("who's who readable out of combat, locked in combat"), NS.BuildReport():match("Hovering[^\n]*"))
MOUSE = { reaction = LOCKED, enemy = false, friend = true }; Tick(60); assert(Colour(H.f_r, H.f_g, H.f_b), "falls back to the yes/no answers")
MOUSE = { reaction = LOCKED, enemy = false, friend = false }; Tick(60); assert(Colour(H.n_r, H.n_g, H.n_b))
local real = UnitExists; UnitExists = function() return LOCKED end; Tick(60); UnitExists = function() error("no") end; Tick(5); UnitExists = real
IN_COMBAT = false; MOUSE = nil; Tick(90)

-- 6. herbs and chests, but not a unit's tooltip as it fades away
GameTooltip._shown, GameTooltip.owner = true, UIParent; Tick(60); assert(Near(ring._w / size, 1.25) and Colour(0.55, 0.78, 1), "object")
GameTooltip._shown = false; Tick(90); assert(ring._w == size)
MOUSE = { reaction = 2 }; GameTooltip._shown, GameTooltip.unit = true, "Wolf"; Tick(30); MOUSE = nil; Tick(90); assert(ring._w == size, "a fading tooltip isn't an object")
GameTooltip.unit = nil; Tick(60); assert(Near(ring._w / size, 1.25), "straight from a unit to a herb"); GameTooltip._shown = false
GameTooltip._shown, GameTooltip.owner = true, CreateFrame("Button"); Tick(90); assert(ring._w == size, "an item's tooltip isn't an object"); GameTooltip._shown = false

-- 7. buttons only when asked
FOCUS = CreateFrame("Button", nil, UIParent); Tick(60); assert(ring._w == size); H.ui = true; Tick(60); assert(Near(ring._w / size, 1.25))
FOCUS._disabled = true; Tick(90); assert(ring._w == size); FOCUS = CreateFrame("Frame"); Tick(5); FOCUS = "world"; H.ui = false

-- 8. key pings: only after a hold, never while typing, and they stop when you let go
K.enabled, K.ctrl, K.alt = true, "light", "lines"
SHIFT = true; Tick(12); assert(R.ping == 0, "a quick tap does nothing"); Tick(12); assert(R.ping > 0.5 and Shown("ring_classic"), "ping")
SHIFT = false; Tick(60); assert(R.ping == 0 and not Shown("ring_classic"), "gone")
CTRL = true; Tick(40); assert(R.light > 0.9 and Shown("p_glow")); CTRL = false
ALT = true; Tick(40); assert(R.lines > 0.9 and Shown("WHITE8X8") and Shown("fx_beam")); ALT = false; Tick(60); assert(not Shown("WHITE8X8"))
CHAT_BOX = {}; SHIFT = true; Tick(90); assert(R.ping == 0, "typing capitals"); CHAT_BOX = nil; Tick(5); assert(R.ping == 0); SHIFT = false; Tick(5)
K.shift = "none"; SHIFT = true; Tick(60); assert(R.ping == 0); K.shift = "somethingelse"; Tick(60); SHIFT = false; K.shift = "ping"; Tick(2)
K.hold = 0; SHIFT = true; Tick(4); assert(R.ping > 0.3); SHIFT = false; K.hold = 0.25; Tick(60)
-- two at once
SHIFT, ALT = true, true; Tick(40); assert(R.ping > 0.9 and R.lines > 0.9); SHIFT, ALT = false, false; Tick(60)
-- it wakes Lumen up after fading out when idle, but respects being switched off or hidden
NS.db.general.fadeIdle, NS.db.general.idleDelay = true, 1; Tick(300); assert(ring._vc[4] < 0.03, "faded"); ALT = true; Tick(90); assert(Shown("WHITE8X8") and ring._vc[4] > 0.5, "woken"); ALT = false; NS.db.general.fadeIdle = false; Tick(90)
NS.db.general.combatOnly = true; Tick(200); ALT = true; Tick(60); assert(not Shown("WHITE8X8"), "only in combat"); NS.db.general.combatOnly = false; Tick(90); assert(Shown("WHITE8X8"))
NS.db.enabled = false; Tick(200); assert(not Shown("WHITE8X8"), "switched off"); NS.db.enabled = true; ALT = false; Tick(90)
-- with the ring off, or the sword out, a ping still finds your cursor
NS.db.ring.enabled = false; ALT = true; Tick(60); assert(Shown("WHITE8X8")); NS.db.ring.enabled = true; NS.SetSword(true); Tick(10); assert(Shown("WHITE8X8")); NS.SetSword(false); ALT = false; Tick(60)

-- 9. every ring and trail style can take a colour
MOUSE = { reaction = 2 }
for i = 1, #NS.RING_STYLES do NS.db.ring.style = i; NS.db.trail.style = (i - 1) % #NS.TRAIL_STYLES + 1; NS.ApplySettings(); Tick(20, 4, 2) end
MOUSE = nil; NS.db.ring.style, NS.db.trail.style = 4, 2; NS.ApplySettings(); Tick(60)

-- 10. a look never touches how Lumen behaves, a reset does, and undo brings it back
local code = NS.EncodeLook("x"); H.by = 40; K.alt = "ping"; assert(NS.EncodeLook("x") == code, "not in share codes")
NS.ApplyPreset(5); NS.Surprise(); assert(NS.db.hover.by == 40 and NS.db.hover.grow and NS.db.keys.alt == "ping", "looks leave it alone")
assert(NS.ExportSettings():find("hover = {.-by = 40") and NS.ExportSettings():find('alt = "ping"'), "in the backup")
NS.ResetAll(); assert(NS.db.hover.by == 25 and not NS.db.hover.grow and NS.db.keys.alt == "none"); NS.Undo(); assert(NS.db.hover.by == 40 and NS.db.keys.alt == "ping")
NS.ResetAll(); H, K = NS.db.hover, NS.db.keys

-- 11. the page
SlashCmdList.LUMEN("reactions")
local page; for _, c in pairs(SETTINGS.cats) do if c.name == "Reactions" then page = c.frame.page end end
assert(page and page:IsVisible(), "/lumen reactions opens it")
local before = NS.ExportSettings()
for _, w in ipairs({ "enemy", "neutral", "friend", "object", "shift", "ctrl", "alt" }) do page.chips[w]._scripts.OnClick(page.chips[w]); Tick(330) end
assert(NS.ExportSettings() == before, "the preview buttons change nothing")
local ringColour = { NS.RingColor() }; assert(ringColour[1] == 0.55 and NS.RingSize(NS.db) == 46, "the picture leaves nothing behind")
page.chips.enemy._scripts.OnClick(page.chips.enemy); Tick(90); assert(page.stage.caption == "Enemy  \194\183  off"); H.colour = true; Tick(1); assert(page.stage.caption == "Enemy")
page.chips.shift._scripts.OnClick(page.chips.shift); Tick(1); assert(page.stage.caption == "Shift  \194\183  Ping  \194\183  off", page.stage.caption); K.enabled = true; Tick(1); assert(page.stage.caption == "Shift  \194\183  Ping")
page.chips.ctrl._scripts.OnClick(page.chips.ctrl); Tick(1); assert(page.stage.caption == "Ctrl  \194\183  off")
NS.SetSword(true); page.chips.enemy._scripts.OnClick(page.chips.enemy); Tick(30); assert(page.stage.caption == "Your ring is switched off"); NS.SetSword(false)
print("REACTIONS OK")
