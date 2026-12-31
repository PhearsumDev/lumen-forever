-- Lumen: cursor ring + trail
local ADDON, ns = ...
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
ns.MEDIA = MEDIA
ns.VERSION = "1.22.2"   -- keep in step with ## Version in Lumen.toc

local GetCursorPosition, GetTime = GetCursorPosition, GetTime
local sin, cos, sqrt, pi, floor, random, min, max = math.sin, math.cos, math.sqrt, math.pi, math.floor, math.random, math.min, math.max
local abs = math.abs

-- Ring textures are drawn with the ring at 72% of the texture's width,
-- so the texture has to be scaled up for "size" to mean the ring's visible diameter.
local RING_FRACTION = 0.72

ns.RING_STYLES = {
    { name = "Hairline",  tex = "ring_thin" },
    { name = "Classic",   tex = "ring_classic" },
    { name = "Bold",      tex = "ring_bold" },
    { name = "Soft Glow", tex = "ring_soft" },
    { name = "Double",    tex = "ring_double" },
    { name = "Dotted",    tex = "ring_dotted" },
    { name = "Dashed",    tex = "ring_dashed" },
    { name = "Reticle",   tex = "fx_reticle_icon", kind = "reticle" },
    { name = "Runes",     tex = "fx_runes",        kind = "runes" },
    -- 1.10 Founder's Laurel: a classic ring wearing a laurel wreath (tex is the picker icon)
    { name = "Laurel",    tex = "fx_laurel_icon",  ringTex = "ring_classic", laurel = true },
    -- 1.18 Winter Veil. fullColour: the texture has its own colours, so it's never tinted
    { name = "Candy Cane",   tex = "ring_candy",  fullColour = true, snowy = true },
    { name = "Fairy Lights", tex = "ring_lights", fullColour = true, twinkle = true, snowy = true },
    { name = "Vine",      tex = "ring_vine" },            -- 1.22, for the druid look
}
local RETICLE_STYLE, RUNES_STYLE, LAUREL_STYLE, CANDY_STYLE, LIGHTS_STYLE = 8, 9, 10, 11, 12

ns.TRAIL_STYLES = {
    { name = "Glow",    tex = "p_glow" },
    { name = "Spark",   tex = "p_spark" },
    { name = "Star",    tex = "p_star",    spin = true },
    { name = "Bubble",  tex = "p_bubble" },
    { name = "Diamond", tex = "p_diamond" },
    { name = "Heart",   tex = "p_heart" },
    { name = "Confetti", tex = "p_confetti", spin = true, confetti = true },   -- 1.10: tumbles and falls
    { name = "Peppermint", tex = "p_peppermint", spin = true, fullColour = true },  -- 1.18 Winter Veil
    { name = "Bulb",     tex = "p_bulb" },
    { name = "Snowflake", tex = "p_snowflake", spin = true, snow = true },   -- drifts down, swaying
    -- 1.22, for the class looks, though anyone can use them. How each one moves:
    --   rise = upward speed, from and to (negative falls); spread = sideways speed; sway = side to side
    --   tumble = turning speed; flutter = narrows and widens as it turns; aim = points the way you moved
    --   grow = swells instead of shrinking; alpha = how solid; linger = holds its brightness; glint = twinkles
    --   vary = other colours mixed in: { r, g, b, from, to }; scale = drawn bigger than the Size slider says,
    --   so 16 px suits every style; roll = settings Surprise me gives it; bolt = drawn as lightning
    { name = "Ember",   tex = "p_spark", rise = { 20, 42 }, spread = 14, linger = true, own = true,
      vary = { { 1, 0.80, 0.35, 0, 0.7 } }, roll = { life = 0.75, spacing = 7 } },
    { name = "Mote",    tex = "p_glow", rise = { 25, 52 }, spread = 18, linger = true, own = true,
      vary = { { 1, 1, 0.9, 0, 0.6 } }, roll = { life = 1.2, spacing = 13 } },
    { name = "Arrow",   tex = "p_arrow", spin = true, aim = true, scale = 1.3, own = true,
      roll = { life = 0.4, spacing = 16, additive = false, shrink = false } },
    { name = "Smoke",   tex = "p_smoke", spin = true, rise = { 5, 13 }, spread = 9, sway = 16, tumble = 0.8, grow = 1.1, alpha = 0.45,
      scale = 2.5, own = true, vary = { { 0.25, 0.22, 0.32, 0, 0.4 } }, roll = { life = 1.15, spacing = 9, additive = false } },
    { name = "Feather", tex = "p_feather", spin = true, rise = { -40, -20 }, spread = 5, sway = 42, tumble = 1.6, flutter = true, linger = true,
      scale = 1.75, own = true, roll = { life = 1.5, spacing = 28, additive = false, shrink = false } },
    { name = "Shard",   tex = "p_shard", spin = true, rise = { -32, -14 }, spread = 26, tumble = 2.8, glint = true, linger = true,
      scale = 1.6, own = true, vary = { { 1, 1, 1, 0, 0.5 } }, roll = { life = 1, spacing = 14 } },
    { name = "Leaf",    tex = "p_leaf", spin = true, rise = { -44, -22 }, spread = 6, sway = 46, tumble = 2, flutter = true, linger = true,
      scale = 1.5, own = true, vary = { { 1, 1, 0.8, 0, 0.2 }, { 0.95, 0.66, 0.2, 0.85, 1 }, { 1, 1, 0.8, 0, 0.2 }, { 0.86, 0.4, 0.17, 0.85, 1 } },
      roll = { life = 1.5, spacing = 24, additive = false, shrink = false } },
    { name = "Lightning", tex = "p_bolt", bolt = true, own = true, roll = { life = 0.6 } },
}

ns.defaults = {
    enabled = true,
    ring = {
        classColour = false,            -- 1.12: use your class's colour (everything set to "Ring" follows)
        enabled = true, style = 4, size = 46, alpha = 0.95,
        r = 0.55, g = 0.78, b = 1.0,
        rainbow = false, rainbowSpeed = 0.15,
        pulse = true, pulseSpeed = 1.0, pulseDepth = 0.08,
        spin = 0,
        halo = true, haloAlpha = 0.5,
        shadow = true, shadowAlpha = 0.55,
        additive = false,
        offsetX = 0, offsetY = 0,      -- screen pixels: +X right, +Y down
    },
    trail = {
        enabled = true, style = 2, size = 16, life = 0.45, spacing = 6, alpha = 0.85,
        r = 0.55, g = 0.78, b = 1.0,
        matchRing = true, rainbow = false,
        shrink = true, drift = false, additive = true,
        followRing = true,             -- start where the ring is (uses the ring's offset)
        offsetX = 0, offsetY = 0,      -- only used when followRing is off
    },
    general = {
        combatOnly = false, hideMouselook = true, shake = true,
        fadeIdle = false, idleDelay = 3,
    },
    -- 1.21 hovering: grow over things you can click, by so many per cent; colour by who it is.
    -- e_ = enemies, n_ = neutral, f_ = friends; trail = the trail takes the colour too; ui = buttons and bags count
    hover = { grow = false, by = 25, colour = false, trail = true, ui = false,
              e_r = 1.0, e_g = 0.29, e_b = 0.24, n_r = 1.0, n_g = 0.82, n_b = 0.24, f_r = 0.31, f_g = 0.88, f_b = 0.35 },
    -- 1.21 key pings: what holding each key shows ("none", "ping", "light" or "lines"), after so many seconds
    keys = { enabled = false, shift = "ping", ctrl = "none", alt = "none", hold = 0.25 },
    -- 1.1 extras
    sonar = { enabled = false, interval = 3, size = 130, alpha = 0.8, matchRing = true, r = 0.30, g = 1.0, b = 0.85 },
    -- 1.10 fireworks (replace the spotlight): interval 0 = shake only; size scales the burst;
    -- colourful = mixed colours, otherwise matchRing / r g b; levelUp = a show when you level
    fireworks = { enabled = false, interval = 0, size = 1.0, colourful = true, levelUp = true,
                  matchRing = true, r = 1.0, g = 0.86, b = 0.45 },
    -- 1.7 GCD ring. placement "inside"/"outside"; thickness 1 thin, 2 medium, 3 bold
    gcd = { enabled = false, placement = "outside", thickness = 2, alpha = 0.9, matchRing = true,
            r = 1.0, g = 1.0, b = 1.0, flash = true, reticleTighten = true },
    -- 1.9 swing timer: outer ring, left half main hand / ranged, right half off hand.
    -- m_ = main hand and ranged colour, o_ = off hand colour; thickness 1 thin, 2 medium, 3 bold
    swing = { enabled = false, melee = true, ranged = true, thickness = 2, alpha = 0.9, flash = true,
              m_matchRing = false, m_r = 1.0, m_g = 0.86, m_b = 0.45,
              o_matchRing = false, o_r = 1.0, o_g = 0.55, o_b = 0.78 },
    -- 1.17 casts on the GCD ring. c_ = cast colour, h_ = channels, f_ = interrupted.
    -- drain = channels empty; flash = a flash when a cast lands; failFlash = red flash when interrupted
    cast = { enabled = false, drain = true, flash = true, failFlash = true,
             c_matchRing = false, c_r = 0.77, c_g = 0.59, c_b = 1.0,
             h_matchRing = false, h_r = 0.47, h_g = 0.86, h_b = 1.0,
             f_matchRing = false, f_r = 1.0, f_g = 0.31, f_b = 0.27 },
    -- 1.14 power: an arc for rage / energy / mana under the cursor, combo points as pips on top.
    -- b_ = the arc's colour, c_ = the pips'; *_auto = by power type. thickness 1-3, pipShape 1 dots 2 diamonds 3 bars
    power = { enabled = false, bar = true, combo = true, mana = true, inCombatOnly = false, thickness = 2, pipShape = 1,
              alpha = 0.9, pulse = true,
              b_auto = true, b_matchRing = false, b_r = 1.0, b_g = 0.80, b_b = 0.25,
              c_auto = true, c_matchRing = false, c_r = 1.0, c_g = 0.47, c_b = 0.24 },
    -- 1.3 sword cursor (test). Positions and length are in screen pixels,
    -- measured from the game cursor's click point: right and down.
    sword = { enabled = false, right = 11, down = 9, length = 112, angle = 45, hideOnTargets = false,
              ball = true, trail = true, matchRing = false, r = 0.45, g = 0.72, b = 1.0 },
}

local function CopyDefaults(src, dst)
    if type(dst) ~= "table" then dst = {} end
    for k, v in pairs(src) do
        if type(v) == "table" then
            dst[k] = CopyDefaults(v, dst[k])
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
    return dst
end
ns.CopyDefaults = CopyDefaults

function ns.HSV(h, s, v)
    h = (h % 1) * 6
    local i = floor(h)
    local f = h - i
    local p, q, t = v * (1 - s), v * (1 - s * f), v * (1 - s * (1 - f))
    if i == 0 then return v, t, p
    elseif i == 1 then return q, v, p
    elseif i == 2 then return p, v, t
    elseif i == 3 then return p, q, v
    elseif i == 4 then return t, p, v
    else return v, p, q end
end
local HSV = ns.HSV

-- Rotate a texture's image counter-clockwise by `a` radians around its centre.
-- Done with texcoords rather than SetRotation, which also shrinks the image to
-- about 71%. Anything rotated this way must have a transparent border, since
-- the corners sample outside the image.
local cos_, sin_ = math.cos, math.sin
local CORNERS = { -0.5, 0.5, -0.5, -0.5, 0.5, 0.5, 0.5, -0.5 }   -- UL, LL, UR, LR (x right, y up)
local tc = {}
function ns.Rotate(tex, a)
    if a == 0 then tex:SetTexCoord(0, 1, 0, 1) return end
    local c, s = cos_(a), sin_(a)
    for i = 1, 8, 2 do
        local x, y = CORNERS[i], CORNERS[i + 1]
        tc[i] = 0.5 + (x * c + y * s)
        tc[i + 1] = 0.5 - (-x * s + y * c)
    end
    tex:SetTexCoord(tc[1], tc[2], tc[3], tc[4], tc[5], tc[6], tc[7], tc[8])
end
local Rotate = ns.Rotate

-- Textures that get rotated clamp to transparent outside the image.
local function SetClampedTexture(tex, path)
    if not pcall(tex.SetTexture, tex, path, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") then
        tex:SetTexture(path)
    end
end

------------------------------------------------------------------------
-- Frames
------------------------------------------------------------------------
local host = CreateFrame("Frame", "LumenHost", UIParent)
host:SetAllPoints(UIParent)
host:SetFrameStrata("TOOLTIP")
host:SetFrameLevel(120)
host:EnableMouse(false)
ns.host = host

local shadow = host:CreateTexture(nil, "BACKGROUND")
shadow:SetTexture(MEDIA .. "ring_shadow")
local halo = host:CreateTexture(nil, "BORDER")
halo:SetTexture(MEDIA .. "ring_halo")
halo:SetBlendMode("ADD")
local ring = host:CreateTexture(nil, "ARTWORK")
-- Laurel ring style: the wreath (tinted) and its ribbon (its own red), drawn at 1.5x the ring texture
local LAUREL_SCALE = 1.5
local laurel = host:CreateTexture(nil, "ARTWORK", nil, 1)
laurel:SetTexture(MEDIA .. "fx_laurel"); laurel:Hide()
local ribbon = host:CreateTexture(nil, "ARTWORK", nil, 2)
ribbon:SetTexture(MEDIA .. "fx_laurel_ribbon"); ribbon:Hide()
-- Fairy Lights: two glow layers over the bulbs, half the bulbs each, that brighten in turn
local twinkleA = host:CreateTexture(nil, "ARTWORK", nil, 3)
twinkleA:SetTexture(MEDIA .. "ring_lights_a"); twinkleA:SetBlendMode("ADD"); twinkleA:Hide()
local twinkleB = host:CreateTexture(nil, "ARTWORK", nil, 3)
twinkleB:SetTexture(MEDIA .. "ring_lights_b"); twinkleB:SetBlendMode("ADD"); twinkleB:Hide()

local MAX_PARTICLES = 90
local particles = {}
local nextParticle = 1

local function GetParticle(i)
    local p = particles[i]
    if not p then
        local t = host:CreateTexture(nil, "BACKGROUND", nil, -2)
        t:Hide()
        p = { tex = t, age = 0, life = 1, active = false }
        particles[i] = p
    end
    return p
end

------------------------------------------------------------------------
-- Extras: reticle, rune circle, sonar (fireworks live in Fireworks.lua)
------------------------------------------------------------------------
ns.EXTRAS = { "sonar", "fireworks" }

-- Reticle: four corner brackets. Each bracket texture has its corner at
-- 10/64 in from its top-left, and is flipped with texcoords for the others.
local BR_CORNER = 10 / 64
local RETICLE = {
    { "TOPLEFT",     -1,  1, 0, 1, 0, 1 },
    { "TOPRIGHT",     1,  1, 1, 0, 0, 1 },
    { "BOTTOMLEFT",  -1, -1, 0, 1, 1, 0 },
    { "BOTTOMRIGHT",  1, -1, 1, 0, 1, 0 },
}
local brackets = {}
for i, def in ipairs(RETICLE) do
    local sh = host:CreateTexture(nil, "BORDER", nil, 1)
    sh:SetTexture(MEDIA .. "fx_bracket_shadow")
    sh:SetTexCoord(def[4], def[5], def[6], def[7])
    sh:Hide()
    local t = host:CreateTexture(nil, "ARTWORK", nil, 1)
    t:SetTexture(MEDIA .. "fx_bracket")
    t:SetTexCoord(def[4], def[5], def[6], def[7])
    t:Hide()
    brackets[i] = { tex = t, shadow = sh, def = def }
end
local ticks = host:CreateTexture(nil, "ARTWORK", nil, 1)
ticks:SetTexture(MEDIA .. "fx_ticks")
ticks:Hide()

-- Rune circle: outer ring sits at 80% of the texture
local runeGlow = host:CreateTexture(nil, "BORDER", nil, 2)
runeGlow:SetTexture(MEDIA .. "ring_halo")
runeGlow:SetBlendMode("ADD")
runeGlow:Hide()
local runeTex = host:CreateTexture(nil, "ARTWORK", nil, 2)
SetClampedTexture(runeTex, MEDIA .. "fx_runes")
runeTex:Hide()

-- Sonar: a small pool of expanding rings
local SONAR_MAX = 6
local pings, nextPing = {}, 1
for i = 1, SONAR_MAX do
    local t = host:CreateTexture(nil, "BORDER", nil, 3)
    t:SetTexture(MEDIA .. "ring_soft")
    t:Hide()
    pings[i] = { tex = t, age = 0, life = 1.4, active = false }
end

-- Sword held under the game cursor. The game always draws its cursor on
-- top, so a sword placed with its grip under the gauntlet's fist looks held.
-- Texture: sword upright, tip at the top, 94% of the texture tall, grip
-- centred 26% below the middle.
local SWORD_FRACTION, SWORD_GRIP = 0.94, 0.26
local sword = host:CreateTexture(nil, "OVERLAY", nil, 5)
SetClampedTexture(sword, MEDIA .. "fx_sword")
sword:Hide()

-- Lightning ball in the sword's hole: soft halo, bright core, two crackling arcs.
-- The hole sits just above the texture's middle (x -0.5%, y +3.8% of its side).
local HOLE_X, HOLE_Y = -0.005, 0.038
ns.SWORD = { fraction = SWORD_FRACTION, grip = SWORD_GRIP, holeX = HOLE_X, holeY = HOLE_Y }     -- for the settings picture
local function Glow(tex, sub)
    local t = host:CreateTexture(nil, "OVERLAY", nil, sub)
    SetClampedTexture(t, MEDIA .. tex)
    t:SetBlendMode("ADD")
    t:Hide()
    return t
end
local ballHalo, ballCore = Glow("p_glow", 6), Glow("p_spark", 7)
local arcs = { Glow("fx_arc1", 7), Glow("fx_arc2", 7) }
for _, a in ipairs(arcs) do a.rot, a.alpha, a.next = 0, 1, 0 end
local function HideBall()
    ballHalo:Hide(); ballCore:Hide(); arcs[1]:Hide(); arcs[2]:Hide()
end

-- Lightning: a recent path drawn as a jagged polyline of Line regions (glow +
-- core), re-jittered many times a second so it crackles. The sword's ball leaves
-- one, and so does the Lightning trail; the settings picture draws its own.
local canLine = host.CreateLine ~= nil
ns.canLine = canLine
local BOLT_MAX = 28
function ns.NewBolt(parent, layer, sub)
    local B = { n = 0, x = {}, y = {}, t = {} }
    local jx, jy, mx, my = {}, {}, {}, {}
    local lines, drawn, nextJitter = {}, 0, 0
    local function New(up)
        local l = parent:CreateLine(nil, layer, nil, sub + up)
        l:SetTexture(MEDIA .. "fx_beam")
        l:SetBlendMode("ADD")
        l:Hide()
        return l
    end
    local function Seg(i, x1, y1, x2, y2, gw, cw, r, g, b, a)
        local p = lines[i]
        if not p then p = { glow = New(0), core = New(1) }; lines[i] = p end
        p.glow:SetStartPoint("BOTTOMLEFT", parent, x1, y1); p.glow:SetEndPoint("BOTTOMLEFT", parent, x2, y2)
        p.glow:SetThickness(gw); p.glow:SetVertexColor(r, g, b, a * 0.55); p.glow:Show()
        p.core:SetStartPoint("BOTTOMLEFT", parent, x1, y1); p.core:SetEndPoint("BOTTOMLEFT", parent, x2, y2)
        p.core:SetThickness(cw); p.core:SetVertexColor(0.85 + r * 0.15, 0.9 + g * 0.1, 1, a); p.core:Show()
    end
    local function HideFrom(i)
        for k = i, drawn do local p = lines[k]; if p then p.glow:Hide(); p.core:Hide() end end
        drawn = min(drawn, i - 1)
    end
    function B.Clear() B.n = 0; if drawn > 0 then HideFrom(1) end end
    function B.Age(now, life)                                -- forget the old end of the path
        local keep = 0
        for i = 1, B.n do
            if now - B.t[i] < life then
                keep = keep + 1
                B.x[keep], B.y[keep], B.t[keep] = B.x[i], B.y[i], B.t[i]
            end
        end
        B.n = keep
    end
    function B.Add(x, y, now, step, most)                    -- where it is now, once it's moved far enough
        local n = B.n
        if n == 0 or (x - B.x[n]) ^ 2 + (y - B.y[n]) ^ 2 >= step * step then
            if n >= (most or BOLT_MAX) then
                for i = 1, n - 1 do B.x[i], B.y[i], B.t[i] = B.x[i + 1], B.y[i + 1], B.t[i + 1] end
                n = n - 1
            end
            n = n + 1
            B.n, B.x[n], B.y[n], B.t[n] = n, x, y, now
        else
            B.t[n] = now                                     -- keep the head alive while still
        end
    end
    -- size: how big the lightning is; pinned: the newest point is held to its spot
    function B.Draw(now, life, size, r, g, b, alpha, pinned)
        local J = 0.07 * size
        if now >= nextJitter then                            -- re-crackle
            nextJitter = now + 0.04
            for i = 1, BOLT_MAX do
                jx[i], jy[i] = (random() - 0.5) * J, (random() - 0.5) * J
                mx[i], my[i] = (random() - 0.5) * J * 1.6, (random() - 0.5) * J * 1.6
            end
        end
        local gw, cw = max(3, 0.1 * size), max(1.2, 0.028 * size)
        local n = 0
        for i = B.n, 2, -1 do                                -- newest to oldest
            local fade = 1 - (now - B.t[i - 1]) / life
            if fade > 0 then
                local x1, y1 = B.x[i], B.y[i]
                if i ~= B.n or not pinned then x1, y1 = x1 + jx[i], y1 + jy[i] end
                local x2, y2 = B.x[i - 1] + jx[i - 1], B.y[i - 1] + jy[i - 1]
                local hx, hy = (x1 + x2) / 2 + mx[i], (y1 + y2) / 2 + my[i]
                local a = fade * fade * alpha
                n = n + 1; Seg(n, x1, y1, hx, hy, gw, cw, r, g, b, a)
                n = n + 1; Seg(n, hx, hy, x2, y2, gw, cw, r, g, b, a)
                if mx[i] > J * 0.62 then                     -- the odd fork off a joint
                    n = n + 1; Seg(n, hx, hy, hx + my[i] * 2.2, hy - mx[i] * 2.2, gw * 0.7, cw * 0.8, r, g, b, a * 0.7)
                end
            end
        end
        if n > drawn then drawn = n end
        HideFrom(n + 1)
    end
    return B
end
local swordBolt = canLine and ns.NewBolt(host, "OVERLAY", 3)
local trailBolt = canLine and ns.NewBolt(host, "BACKGROUND", -2)

-- True when the cursor is over a unit or a world object with a tooltip, where
-- the game swaps the gauntlet for an attack, loot or talk cursor. Guarded with
-- pcall because unit data can be locked away from addons on some clients.
local function OverTarget()
    local ok, res = pcall(function()
        if UnitExists("mouseover") then return true end
        if GameTooltip:IsShown() and GameTooltip:GetOwner() == UIParent then return true end
        return false
    end)
    return ok and res == true
end

------------------------------------------------------------------------
-- State
------------------------------------------------------------------------
local db
local lastX, lastY, spawnX, spawnY
local speed, boost = 0, 0
local spinAngle, clock = 0, 0
local lastMoveTime = 0
local visAlpha = 1
local runeAngle, sonarTimer, lastPing = 0, 0, -10

-- your class's colour, as the game colours class names (looked up once)
local classR, classG, classB, className
local function ClassColour()
    if not classR then
        local ok, name, file = pcall(UnitClass, "player")
        local c
        if ok and type(file) == "string" then
            className = name
            if C_ClassColor and C_ClassColor.GetClassColor then
                local ok2, cc = pcall(C_ClassColor.GetClassColor, file)
                if ok2 and cc then c = cc end
            end
            if not c and RAID_CLASS_COLORS then c = RAID_CLASS_COLORS[file] end
        end
        if c and type(c.r) == "number" then classR, classG, classB = c.r, c.g, c.b end
    end
    return classR, classG, classB
end
ns.ClassColour = ClassColour
function ns.ClassName() ClassColour(); return className end

local function RingColor()
    local r = db.ring
    if r.classColour then
        local cr, cg, cb = ClassColour()
        if cr then return cr, cg, cb end
    end
    if r.rainbow then return HSV(clock * r.rainbowSpeed, 0.65, 1) end
    return r.r, r.g, r.b
end

ns.RingColor = RingColor
ns.RING_FRACTION = RING_FRACTION

-- Hovering (Reactions.lua) makes the ring and everything around it bigger and
-- colours the ring. It's set just before drawing and cleared straight after,
-- both here and in the settings picture, so nothing else ever sees it.
-- pop: a short flash, for when the colour it's taking on is close to its own.
local hoverGrow, hoverTint, hoverR, hoverG, hoverB, hoverTrail, hoverPop = 1, 0, 1, 1, 1, false, 0
function ns.SetHover(grow, tint, r, g, b, trail, pop)
    hoverGrow, hoverTint, hoverTrail, hoverPop = grow or 1, tint or 0, trail, pop or 0
    if r then hoverR, hoverG, hoverB = r, g, b end
end
function ns.RingSize(D) return D.ring.size * hoverGrow end
function ns.Tint(forTrail, r, g, b)
    if hoverTint == 0 or (forTrail and not hoverTrail) then return r, g, b end
    r, g, b = r + (hoverR - r) * hoverTint, g + (hoverG - g) * hoverTint, b + (hoverB - b) * hoverTint
    if hoverPop > 0 then r, g, b = r + (1 - r) * hoverPop, g + (1 - g) * hoverPop, b + (1 - b) * hoverPop end
    return r, g, b
end
function ns.HoverPop() return hoverPop end

local function ExtraColor(e)
    if e.matchRing then return RingColor() end
    return e.r, e.g, e.b
end

local function EmitPing()
    local p = pings[nextPing]
    nextPing = nextPing % SONAR_MAX + 1
    p.age, p.active = 0, true
    lastPing = clock
end

function ns.ApplySettings()
    if not db then return end
    local r, t = db.ring, db.trail
    local style = ns.RING_STYLES[r.style] or ns.RING_STYLES[1]
    SetClampedTexture(ring, MEDIA .. (style.ringTex or style.tex))
    ring:SetBlendMode(r.additive and "ADD" or "BLEND")
    local ts = ns.TRAIL_STYLES[t.style] or ns.TRAIL_STYLES[1]
    for i = 1, MAX_PARTICLES do
        local p = particles[i]
        if p then
            SetClampedTexture(p.tex, MEDIA .. ts.tex)
            p.tex:SetBlendMode(t.additive and "ADD" or "BLEND")
            p.styled = t.style
            if not ts.spin then Rotate(p.tex, 0) end
        end
    end
    if not (db.enabled and r.enabled) then
        ring:Hide(); halo:Hide(); shadow:Hide()
    end
    if not (db.enabled and t.enabled) then
        for i = 1, MAX_PARTICLES do
            local p = particles[i]
            if p then p.active = false; p.tex:Hide() end
        end
    end
end

-- dx, dy: which way the cursor is going, for the styles that point
local function SpawnParticle(x, y, dx, dy)
    local t = db.trail
    local p = GetParticle(nextParticle)
    nextParticle = nextParticle % MAX_PARTICLES + 1
    local ts = ns.TRAIL_STYLES[t.style] or ns.TRAIL_STYLES[1]
    if not p.styled or p.styled ~= t.style then
        SetClampedTexture(p.tex, MEDIA .. ts.tex)
        p.tex:SetBlendMode(t.additive and "ADD" or "BLEND")
        p.styled = t.style
        if not ts.spin then Rotate(p.tex, 0) end
    end
    p.x, p.y, p.age, p.life, p.active = x, y, 0, t.life, true
    p.hue = clock * 0.35
    if t.drift then
        local a = random() * pi * 2
        local s = 8 + random() * 22
        p.vx, p.vy = cos(a) * s, sin(a) * s + 14
    else
        p.vx, p.vy = 0, 0
    end
    p.spin, p.shade, p.sway, p.turn, p.to, p.big, p.amp, p.flip = nil, nil, nil, nil, nil, nil, nil, nil
    if ts.own then                                       -- the 1.22 styles
        p.big = 0.8 + random() * 0.35
        if ts.rise then
            p.vx, p.vy = (random() - 0.5) * 2 * (ts.spread or 0) + 0.01, ts.rise[1] + random() * (ts.rise[2] - ts.rise[1])
        end
        if ts.sway then p.sway, p.amp = random() * pi * 2, ts.sway end
        if ts.tumble then p.turn = (random() - 0.5) * 2 * ts.tumble end
        if ts.flutter then p.flip = random() * pi end
        if ts.vary then
            local v = ts.vary[random(#ts.vary)]
            p.to, p.shade = v, v[4] + random() * (v[5] - v[4])
        end
    end
    if ts.snow then
        -- snow drifts down slowly, swaying side to side and turning gently
        p.vx, p.vy = (random() - 0.5) * 6 + 0.01, -(12 + random() * 16)
        p.sway = random() * pi * 2
        p.turn = (random() - 0.5) * 2
    end
    if ts.confetti then
        -- confetti flutters down, spinning and flipping, some flecks paler than others
        p.vx, p.vy = (random() - 0.5) * 30, -(16 + random() * 26)
        p.spin = (random() - 0.5) * 9
        p.flip = random() * pi
        p.shade = (random() < 0.35) and 1 or random() * 0.35
    end
    if ts.spin then
        p.rot = random() * pi
        if ts.aim and dx then p.rot = math.atan2(dy, dx) end
        Rotate(p.tex, p.rot)
    end
    p.tex:Show()
end

-- Is the cursor over the game world (not over a window or button)?
function ns.OverWorld()
    if GetMouseFoci then
        local ok, foci = pcall(GetMouseFoci)
        if ok and type(foci) == "table" then return foci[1] == nil or foci[1] == WorldFrame end
    end
    if GetMouseFocus then
        local ok, f = pcall(GetMouseFocus)
        if ok then return f == nil or f == WorldFrame end
    end
    return true
end

local function ShouldShow(turning)
    if not db.enabled then return false end
    local g = db.general
    if g.hideMouselook and turning then return false end
    -- InCombatLockdown is a plain boolean on every client; unit combat state
    -- can come back as a secret value on the Forever beta.
    if g.combatOnly and not InCombatLockdown() then return false end
    return true
end

------------------------------------------------------------------------
-- Per-frame update
------------------------------------------------------------------------
-- Ring shapes. The ring is one of three kinds: a textured ring, the reticle
-- (four corner brackets) or the rune circle. Only one kind shows at a time.
local function HideRingParts(kind)
    if kind ~= "ring" then ring:Hide(); halo:Hide(); laurel:Hide(); ribbon:Hide(); twinkleA:Hide(); twinkleB:Hide() end
    if kind ~= "ring" and kind ~= "runes" then shadow:Hide() end
    if kind ~= "reticle" then
        for i = 1, 4 do brackets[i].tex:Hide(); brackets[i].shadow:Hide() end
        ticks:Hide()
    end
    if kind ~= "runes" then runeTex:Hide(); runeGlow:Hide() end
end

local function Place(tex, self, x, y, size)
    tex:ClearAllPoints()
    tex:SetPoint("CENTER", self, "BOTTOMLEFT", x, y)
    tex:SetSize(size, size)
end

local function UpdateRing(self, x, y, elapsed, flare, boost)
    local r = db.ring
    if not (r.enabled and visAlpha > 0.01) then HideRingParts(nil) return end
    local style = ns.RING_STYLES[r.style] or ns.RING_STYLES[1]
    local kind = style.kind or "ring"
    HideRingParts(kind)

    local cr, cg, cb = ns.Tint(false, RingColor())
    local fr, fg, fb = ns.Tint(false, 1, 1, 1)              -- for rings with their own colours
    local rsize = ns.RingSize(db)
    local pulse = r.pulse and (1 + sin(clock * r.pulseSpeed * pi * 2) * r.pulseDepth) or 1
    local a = r.alpha * visAlpha
    if r.spin ~= 0 and kind ~= "reticle" then
        spinAngle = (spinAngle + r.spin * elapsed * pi / 180) % (pi * 2)
    else
        spinAngle = 0
    end

    if kind == "reticle" then
        local box = rsize * pulse
        local tighten = 0                                   -- brackets close in as the GCD runs
        if ns.gcd and ns.gcd.progress and ns.GCDOnReticle and ns.GCDOnReticle(db) then
            tighten = (1 - ns.gcd.progress) * 0.9
        end
        local R = box / 2 * (1 + flare * 1.4 + tighten)     -- and fly out on a shake
        local s = box * 0.5
        local off = R + s * BR_CORNER
        for i = 1, 4 do
            local b = brackets[i]
            local d = b.def
            local px, py = x + d[2] * off, y + d[3] * off
            if r.shadow then
                b.shadow:ClearAllPoints()
                b.shadow:SetPoint(d[1], self, "BOTTOMLEFT", px, py)
                b.shadow:SetSize(s, s)
                b.shadow:SetVertexColor(0, 0, 0, a * 0.6)
                b.shadow:Show()
            else
                b.shadow:Hide()
            end
            b.tex:ClearAllPoints()
            b.tex:SetPoint(d[1], self, "BOTTOMLEFT", px, py)
            b.tex:SetSize(s, s)
            b.tex:SetVertexColor(cr, cg, cb, a)
            b.tex:Show()
        end
        Place(ticks, self, x, y, box)
        ticks:SetVertexColor(cr, cg, cb, a * (1 - boost))
        ticks:Show()
    elseif kind == "runes" then
        local grow = pulse * (1 + flare * 1.0)
        Place(runeTex, self, x, y, rsize / 0.8 * grow)     -- outer ring at 80% of the texture
        Rotate(runeTex, spinAngle)
        runeTex:SetVertexColor(cr, cg, cb, a)
        runeTex:Show()
        local gs = rsize / RING_FRACTION * grow
        if r.halo then
            Place(runeGlow, self, x, y, gs)
            runeGlow:SetVertexColor(cr, cg, cb, min(1, r.haloAlpha * a * (1 + flare * 0.5 + ns.HoverPop() * 1.5)))
            runeGlow:Show()
        else
            runeGlow:Hide()
        end
        if r.shadow then
            Place(shadow, self, x, y, gs)
            shadow:SetVertexColor(0, 0, 0, r.shadowAlpha * a)
            shadow:Show()
        else
            shadow:Hide()
        end
    else
        local size = rsize * pulse * (1 + flare * 1.8) / RING_FRACTION
        Place(ring, self, x, y, size)
        if style.fullColour then ring:SetVertexColor(fr, fg, fb, a) else ring:SetVertexColor(cr, cg, cb, a) end
        Rotate(ring, spinAngle)
        ring:Show()
        if style.laurel then                                -- the wreath stays upright
            Place(laurel, self, x, y, size * LAUREL_SCALE)
            laurel:SetVertexColor(cr, cg, cb, a)
            laurel:Show()
            Place(ribbon, self, x, y, size * LAUREL_SCALE)
            ribbon:SetVertexColor(1, 1, 1, a)
            ribbon:Show()
        else
            laurel:Hide(); ribbon:Hide()
        end
        if style.twinkle then                               -- the bulbs light up in two sets, in turn
            local t = GetTime() * 2.2
            for i = 1, 2 do
                local tw = i == 1 and twinkleA or twinkleB
                Place(tw, self, x, y, size)
                Rotate(tw, spinAngle)
                local k = math.max(0, math.sin(t + (i - 1) * math.pi))
                tw:SetVertexColor(fr, fg, fb, a * (0.15 + 0.85 * k * k))
                tw:Show()
            end
        else
            twinkleA:Hide(); twinkleB:Hide()
        end
        if r.halo then
            Place(halo, self, x, y, size)
            halo:SetVertexColor(cr, cg, cb, min(1, r.haloAlpha * a * (1 + flare * 0.5 + ns.HoverPop() * 1.5)))
            halo:Show()
        else
            halo:Hide()
        end
        if r.shadow then
            Place(shadow, self, x, y, size)
            shadow:SetVertexColor(0, 0, 0, r.shadowAlpha * a)
            shadow:Show()
        else
            shadow:Hide()
        end
    end
end

-- Sonar (kept out of the main OnUpdate). x, y is the ring's centre.
local function UpdateExtras(self, x, y, elapsed, show, shaking, boost, flare)
    -- sonar
    local e = db.sonar
    if e.enabled then
        if show and visAlpha > 0.05 then
            sonarTimer = sonarTimer + elapsed
            if e.interval > 0 and sonarTimer >= e.interval then EmitPing(); sonarTimer = 0 end
            if shaking and clock - lastPing > 0.35 then EmitPing(); sonarTimer = 0 end
        end
        local cr, cg, cb = ExtraColor(e)
        for i = 1, SONAR_MAX do
            local p = pings[i]
            if p.active then
                p.age = p.age + elapsed
                local k = p.age / p.life
                if k >= 1 then
                    p.active = false
                    p.tex:Hide()
                else
                    local ease = 1 - (1 - k) * (1 - k)
                    local size = e.size * (0.15 + 0.85 * ease) / RING_FRACTION
                    local tex = p.tex
                    tex:ClearAllPoints()
                    tex:SetPoint("CENTER", self, "BOTTOMLEFT", x, y)
                    tex:SetSize(size, size)
                    tex:SetVertexColor(cr, cg, cb, e.alpha * (1 - k) ^ 1.6 * visAlpha)
                    tex:Show()
                end
            end
        end
    else
        for i = 1, SONAR_MAX do
            if pings[i].active then pings[i].active = false; pings[i].tex:Hide() end
        end
    end

end

-- Sword cursor, lightning ball and lightning trail (kept out of the main
-- OnUpdate so that function stays under Lua's 60-upvalue limit).
local function UpdateSword(self, x, y, scale, show)
    local e = db.sword
    local swordShown = false
    local S, bx, by = 0, 0, 0
    if e.enabled and show and not (e.hideOnTargets and OverTarget()) then
        swordShown = true
        S = e.length / SWORD_FRACTION / scale                   -- texture side, UI units
        local gx, gy = x + e.right / scale, y - e.down / scale  -- where the grip goes
        local a = e.angle * pi / 180
        local ca, sa = cos(a), sin(a)
        local k = SWORD_GRIP * S
        local cx, cy = gx - k * sa, gy + k * ca                 -- texture centre
        sword:ClearAllPoints()
        sword:SetPoint("CENTER", self, "BOTTOMLEFT", cx, cy)
        sword:SetSize(S, S)
        Rotate(sword, a)
        sword:Show()
        -- the hole, rotated with the sword
        local hx, hy = HOLE_X * S, HOLE_Y * S
        bx, by = cx + hx * ca - hy * sa, cy + hx * sa + hy * ca
    elseif sword:IsShown() then
        sword:Hide()
    end

    local lr, lg, lb = ExtraColor(e)
    if swordShown and e.ball then
        local flick = 0.85 + random() * 0.15
        ballHalo:ClearAllPoints(); ballHalo:SetPoint("CENTER", self, "BOTTOMLEFT", bx, by)
        local hs = 0.34 * S * (0.95 + 0.1 * random())
        ballHalo:SetSize(hs, hs); ballHalo:SetVertexColor(lr, lg, lb, 0.75); ballHalo:Show()
        ballCore:ClearAllPoints(); ballCore:SetPoint("CENTER", self, "BOTTOMLEFT", bx, by)
        ballCore:SetSize(0.15 * S, 0.15 * S)
        ballCore:SetVertexColor(0.8 + lr * 0.2, 0.9 + lg * 0.1, 1, flick); ballCore:Show()
        for i = 1, 2 do
            local arc = arcs[i]
            if clock >= arc.next then                            -- new crackle
                arc.next = clock + 0.05 + random() * 0.06
                SetClampedTexture(arc, MEDIA .. "fx_arc" .. random(1, 4))
                arc.rot = random() * pi * 2
                arc.alpha = 0.55 + random() * 0.45
                arc.size = (0.26 + random() * 0.1)
                Rotate(arc, arc.rot)
            end
            arc:ClearAllPoints(); arc:SetPoint("CENTER", self, "BOTTOMLEFT", bx, by)
            arc:SetSize(arc.size * S, arc.size * S)
            arc:SetVertexColor(lr, lg, lb, arc.alpha)
            arc:Show()
        end
    elseif ballCore:IsShown() then
        HideBall()
    end

    -- lightning trail from the ball
    if canLine and e.enabled and e.trail then
        local size = S > 0 and S or (e.length / SWORD_FRACTION / scale)
        swordBolt.Age(clock, 0.3)
        if swordShown then swordBolt.Add(bx, by, clock, max(3, 0.05 * S), 20) end
        swordBolt.Draw(clock, 0.3, size, lr, lg, lb, visAlpha, swordShown)
    elseif swordBolt then
        swordBolt.Clear()
    end
end

-- The trail: particles dropped along the cursor's path, or lightning.
local function SpawnTrail(self, t, ts, tx, ty, elapsed, show, looking)
    if not (t.enabled and show and visAlpha > 0.05) then spawnX, spawnY = tx, ty return end
    if ts.bolt and canLine then
        spawnX, spawnY = tx, ty
        if looking then                                  -- see below: something at the spot the cursor will come back to
            trailBolt.Add(tx + (random() - 0.5) * 18, ty + (random() - 0.5) * 18, clock, 0)
        else
            trailBolt.Add(tx, ty, clock, max(4, t.size * 0.35))
        end
        return
    end
    local sx, sy = tx - spawnX, ty - spawnY
    local d = sqrt(sx * sx + sy * sy)
    local step = max(2, t.spacing)
    if d > 400 then
        spawnX, spawnY = tx, ty
    elseif d >= step then
        local n = min(floor(d / step), 14)
        local ux, uy = sx / d, sy / d
        for _ = 1, n do
            spawnX, spawnY = spawnX + ux * step, spawnY + uy * step
            SpawnParticle(spawnX, spawnY, ux, uy)
        end
        if floor(d / step) > n then spawnX, spawnY = tx, ty end
    elseif looking then
        -- turning the camera with "Hide while turning camera" off: the cursor
        -- is frozen, so keep a gentle glow of trail at the spot it'll come back to
        self.holdTimer = (self.holdTimer or 0) + elapsed
        if self.holdTimer >= 0.12 then
            self.holdTimer = 0
            SpawnParticle(tx + (random() - 0.5) * 6, ty + (random() - 0.5) * 6)
        end
    end
end

function host.UpdateTrail(self, tx, ty, elapsed, show, looking)
    local t = db.trail
    local ts = ns.TRAIL_STYLES[t.style] or ns.TRAIL_STYLES[1]
    local bolt = ts.bolt and canLine and t.enabled
    if trailBolt then
        if bolt then trailBolt.Age(clock, t.life) else trailBolt.Clear() end
    end
    SpawnTrail(self, t, ts, tx, ty, elapsed, show, looking)
    if not t.enabled then return end

    local tr, tg, tb
    if t.matchRing then tr, tg, tb = RingColor() else tr, tg, tb = t.r, t.g, t.b end
    local rainbow = t.rainbow
    if ts.fullColour then tr, tg, tb, rainbow = 1, 1, 1, false end
    if bolt then
        if rainbow then tr, tg, tb = HSV(clock * 0.35, 0.6, 1) end
        tr, tg, tb = ns.Tint(true, tr, tg, tb)
        trailBolt.Draw(clock, t.life, t.size * 6, tr, tg, tb, t.alpha * visAlpha, not looking)
        tr, tg, tb = 0, 0, 0                              -- any particles left from another style just run out
    end
    tr, tg, tb = ns.Tint(true, tr, tg, tb)
    for i = 1, MAX_PARTICLES do
        local p = particles[i]
        if p and p.active then
            p.age = p.age + elapsed
            local k = p.age / p.life
            if k >= 1 or bolt then
                p.active = false
                p.tex:Hide()
            else
                local fade = (1 - k)
                local s = t.size * (t.shrink and (1 - 0.75 * k) or 1)
                local a = fade * fade
                if p.big then
                    s = s * p.big * (ts.scale or 1)
                    if ts.linger then a = 1 - k * k end
                    if ts.grow then
                        s = t.size * p.big * (ts.scale or 1) * (0.6 + ts.grow * k)
                        a = sin(pi * min(1, k * 0.8 + 0.2)) * (ts.alpha or 1)
                    end
                    if ts.glint then a = a * (0.65 + 0.35 * sin(p.age * 9 + p.rot)) end
                elseif p.shade then
                    a = fade
                end
                if p.vx ~= 0 or p.vy ~= 0 then
                    p.x = p.x + p.vx * elapsed
                    p.y = p.y + p.vy * elapsed
                end
                if p.sway then p.x = p.x + cos(p.age * 2.4 + p.sway) * (p.amp or 14) * elapsed end
                local tex = p.tex
                tex:ClearAllPoints()
                tex:SetPoint("CENTER", self, "BOTTOMLEFT", p.x, p.y)
                if p.spin then                       -- confetti
                    p.rot, p.flip = p.rot + p.spin * elapsed, p.flip + 7 * elapsed
                    Rotate(tex, p.rot)
                    tex:SetSize(s, s * (0.3 + 0.7 * abs(cos(p.flip))))
                elseif p.turn then                   -- snow, and most of the class looks' trails
                    p.rot = p.rot + p.turn * elapsed
                    Rotate(tex, p.rot)
                    if p.flip then
                        p.flip = p.flip + 2.6 * elapsed
                        tex:SetSize(s * (0.5 + 0.5 * abs(cos(p.flip))), s)
                    else
                        tex:SetSize(s, s)
                    end
                else
                    tex:SetSize(s, s)
                end
                a = a * t.alpha * visAlpha
                if rainbow then
                    local cr, cg, cb = ns.Tint(true, HSV(p.hue, 0.6, 1))
                    tex:SetVertexColor(cr, cg, cb, a)
                elseif p.shade then
                    local w, to = p.shade, p.to
                    local wr, wg, wb = 1, 1, 1
                    if to then wr, wg, wb = ns.Tint(true, to[1], to[2], to[3]) end
                    tex:SetVertexColor(tr + (wr - tr) * w, tg + (wg - tg) * w, tb + (wb - tb) * w, a)
                else
                    tex:SetVertexColor(tr, tg, tb, a)
                end
            end
        end
    end
end

host:SetScript("OnUpdate", function(self, elapsed)
    if not db then return end
    clock = clock + elapsed

    local scale = self:GetEffectiveScale()
    local x, y = GetCursorPosition()
    x, y = x / scale, y / scale
    if not lastX then lastX, lastY, spawnX, spawnY = x, y, x, y end

    local dx, dy = x - lastX, y - lastY
    local dist = sqrt(dx * dx + dy * dy)
    if dist > 0.5 then lastMoveTime = clock end
    -- Turning the camera: right-click the game reports; left-click dragging it
    -- doesn't, so spot that as the left button held over the world with the
    -- cursor frozen (held long enough that even a slow click doesn't count).
    local looking = IsMouselooking and IsMouselooking()
    if not looking and dist <= 0.5 and IsMouseButtonDown and IsMouseButtonDown("LeftButton") then
        self.leftHeld = self.leftHeld or clock
        looking = clock - self.leftHeld > 0.4 and ns.OverWorld()
    elseif not (IsMouseButtonDown and IsMouseButtonDown("LeftButton")) then
        self.leftHeld = nil
    end
    if looking then lastMoveTime = clock end
    if ns.KeysTick and ns.KeysTick(elapsed) then lastMoveTime = clock end      -- a key ping wakes Lumen up

    local show = ShouldShow(looking)
    local g = db.general

    -- overall visibility (fade when idle)
    local target = show and 1 or 0
    if show and g.fadeIdle and (clock - lastMoveTime) > g.idleDelay then target = 0 end
    local rate = target > visAlpha and 8 or 2.5
    visAlpha = visAlpha + (target - visAlpha) * min(1, elapsed * rate)

    -- shake to find: quick back-and-forth swells the ring
    local inst = dist / max(elapsed, 0.001)
    speed = speed + (inst - speed) * min(1, elapsed * 8)
    -- it has to turn back on itself twice, not just be fast: a quick flick
    -- across the screen isn't a shake
    local sh = self.shake
    if not sh then sh = { turns = 0, at = -1, len = 0, x = 0, y = 0 }; self.shake = sh end
    if dist > 0.5 then
        if dx * sh.x + dy * sh.y < 0 then                    -- turned back
            if sh.len > 60 then
                sh.turns = clock - sh.at < 0.4 and sh.turns + 1 or 1
                sh.at = clock
            end
            sh.x, sh.y, sh.len = dx, dy, dist
        else
            sh.x, sh.y, sh.len = sh.x + dx, sh.y + dy, sh.len + dist
        end
    end
    local shaking = show and speed > 1400 and sh.turns >= 2 and clock - sh.at < 0.25
    local want = shaking and 1 or 0
    boost = boost + (want - boost) * min(1, elapsed * (want > boost and 5 or 1.6))
    local flare = g.shake and boost or 0

    if ns.GCDTick then ns.GCDTick() end

    -- ring (any shape) and where everything that follows it sits
    local r = db.ring
    local rx, ry = x + r.offsetX / scale, y - r.offsetY / scale
    if ns.UpdateReactions then ns.UpdateReactions(self, rx, ry, elapsed, show, visAlpha) end
    UpdateRing(self, rx, ry, elapsed, flare, boost)

    -- trail
    local t = db.trail
    local tx, ty = rx, ry
    if not t.followRing then tx, ty = x + t.offsetX / scale, y - t.offsetY / scale end
    self.UpdateTrail(self, tx, ty, elapsed, show, looking)

    -- sonar, fireworks and the GCD and swing rings centre on the ring
    UpdateExtras(self, rx, ry, elapsed, show, shaking, boost, flare)
    if ns.UpdateFireworks then ns.UpdateFireworks(self, rx, ry, elapsed, show, shaking, visAlpha) end
    if ns.UpdateGCD then ns.UpdateGCD(self, rx, ry, show, visAlpha) end
    if ns.UpdateCast then ns.UpdateCast(self, rx, ry, show, visAlpha) end
    if ns.UpdateSwing then ns.UpdateSwing(self, rx, ry, show, visAlpha) end
    if ns.UpdatePower then ns.UpdatePower(self, rx, ry, show, visAlpha) end
    UpdateSword(self, x, y, scale, show)
    ns.SetHover()
    lastX, lastY = x, y
end)

------------------------------------------------------------------------
-- Presets
------------------------------------------------------------------------
ns.PRESETS = {
    { name = "Frost Wisp", color = { 0.55, 0.78, 1.0 },
      ring = { style = 4, size = 46, r = 0.55, g = 0.78, b = 1.0, rainbow = false, pulse = true, spin = 0, halo = true, additive = false },
      trail = { enabled = true, style = 2, size = 16, life = 0.45, spacing = 6, matchRing = true, rainbow = false, drift = false, additive = true } },
    { name = "Arcane Sigil", color = { 0.72, 0.5, 1.0 },
      ring = { style = 7, size = 52, r = 0.72, g = 0.5, b = 1.0, rainbow = false, pulse = false, spin = 45, halo = true, additive = false },
      trail = { enabled = true, style = 3, size = 18, life = 0.6, spacing = 10, matchRing = true, rainbow = false, drift = true, additive = true } },
    { name = "Fel Ember", color = { 0.45, 1.0, 0.25 },
      ring = { style = 2, size = 42, r = 0.45, g = 1.0, b = 0.25, rainbow = false, pulse = true, spin = 0, halo = true, additive = false },
      trail = { enabled = true, style = 1, size = 20, life = 0.55, spacing = 5, matchRing = true, rainbow = false, drift = true, additive = true } },
    { name = "Holy Light", color = { 1.0, 0.86, 0.45 },
      ring = { style = 5, size = 50, r = 1.0, g = 0.86, b = 0.45, rainbow = false, pulse = true, spin = 0, halo = true, additive = false },
      trail = { enabled = true, style = 3, size = 14, life = 0.5, spacing = 9, matchRing = true, rainbow = false, drift = false, additive = true } },
    { name = "Blood Moon", color = { 1.0, 0.25, 0.3 },
      ring = { style = 3, size = 40, r = 1.0, g = 0.25, b = 0.3, rainbow = false, pulse = false, spin = 0, halo = true, additive = false },
      trail = { enabled = true, style = 1, size = 14, life = 0.35, spacing = 4, matchRing = true, rainbow = false, drift = false, additive = true } },
    { name = "Sweetheart", color = { 1.0, 0.55, 0.78 },
      ring = { style = 6, size = 48, r = 1.0, g = 0.55, b = 0.78, rainbow = false, pulse = true, spin = 20, halo = true, additive = false },
      trail = { enabled = true, style = 6, size = 14, life = 0.7, spacing = 14, matchRing = true, rainbow = false, drift = true, additive = false } },
    { name = "Prism Comet", color = { 1.0, 1.0, 1.0 }, rainbow = true,
      ring = { style = 4, size = 44, rainbow = true, pulse = false, spin = 0, halo = true, additive = false },
      trail = { enabled = true, style = 2, size = 18, life = 0.7, spacing = 5, matchRing = false, rainbow = true, drift = false, additive = true } },
    { name = "Hunter's Mark", color = { 1.0, 0.78, 0.30 }, desc = "Reticle  ·  Glow trail",
      ring = { style = RETICLE_STYLE, size = 64, r = 1.0, g = 0.78, b = 0.30, rainbow = false, pulse = false, spin = 0, halo = false, shadow = true, additive = false },
      trail = { enabled = true, style = 1, size = 12, life = 0.3, spacing = 6, matchRing = true, rainbow = false, drift = false, additive = true } },
    { name = "Arcane Ward", color = { 0.72, 0.5, 1.0 }, desc = "Rune circle  ·  Star trail",
      ring = { style = RUNES_STYLE, size = 84, r = 0.72, g = 0.5, b = 1.0, rainbow = false, pulse = false, spin = 18, halo = true, additive = false },
      trail = { enabled = true, style = 3, size = 16, life = 0.6, spacing = 10, matchRing = true, rainbow = false, drift = true, additive = true } },
    { name = "Beacon", color = { 0.30, 1.0, 0.85 }, desc = "Sonar pings  ·  Classic ring",
      ring = { style = 2, size = 36, r = 0.30, g = 1.0, b = 0.85, rainbow = false, pulse = false, spin = 0, halo = true, additive = false },
      trail = { enabled = false },
      sonar = { enabled = true, interval = 2.5, size = 130, matchRing = true } },
    { name = "Founder's Laurel", color = { 1.0, 0.86, 0.45 }, desc = "Laurel ring  ·  Confetti  ·  Fireworks",
      ring = { style = LAUREL_STYLE, size = 46, r = 1.0, g = 0.86, b = 0.45, rainbow = false, pulse = false, spin = 0, halo = true, additive = false },
      trail = { enabled = true, style = 7, size = 9, life = 0.9, spacing = 9, matchRing = true, rainbow = false, drift = false, additive = false, shrink = false },
      fireworks = { enabled = true, interval = 0, colourful = true } },
    { name = "Minimal", color = { 1.0, 1.0, 1.0 },
      ring = { style = 1, size = 38, r = 1, g = 1, b = 1, rainbow = false, pulse = false, spin = 0, halo = false, additive = false },
      trail = { enabled = false } },
    -- 1.18 Winter Veil
    { name = "Candy Cane", color = { 1.0, 0.35, 0.40 }, desc = "Striped ring  \194\183  Snowflake trail", winter = true,
      ring = { style = CANDY_STYLE, size = 46, r = 1, g = 1, b = 1, rainbow = false, pulse = false, spin = 20, halo = false, additive = false },
      trail = { enabled = true, style = 10, size = 15, life = 0.9, spacing = 12, matchRing = false, r = 1, g = 1, b = 1,
                rainbow = false, drift = false, additive = true, shrink = true } },
    { name = "Fairy Lights", color = { 1.0, 0.80, 0.40 }, desc = "Twinkling bulbs  \194\183  Coloured lights", winter = true,
      ring = { style = LIGHTS_STYLE, size = 52, r = 1, g = 1, b = 1, rainbow = false, pulse = false, spin = 8, halo = false, additive = false },
      trail = { enabled = true, style = 9, size = 12, life = 0.6, spacing = 11, matchRing = false, r = 1, g = 1, b = 1,
                rainbow = true, drift = false, additive = true, shrink = true } },
}

-- "Did someone say....?" -- the sword replaces every other effect. Turning it
-- on remembers which effects were on and switches them off; turning it off
-- switches those back on (anything you turned on meanwhile stays on).
local SWORD_SWAPS = { "ring", "trail", "sonar", "fireworks", "gcd", "cast", "swing", "power" }
function ns.SetSword(on)
    local e = db.sword
    if on then
        if not e.enabled or type(e.saved) ~= "table" then
            local saved = {}
            for _, k in ipairs(SWORD_SWAPS) do
                saved[k] = db[k].enabled and true or false
                db[k].enabled = false
            end
            e.saved = saved
        end
        e.enabled = true
    else
        if type(e.saved) == "table" then
            for _, k in ipairs(SWORD_SWAPS) do
                if e.saved[k] then db[k].enabled = true end
            end
        end
        e.saved = nil
        e.enabled = false
    end
    ns.ApplySettings()
end

-- every setting that any look sets: one that doesn't mention it gets the
-- default, so nothing is left over from the look before (your offsets and
-- opacity, which no look sets, stay)
local lookKeys
local function LookKeys()
    if not lookKeys then
        lookKeys = { ring = {}, trail = {} }
        for _, key in ipairs(ns.EXTRAS) do lookKeys[key] = {} end
        for _, p in ipairs(ns.PRESETS) do
            for sec, keys in pairs(lookKeys) do
                for k in pairs(p[sec] or {}) do keys[k] = true end
            end
        end
    end
    return lookKeys
end

-- quiet: Lumen's doing it, not the player, so there's nothing to undo
function ns.ApplyPreset(i, quiet)
    local p = ns.PRESETS[i]
    if not p then return end
    local change = not quiet and ns.BeginChange()
    ns.DropRolledTimers()
    if p.winter then ns.BeforeWinterLook() end
    for sec, keys in pairs(LookKeys()) do
        for k in pairs(keys) do db[sec][k] = ns.defaults[sec][k] end
    end
    -- picking a look puts the sword away
    db.sword.enabled = false
    db.sword.saved = nil
    db.ring.enabled = true
    db.ring.classColour = false                       -- a look brings its own colour
    for k, v in pairs(p.ring) do db.ring[k] = v end
    for k, v in pairs(p.trail) do db.trail[k] = v end
    for _, key in ipairs(ns.EXTRAS) do
        db[key].enabled = false
        if p[key] then for k, v in pairs(p[key]) do db[key][k] = v end end
    end
    ns.ApplySettings()
    if p.winter then ns.AfterWinterLook() end
    if change then ns.EndChange(change) end
    if type(LumenDB.wearing) ~= "table" then LumenDB.wearing = {} end
    LumenDB.wearing[ns.CurrentProfile()] = { look = i, code = ns.EncodeLook("x") }
end

-- the ready-made look this profile is wearing, or nil once it's been changed
function ns.WearingLook()
    local w = type(LumenDB.wearing) == "table" and LumenDB.wearing[ns.CurrentProfile()]
    if w and ns.PRESETS[w.look] and ns.EncodeLook("x") == w.code then return w.look end
end

------------------------------------------------------------------------
-- Profile helpers
------------------------------------------------------------------------
local function DeepCopy(t)
    local c = {}
    for k, v in pairs(t) do c[k] = type(v) == "table" and DeepCopy(v) or v end
    return c
end

-- Older saves: the reticle and rune circle used to be separate effects on the
-- Extras tab. Whichever was on becomes the ring's style, keeping its size,
-- opacity and colour. The trail follows the ring unless it had its own offset.
local function Migrate(p)
    if type(p) ~= "table" then return end
    local sword = type(p.sword) == "table" and p.sword or nil
    local saved = sword and type(sword.saved) == "table" and sword.saved or nil
    local function active(key)
        return type(p[key]) == "table" and (p[key].enabled or (saved and saved[key])) and true or false
    end
    local src, style
    if active("reticle") then src, style = p.reticle, RETICLE_STYLE
    elseif active("runes") then src, style = p.runes, RUNES_STYLE end
    if src then
        if type(p.ring) ~= "table" then p.ring = {} end
        local r = p.ring
        r.style = style
        if src.size then r.size = src.size end
        if src.alpha then r.alpha = src.alpha end
        if style == RUNES_STYLE and src.spin then r.spin = src.spin end
        if style == RETICLE_STYLE then r.halo = false end
        if not src.matchRing and src.r then
            r.r, r.g, r.b, r.rainbow = src.r, src.g, src.b, false
        end
        if saved and sword.enabled then saved.ring = true else r.enabled = true end
    end
    if saved then saved.reticle, saved.runes, saved.spotlight, saved.spider = nil, nil, nil, nil end
    p.reticle, p.runes = nil, nil
    p.spotlight, p.spider = nil, nil                        -- 1.10: the spotlight (and test spider) are gone
    if type(p.general) == "table" then p.general.hideXPDividers = nil end
    if type(p.power) == "table" then p.power.combatOnly = nil end      -- 1.14.0 test builds: now inCombatOnly, off by default
    if type(p.trail) == "table" and p.trail.followRing == nil then
        p.trail.followRing = ((p.trail.offsetX or 0) == 0 and (p.trail.offsetY or 0) == 0)
    end
end
ns.Migrate = Migrate

local function SetActive(tbl)
    db = tbl
    ns.db = tbl
    if db.sword and db.sword.enabled and type(db.sword.saved) ~= "table" then
        ns.SetSword(true)
    end
    ns.ApplySettings()
end

------------------------------------------------------------------------
-- Named profiles. They live on the account (LumenDB.profiles) so every
-- character can use them; each character remembers which one it's on
-- (LumenCharDB.profileName). Characters on the same profile share it.
------------------------------------------------------------------------
local DEFAULT_PROFILE = "Default"
ns.DEFAULT_PROFILE = DEFAULT_PROFILE

function ns.CharacterName()
    local name = UnitName("player")
    if not name or name == "" or name == UNKNOWNOBJECT then name = "Character" end
    local realm = GetRealmName and GetRealmName()
    return (realm and realm ~= "") and (name .. " - " .. realm) or name
end

function ns.CurrentProfile()
    return (type(LumenCharDB) == "table" and LumenCharDB.profileName) or DEFAULT_PROFILE
end

function ns.ProfileNames()
    local names = {}
    for name in pairs(LumenDB.profiles) do
        if name ~= DEFAULT_PROFILE then names[#names + 1] = name end
    end
    table.sort(names, function(x, y) return x:lower() < y:lower() end)
    table.insert(names, 1, DEFAULT_PROFILE)
    return names
end

local function UniqueName(base)
    if not LumenDB.profiles[base] then return base end
    local i = 2
    while LumenDB.profiles[base .. " (" .. i .. ")"] do i = i + 1 end
    return base .. " (" .. i .. ")"
end

function ns.SetProfile(name)
    local p = LumenDB.profiles[name]
    if type(p) ~= "table" then return false end
    CopyDefaults(ns.defaults, p)
    if ns.KeepClassLook then ns.KeepClassLook() end
    LumenCharDB.profileName = name
    SetActive(p)
    if ns.MatchClass then ns.MatchClass() end
    return true
end

-- Returns true, or false and a reason to show the player.
function ns.NewProfile(name, copyCurrent)
    name = (name or ""):match("^%s*(.-)%s*$")
    if name == "" then return false, "Give the profile a name." end
    if #name > 32 then return false, "That name is too long (32 characters at most)." end
    if LumenDB.profiles[name] then return false, "There's already a profile called that." end
    local p = copyCurrent and DeepCopy(db) or {}
    CopyDefaults(ns.defaults, p)
    LumenDB.profiles[name] = p
    if copyCurrent and ns.CopyClassLook then ns.CopyClassLook(name) end
    ns.SetProfile(name)
    return true
end

function ns.DeleteProfile(name)
    if name == DEFAULT_PROFILE or not LumenDB.profiles[name] then return false end
    LumenDB.profiles[name] = nil
    -- a later profile of the same name mustn't inherit any of this
    local s = LumenDB.seasonal
    if type(s) == "table" and type(s.saved) == "table" then s.saved[name] = nil end
    if type(LumenDB.wearing) == "table" then LumenDB.wearing[name] = nil end
    if type(LumenDB.rolled) == "table" then LumenDB.rolled[name] = nil end
    if ns.ForgetClassLook then ns.ForgetClassLook(name) end
    if type(LumenDB.undo) == "table" then
        for i = #LumenDB.undo, 1, -1 do
            if LumenDB.undo[i].profile == name then table.remove(LumenDB.undo, i) end
        end
    end
    if ns.CurrentProfile() == name then ns.SetProfile(DEFAULT_PROFILE) end
    return true
end

------------------------------------------------------------------------
-- Undo. Picking, importing or rolling a look and resetting the profile all
-- replace what you had, so each keeps a copy first (LumenDB.undo, newest
-- last, so it survives logging out). Trying several looks in a row keeps
-- just the one you started from. Looks bring back the look alone, so a timer
-- switched on since stays on; a reset brings back the whole profile.
------------------------------------------------------------------------
local UNDO_MAX = 8
local asApplied = {}              -- profile -> the look code right after Lumen last applied one

local function UndoList()
    if type(LumenDB.undo) ~= "table" then LumenDB.undo = {} end
    return LumenDB.undo
end

-- everything = true for a reset
function ns.BeginChange(everything)
    local c = { profile = ns.CurrentProfile(), code = ns.EncodeLook("x"), all = everything and ns.ExportSettings() or nil }
    if everything then
        c.state = DeepCopy(db)
    elseif asApplied[c.profile] ~= c.code then            -- not just browsing on from the last look
        c.look, c.sword = ns.CurrentLook(), db.sword.enabled and true or false
    end
    return c
end

function ns.EndChange(c)
    if c.profile ~= ns.CurrentProfile() then return end
    local code = ns.EncodeLook("x")
    local changed
    if c.state then changed = ns.ExportSettings() ~= c.all else changed = code ~= c.code or c.sword end
    if changed and (c.state or c.look) then
        local list = UndoList()
        list[#list + 1] = { profile = c.profile, state = c.state, look = c.look, sword = c.sword }
        if #list > UNDO_MAX then table.remove(list, 1) end
    end
    asApplied[c.profile] = code
end

local function LastUndo()
    local list, name = UndoList(), ns.CurrentProfile()
    for i = #list, 1, -1 do if list[i].profile == name then return i, list[i] end end
end
function ns.CanUndo() return LastUndo() ~= nil end

function ns.Undo()
    local i, u = LastUndo()
    if not i then return false end
    table.remove(UndoList(), i)
    if u.state then
        wipe(db)
        for k, v in pairs(DeepCopy(u.state)) do db[k] = v end
        CopyDefaults(ns.defaults, db)
        ns.ApplySettings()
    else
        ns.ApplyLook(u.look)
        if u.sword then ns.SetSword(true) end
    end
    asApplied[ns.CurrentProfile()] = nil
    return true
end

-- Resets whichever profile is active.
function ns.ResetAll()
    local change = ns.BeginChange(true)
    wipe(db)
    CopyDefaults(ns.defaults, db)
    ns.ApplySettings()
    ns.EndChange(change)
end

------------------------------------------------------------------------
-- Init + slash commands
------------------------------------------------------------------------
local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffb8a6ffLumen|r  " .. (ns.Translate and ns.Translate(msg) or msg))
end
ns.Print = Print

local noticeWaiter = CreateFrame("Frame")
local pendingNotice
noticeWaiter:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_REGEN_ENABLED")
    local fn = pendingNotice
    pendingNotice = nil
    if fn then C_Timer.After(1, fn) end
end)
-- The Founder's Laurel thank-you, shown once as the Forever beta wraps up.
-- It only appears before 1 November 2026 (the beta closes at the end of
-- October; the live game opens 4 November). After that it never shows on its
-- own again. /lumen thanks shows it any time.
local FOUNDERS_UNTIL = { year = 2026, month = 11, day = 1, hour = 0, min = 0, sec = 0 }
function ns.FoundersWindowOpen()
    if type(time) ~= "function" then return false end
    local ok, now = pcall(time)
    local ok2, cutoff = pcall(time, FOUNDERS_UNTIL)
    if not (ok and ok2 and type(now) == "number" and type(cutoff) == "number") then return false end
    return now < cutoff
end
function ns.FoundersPreset()
    for i, p in ipairs(ns.PRESETS) do if p.ring.style == LAUREL_STYLE then return i end end
end
function ns.ShowFounders()
    ns.ShowNotice("Thanks for testing",
        "The Forever beta is wrapping up. Thanks to everyone who tested Lumen along the way. To celebrate, there's a "
        .. "new look: |cffffffffFounder's Laurel|r, with fireworks when you shake the mouse and a confetti trail.",
        "Try it on", function()
            ns.ApplyPreset(ns.FoundersPreset())
            if ns.RefreshOptions then ns.RefreshOptions() end
            if ns.Firework then ns.Firework(3) end
        end,
        function() LumenDB.notices.founders = true end)
end

-- Winter Veil, 16 December to 2 January. Once a year Lumen offers the two
-- festive looks. Picking one remembers your own look, separately for each
-- profile; when the event's over it's put back.
function ns.WinterVeilYear(t)
    if not t then
        if type(date) ~= "function" then return nil end
        local ok, d = pcall(date, "*t")
        if not ok or type(d) ~= "table" then return nil end
        t = d
    end
    if t.month == 12 and t.day >= 16 then return t.year end
    if t.month == 1 and t.day <= 2 then return t.year - 1 end
end
local function WinterPreset(name)
    for i, p in ipairs(ns.PRESETS) do if p.name == name then return i end end
end
-- LumenDB.seasonal = { offered = year, saved = { [profile] = { look, sword, code } } }
-- (code: the festive look exactly as it was put on)
local function Seasonal()
    if type(LumenDB.seasonal) ~= "table" then LumenDB.seasonal = {} end
    local s = LumenDB.seasonal
    if type(s.saved) ~= "table" then s.saved = {} end
    if type(s.before) == "table" then                    -- up to 1.19.0: one look for the whole account
        local name = s.profile or ns.CurrentProfile()
        s.saved[name] = s.saved[name] or { look = s.before.look, sword = s.before.sword, code = s.code }
        s.before, s.code, s.profile = nil, nil, nil
    end
    return s
end
function ns.WearingFestive()
    local st = ns.RING_STYLES[db.ring.style]
    return st and st.snowy and true or false
end
local function OwnLook() return { look = ns.CurrentLook(), sword = db.sword.enabled and true or false } end
-- called by ApplyPreset around a festive look, so swapping between the two
-- (from the greeting or the Looks page) never loses your own
function ns.BeforeWinterLook()
    local saved = Seasonal().saved
    local name = ns.CurrentProfile()
    if saved[name] and not ns.WearingFestive() then saved[name] = OwnLook() end    -- you'd moved on to something else since
end
function ns.AfterWinterLook()
    local e = Seasonal().saved[ns.CurrentProfile()]
    if e then e.code = ns.EncodeLook("x") end
end
local function WearWinter(name)
    local i = WinterPreset(name)
    if not i then return end
    local saved = Seasonal().saved
    if ns.WinterVeilYear() and not saved[ns.CurrentProfile()] then saved[ns.CurrentProfile()] = OwnLook() end
    ns.ApplyPreset(i)
    if ns.RefreshOptions then ns.RefreshOptions() end
    if ns.SnowBurst then ns.SnowBurst() end
    Print("Happy Winter Veil! Your own look comes back by itself when the event's over.")
end
ns.WearWinter = WearWinter
function ns.ShowWinterVeil()
    local year = ns.WinterVeilYear()
    ns.ShowNotice("Happy Winter Veil!",
        "Lumen has two festive looks for the season: a striped |cffffffffCandy Cane|r with a snowflake trail, "
        .. "and |cffffffffFairy Lights|r that twinkle as you move. Pick one to wear until Winter Veil ends.",
        "Candy Cane", function() WearWinter("Candy Cane") end,
        function() if year then Seasonal().offered = year end end,
        "Fairy Lights", function() WearWinter("Fairy Lights") end, "No thanks")
end
-- After the event: your own look back. If you've adjusted the festive look,
-- ask rather than throw either one away; if you've moved on to another look
-- altogether, leave it be.
function ns.EndWinterVeil()
    local saved = Seasonal().saved
    local name = ns.CurrentProfile()
    local e = saved[name]
    if not e then return end                              -- other profiles wait until they're in use
    local function PutBack()
        ns.ApplyLook(e.look)
        if e.sword then ns.SetSword(true) end
        if ns.RefreshOptions then ns.RefreshOptions() end
        Print("Winter Veil's over, so your own look is back.")
    end
    if e.code and ns.EncodeLook("x") == e.code then
        saved[name] = nil
        PutBack()
    elseif ns.WearingFestive() then
        ns.QueueNotice(function()
            ns.ShowNotice("Winter Veil's over",
                "You've adjusted your festive look, so Lumen left it on. Do you want your own look back, or to keep this one?",
                "Put mine back", function() if ns.CurrentProfile() == name then PutBack() end end,
                function() saved[name] = nil end, nil, nil, "Keep this one")
        end)
    else
        saved[name] = nil
    end
end

-- 1.21 added the Reactions page, all switched off, so tell people who already
-- had Lumen: once per account, and never to someone who's found it already.
-- /lumen news shows it again.
function ns.ShowReactionsNews()
    ns.ShowNotice("Your ring can react now",
        "It can grow and change colour over enemies and friends, and show you where your cursor is while you hold "
        .. "Shift, Ctrl or Alt. It's all off until you switch it on.",
        "Show me", function() ns.OpenTab("Reactions") end,
        function() LumenDB.notices.reactions = true end, nil, nil, "Close")
end
local function UsesReactions()
    for _, p in pairs(LumenDB.profiles) do
        local h, k = p.hover, p.keys
        if h and (h.grow or h.colour) or k and k.enabled then return true end
    end
    return false
end

local noticeQueued                                       -- only one message per login: they share a box
function ns.QueueNotice(fn)
    noticeQueued = true
    C_Timer.After(2, function()
        if InCombatLockdown() then
            pendingNotice = fn
            noticeWaiter:RegisterEvent("PLAYER_REGEN_ENABLED")
        else
            fn()
        end
    end)
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self, event, name)
    if event == "PLAYER_LOGIN" then
        -- a character's own look from 1.2 to 1.5 becomes a profile named after
        -- it; done here because the character's name is reliable by now
        local old = ns.pendingOldProfile
        if old then
            local name = UniqueName(ns.CharacterName())
            LumenDB.profiles[name] = old.tbl
            if old.active then LumenCharDB.profileName = name end
            ns.pendingOldProfile = nil
        end
        local cur = ns.CurrentProfile()
        Print(("v%s ready. |cffffffff/lumen|r for options."):format(ns.VERSION)
            .. (cur ~= DEFAULT_PROFILE and ("  (profile: |cffffffff" .. cur .. "|r)") or ""))
        -- one-time notes for players updating from an older version
        if type(LumenDB.notices) ~= "table" then LumenDB.notices = {} end
        LumenDB.xpbar = nil
        LumenDB.swingtest = nil                         -- results from the old swing timer test
        LumenDB.notices.gcdTabMoved = nil               -- from 1.7; that page is part of the editor now
        if ns.freshInstall then LumenDB.notices.editor = true end      -- the "new look" message is for people who knew the old one
        -- the beta is wrapping up: a one-time thank-you
        if not LumenDB.notices.founders and ns.FoundersWindowOpen() then
            ns.QueueNotice(ns.ShowFounders)
        end
        if ns.MatchClass then ns.MatchClass() end        -- before Winter Veil, which looks at what you're wearing
        local wv = ns.WinterVeilYear()
        local s = type(LumenDB.seasonal) == "table" and LumenDB.seasonal or nil
        if wv and not (s and s.offered == wv) then
            ns.QueueNotice(ns.ShowWinterVeil)
        elseif not wv then
            ns.EndWinterVeil()
        end
        if ns.freshInstall or UsesReactions() then
            LumenDB.notices.reactions = true
        elseif not LumenDB.notices.reactions and not noticeQueued and ns.BuildPings then
            ns.QueueNotice(ns.ShowReactionsNews)
        end
        self:UnregisterEvent("PLAYER_LOGIN")
        return
    end
    if name ~= ADDON then return end
    ns.freshInstall = type(LumenDB) ~= "table" or next(LumenDB) == nil
    if type(LumenDB) ~= "table" then LumenDB = {} end
    if ns.SetLanguage then ns.SetLanguage(LumenDB.language or "auto") end
    -- Before 1.6 LumenDB held the account look directly: it becomes "Default".
    if type(LumenDB.profiles) ~= "table" then
        local default = {}
        for k, v in pairs(LumenDB) do default[k] = v end
        wipe(LumenDB)
        LumenDB.profiles = { [DEFAULT_PROFILE] = default }
    end
    local profiles = LumenDB.profiles
    if type(profiles[DEFAULT_PROFILE]) ~= "table" then profiles[DEFAULT_PROFILE] = {} end
    -- Default: saved settings > Settings.lua (a backup) > built-in defaults
    if type(LumenSettings) == "table" then CopyDefaults(LumenSettings, profiles[DEFAULT_PROFILE]) end
    for _, p in pairs(profiles) do
        if type(p) == "table" then Migrate(p); CopyDefaults(ns.defaults, p) end
    end

    if type(LumenCharDB) ~= "table" then LumenCharDB = {} end
    local oldTbl, oldActive = LumenCharDB.profile, LumenCharDB.useCharacter == true
    LumenCharDB.profile, LumenCharDB.useCharacter = nil, nil
    if type(oldTbl) == "table" then
        Migrate(oldTbl); CopyDefaults(ns.defaults, oldTbl)
        ns.pendingOldProfile = { tbl = oldTbl, active = oldActive }   -- named at PLAYER_LOGIN
    end

    local name = LumenCharDB.profileName
    if type(name) ~= "string" or type(profiles[name]) ~= "table" then name = DEFAULT_PROFILE end
    LumenCharDB.profileName = name
    if type(oldTbl) == "table" and oldActive then
        SetActive(oldTbl)
    else
        SetActive(profiles[name])
    end
    self:UnregisterEvent("ADDON_LOADED")
end)

-- Serialise the current settings as a Settings.lua file.
local ORDER = { "enabled", "ring", "trail", "general", "hover", "keys", "sonar", "fireworks", "gcd", "cast", "swing", "power", "sword" }
local function Num(v)
    if v == floor(v) then return tostring(v) end
    return (string.format("%.3f", v):gsub("0+$", ""):gsub("%.$", ""))
end
local function Val(v)
    if type(v) == "number" then return Num(v) end
    if type(v) == "string" then return string.format("%q", v) end
    return tostring(v)
end
function ns.ExportSettings()
    local out = {
        "-- Lumen settings, saved from the game with /lumen > Behaviour > Save to file.",
        "-- Paste over everything in Lumen\\Settings.lua, then fully restart the game.",
        "LumenSettings = {",
    }
    for _, key in ipairs(ORDER) do
        local v = db[key]
        if type(v) == "table" then
            local keys = {}
            for k in pairs(ns.defaults[key]) do keys[#keys + 1] = k end
            table.sort(keys)
            local parts = {}
            for _, k in ipairs(keys) do
                if v[k] ~= nil then parts[#parts + 1] = k .. " = " .. Val(v[k]) end
            end
            out[#out + 1] = "    " .. key .. " = { " .. table.concat(parts, ", ") .. " },"
        elseif v ~= nil then
            out[#out + 1] = "    " .. key .. " = " .. Val(v) .. ","
        end
    end
    out[#out + 1] = "}"
    return table.concat(out, "\n")
end

SLASH_LUMEN1 = "/lumen"
SLASH_LUMEN2 = "/cursorfx"
SlashCmdList.LUMEN = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "toggle" or msg == "on" or msg == "off" then
        if msg == "toggle" then db.enabled = not db.enabled else db.enabled = (msg == "on") end
        ns.ApplySettings()
        if ns.RefreshOptions then ns.RefreshOptions() end
        Print(db.enabled and "enabled" or "disabled")
    elseif msg == "reset" then
        ns.ResetAll()
        if ns.RefreshOptions then ns.RefreshOptions() end
        Print("profile |cffffffff" .. ns.CurrentProfile() .. "|r reset to defaults")
    elseif msg == "tour" then
        ns.StartTour()
    elseif msg == "looks" then
        ns.OpenTab("Looks")
    elseif msg == "undo" then
        ns.UndoLast()
    elseif msg == "cursortest" then
        ns.ToggleCursorTest()
    elseif msg == "gcdtest" then
        ns.ToggleGCDTest()
    elseif msg == "gcd" or msg == "cast" or msg == "casts" then
        ns.OpenTab("GCD")
    elseif msg == "powertest" then
        ns.TogglePowerTest()
    elseif msg == "swinglog" then
        ns.ToggleSwingLog()
    elseif msg == "swing" then
        ns.OpenTab("Swing")
    elseif msg == "power" then
        ns.OpenTab("Power")
    elseif msg == "reactions" or msg == "hover" or msg == "keys" then
        ns.OpenTab("Reactions")
    elseif msg == "winter" or msg == "winterveil" then
        ns.ShowWinterVeil()
    elseif msg == "surprise" then
        ns.Surprise()
    elseif msg == "share" then
        ns.ShowShare()
    elseif msg == "import" or msg == "paste" then
        ns.ShowImport()
    elseif msg == "report" then
        ns.ShowReport()
    elseif msg == "window" then
        ns.ToggleWindow()
    elseif msg == "news" then
        ns.ShowReactionsNews()
    elseif msg == "thanks" then
        ns.ShowFounders()
    elseif msg == "help" then
        Print("/lumen – open settings   /lumen window – standalone window   /lumen tour – show me around   /lumen report – copy a bug report   /lumen share, /lumen import – look codes   /lumen toggle – on/off   /lumen reset – defaults   /lumen undo – undo   /lumen gcd – GCD ring and casts   /lumen swing – swing timer   /lumen power – power and combo points   /lumen reactions – hovering and key pings   /lumen cursortest – sword cursor test")
    else
        ns.ToggleOptions()
    end
end
