dofile("test/mock.lua")
local function Shake(n) for i = 1, n or 24 do Tick(1, (math.floor((i - 1) / 5) % 2 == 0) and 50 or -50, 0) end end
LoadLumen(); Fire("ADDON_LOADED", "Lumen"); Fire("PLAYER_LOGIN"); RunTimers(); RunTimers()
local DB = NS.db
local function Flakes(burstOnly)
    local out = {}
    for _, o in ipairs(ALL) do
        if o._kind == "Texture" and o._tex and o._tex:find("p_snowflake") and o._shown and rawget(o, "_parent") == LumenHost
            and (not burstOnly or o._layer == "OVERLAY") then out[#out + 1] = o end
    end
    return out
end
-- remember where each flake is drawn
local pos = {}
MockMethods.SetPoint = function(s, a, rel, b, x, y) if type(x) == "number" then pos[s] = { x, y } end end

-- 1. the snowflake trail drifts down and sways
NS.ApplyPreset(13)                                   -- Candy Cane
assert(DB.trail.style == 10 and NS.TRAIL_STYLES[10].snow, "Candy Cane's trail is snow")
Tick(20, 4, 0)                                       -- move slowly: a trail, no shake
local trail = {}
for _, t in ipairs(Flakes()) do if pos[t] then trail[#trail + 1] = { t = t, x = pos[t][1], y = pos[t][2] } end end
assert(#trail > 0, "trail flakes drawn")
CURSOR_X = CURSOR_X + 0; Tick(20, 0, 0)
local fell, swayed = 0, 0
for _, f in ipairs(trail) do
    if f.t._shown and pos[f.t][2] < f.y - 3 then fell = fell + 1 end
    if f.t._shown and math.abs(pos[f.t][1] - f.x) > 0.3 then swayed = swayed + 1 end
end
assert(fell > 0 and swayed > 0, "flakes fall (" .. fell .. ") and sway (" .. swayed .. ")")
Tick(80, 0, 0)

-- 2. a shake with a festive ring: a burst of snow that puffs out, then falls and clears
assert(#Flakes(true) == 0, "no burst yet")
Shake()
local burst = Flakes(true)
assert(#burst >= 16 and #burst <= 32, "a burst of snow (" .. #burst .. ")")
local y0 = {}
for _, f in ipairs(burst) do y0[f] = pos[f][2] end
Tick(60, 0, 0)
local down = 0
for _, f in ipairs(burst) do if f._shown and pos[f][2] < y0[f] then down = down + 1 end end
assert(down > 0, "the burst settles downwards")
Tick(160, 0, 0)
assert(#Flakes(true) == 0, "and clears")
-- not too often: a long shake gives a burst every so often, not every frame
local shown = 0
for i = 1, 40 do Shake(10) end
assert(#Flakes(true) <= 48, "pool capped")
Tick(200, 0, 0)

-- 3. an ordinary ring doesn't snow, even with a snowflake trail
NS.ApplyPreset(1)
DB.trail.style = 10
Shake()
assert(#Flakes(true) == 0, "no burst without a festive ring")
Tick(200, 0, 0)

-- 4. picking a festive look from the greeting starts with a flurry
DATE = { year = 2026, month = 12, day = 20 }
function date() return DATE end
NS.WearWinter("Fairy Lights")
Tick(2, 0, 0)
assert(#Flakes(true) >= 16, "a flurry when you put it on")
print("SNOW OK")
