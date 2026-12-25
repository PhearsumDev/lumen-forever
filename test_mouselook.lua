dofile("test/mock.lua")
LoadLumen(); Fire("ADDON_LOADED", "Lumen"); Fire("PLAYER_LOGIN"); RunTimers(); RunTimers()
local DB = NS.db
DB.ring.enabled, DB.trail.enabled = false, true          -- trail only, like the player
local pos = {}
MockMethods.SetPoint = function(s, a, rel, b, x, y) if type(x) == "number" then pos[s] = { x, y } end end
local function Trail()
    local n, near = 0, 0
    for _, o in ipairs(ALL) do
        if o._kind == "Texture" and o._layer == "BACKGROUND" and o._shown and rawget(o, "_parent") == LumenHost
            and o._tex and o._tex:find("p_") then
            n = n + 1
            local p = pos[o]
            if p and math.abs(p[1] - CURSOR_X / 0.8) < 12 and math.abs(p[2] - CURSOR_Y / 0.8) < 12 then near = near + 1 end
        end
    end
    return n, near
end
Tick(20, 5, 0); Tick(120, 0, 0)
assert(Trail() == 0, "trail fades when the mouse stops")

-- turning the camera with the switch off: a glow stays at the frozen cursor
DB.general.hideMouselook = false
MOUSELOOK = true
Tick(90, 0, 0)
local n, near = Trail()
assert(n >= 3 and near == n, "glow at the cursor while turning (" .. n .. ", " .. near .. " near)")
-- idle fade doesn't hide it while you turn
DB.general.fadeIdle, DB.general.idleDelay = true, 1
Tick(200, 0, 0)
assert(Trail() >= 3, "turning the camera isn't idle")
-- let go: the glow stops topping up and fades out
MOUSELOOK = false
Tick(200, 0, 0)
assert(Trail() == 0, "fades after letting go")
DB.general.fadeIdle = false

-- left-click dragging the camera counts too
LEFT_DOWN = true
Tick(90, 0, 0)
local n2, near2 = Trail()
assert(n2 >= 3 and near2 == n2, "glow while left-click dragging (" .. n2 .. ")")
LEFT_DOWN = false
Tick(200, 0, 0)
assert(Trail() == 0, "gone after letting go")
-- holding the left button over a window isn't turning the camera
FOCUS = UIParent
LEFT_DOWN = true
Tick(90, 0, 0)
assert(Trail() == 0, "not over a window")
LEFT_DOWN = false
FOCUS = "world"

-- with the switch on (the default), nothing shows while turning
DB.general.hideMouselook = true
MOUSELOOK = true
Tick(90, 0, 0)
assert(Trail() == 0, "hidden while turning when the switch is on")
MOUSELOOK = false
-- and the switch now hides it for left-click dragging too
DB.ring.enabled = true
Tick(10, 0, 0)
local function RingShown() for _, o in ipairs(ALL) do if o._layer == "ARTWORK" and o._shown and rawget(o, "_parent") == LumenHost and o._tex and o._tex:find("ring_") and o._vc and o._vc[4] > 0.05 then return true end end end
assert(RingShown(), "ring shows normally")
LEFT_DOWN = true
Tick(120, 0, 0)
assert(not RingShown(), "hidden while left-click dragging")
-- a quick click doesn't hide it
LEFT_DOWN = false; Tick(120, 0, 0)
LEFT_DOWN = true; Tick(22, 0, 0); LEFT_DOWN = false; Tick(2, 0, 0)      -- a slow one, 350ms
assert(RingShown(), "a quick click doesn't hide it")
print("MOUSELOOK OK")
