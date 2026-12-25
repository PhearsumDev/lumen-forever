-- Lumen - Fireworks.lua
-- Bursts of sparks from your ring: on a shake, every few seconds if you like,
-- and a little show when you level up. Part of the Founder's Laurel set,
-- made to celebrate the end of the Forever beta.
local ADDON, ns = ...
local MEDIA = ns.MEDIA
local host = ns.host
local GetTime, random, cos, sin, pi, min, max = GetTime, math.random, math.cos, math.sin, math.pi, math.min, math.max

local MAX_SPARKS = 96
local SPARKS_PER_BURST = 24
local GRAVITY = 150
local MIX = {                                        -- "mixed colours"
    { 1.00, 0.90, 0.55 }, { 1.00, 0.97, 0.90 }, { 1.00, 0.78, 0.35 },
    { 0.60, 0.86, 1.00 }, { 1.00, 0.60, 0.62 }, { 0.75, 1.00, 0.70 },
}

local sparks, nextSpark = {}, 1
local function Spark(i)
    local s = sparks[i]
    if not s then
        local head = host:CreateTexture(nil, "OVERLAY", nil, 2)
        head:SetTexture(MEDIA .. "p_glow"); head:SetBlendMode("ADD"); head:Hide()
        local tail = host:CreateTexture(nil, "OVERLAY", nil, 1)
        tail:SetTexture(MEDIA .. "p_glow"); tail:SetBlendMode("ADD"); tail:Hide()
        s = { head = head, tail = tail, active = false }
        sparks[i] = s
    end
    return s
end

-- Snow burst: with a festive ring (Candy Cane, Fairy Lights), a shake sends a
-- flurry of snowflakes puffing out from the ring. They slow, then drift down
-- swaying and turning, like the snow in a shaken snow globe.
local MAX_FLAKES, FLAKES_PER_BURST = 48, 16
local flakes, nextFlake, lastSnow, snowWanted = {}, 1, 0, false
local function Flake(i)
    local f = flakes[i]
    if not f then
        local t = host:CreateTexture(nil, "OVERLAY", nil, 3)
        -- clamped, so turning it never pulls in the image's edges
        if not pcall(t.SetTexture, t, MEDIA .. "p_snowflake", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") then
            t:SetTexture(MEDIA .. "p_snowflake")
        end
        t:SetBlendMode("ADD"); t:Hide()
        f = { tex = t, active = false }
        flakes[i] = f
    end
    return f
end
local function SnowBurst(x, y, radius)
    lastSnow = GetTime()
    local twist = random() * pi * 2
    for k = 1, FLAKES_PER_BURST do
        local f = Flake(nextFlake)
        nextFlake = nextFlake % MAX_FLAKES + 1
        local a = twist + k / FLAKES_PER_BURST * pi * 2 + (random() - 0.5) * 0.35
        local v = 70 + random() * 70
        f.x, f.y = x + cos(a) * radius, y + sin(a) * radius
        f.vx, f.vy = cos(a) * v, sin(a) * v + 20
        f.age, f.life, f.active = 0, 1.3 + random() * 0.8, true
        f.size = 7 + random() * 6
        f.rot, f.turn, f.sway = random() * pi, (random() - 0.5) * 3, random() * pi * 2
    end
end
-- one burst at the ring, for the Winter Veil greeting
function ns.SnowBurst() snowWanted = true end

local function UpdateSnow(self, x, y, elapsed, live, visAlpha)
    local db = ns.db
    local r = db.ring
    local style = ns.RING_STYLES[r.style]
    if live and (snowWanted or (self.shaking and r.enabled and style and style.snowy and GetTime() - lastSnow > 0.7)) then
        SnowBurst(x, y, r.size * 0.55)
    end
    snowWanted = false
    local drag = max(0, 1 - 3 * elapsed)
    for k = 1, MAX_FLAKES do
        local f = flakes[k]
        if f and f.active then
            f.age = f.age + elapsed
            local t = f.age / f.life
            if t >= 1 or not live then
                f.active = false; f.tex:Hide()
            else
                f.vx, f.vy = f.vx * drag, f.vy * drag - 26 * elapsed           -- puff out, then settle and fall
                f.x = f.x + f.vx * elapsed + cos(f.age * 2.6 + f.sway) * 12 * elapsed
                f.y = f.y + f.vy * elapsed
                f.rot = f.rot + f.turn * elapsed
                local tex = f.tex
                tex:ClearAllPoints(); tex:SetPoint("CENTER", self, "BOTTOMLEFT", f.x, f.y)
                tex:SetSize(f.size, f.size)
                if ns.Rotate then ns.Rotate(tex, f.rot) end
                tex:SetVertexColor(1, 1, 1, (1 - t) ^ 1.2 * visAlpha)
                tex:Show()
            end
        end
    end
end

local queue = {}                 -- bursts waiting to go off (times)
local timer, lastBurst = 0, 0

local function Burst(x, y, e)
    local now = GetTime()
    lastBurst = now
    local scale = e.size
    local cr, cg, cb
    if not e.colourful then
        if e.matchRing then cr, cg, cb = ns.RingColor() else cr, cg, cb = e.r, e.g, e.b end
    end
    local twist = random() * pi * 2
    for k = 1, SPARKS_PER_BURST do
        local s = Spark(nextSpark)
        nextSpark = nextSpark % MAX_SPARKS + 1
        local a = twist + k / SPARKS_PER_BURST * pi * 2 + (random() - 0.5) * 0.18
        local v = (95 + random() * 70) * scale
        s.x, s.y = x + cos(a) * 26 * scale, y + sin(a) * 26 * scale
        s.vx, s.vy = cos(a) * v, sin(a) * v + 25 * scale
        s.tx, s.ty = s.x, s.y
        s.age, s.life, s.active = 0, 0.9 + random() * 0.5, true
        s.size = (5 + random() * 3) * scale
        if cr then
            local w = random() * 0.5                  -- a touch of white in a single colour
            s.r, s.g, s.b = cr + (1 - cr) * w, cg + (1 - cg) * w, cb + (1 - cb) * w
        else
            local c = MIX[random(#MIX)]
            s.r, s.g, s.b = c[1], c[2], c[3]
        end
    end
end

-- Fire off a burst (or a few) at the ring: the notice and preview use this.
function ns.Firework(count)
    local now = GetTime()
    for i = 0, (count or 1) - 1 do queue[#queue + 1] = now + i * 0.35 end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LEVEL_UP")
events:SetScript("OnEvent", function()
    local db = ns.db
    if db and db.fireworks.enabled and db.fireworks.levelUp then ns.Firework(3) end
end)

local function HideAll()
    for i = 1, MAX_SPARKS do
        local s = sparks[i]
        if s and s.active then s.active = false; s.head:Hide(); s.tail:Hide() end
    end
    for i = 1, MAX_FLAKES do
        local f = flakes[i]
        if f and f.active then f.active = false; f.tex:Hide() end
    end
end
ns.HideFireworks = HideAll

function ns.UpdateFireworks(self, x, y, elapsed, show, shaking, visAlpha)
    local db = ns.db
    local e = db.fireworks
    local now = GetTime()
    local live = show and visAlpha > 0.05
    self.shaking = shaking
    UpdateSnow(self, x, y, elapsed, live, visAlpha)
    if e.enabled and live then
        if e.interval > 0 then
            timer = timer + elapsed
            if timer >= e.interval then timer = 0; queue[#queue + 1] = now end
        end
        if shaking and now - lastBurst > 0.6 then queue[#queue + 1] = now end
    end
    -- queued bursts (shake, timer, level up, preview); previews run even when switched off
    local i = 1
    while queue[i] do
        if now >= queue[i] then
            if live then Burst(x, y, e) end
            table.remove(queue, i)
        else
            i = i + 1
        end
    end

    local drag = max(0, 1 - 1.6 * elapsed)
    for k = 1, MAX_SPARKS do
        local s = sparks[k]
        if s and s.active then
            s.age = s.age + elapsed
            local t = s.age / s.life
            if t >= 1 or not live then
                s.active = false; s.head:Hide(); s.tail:Hide()
            else
                s.tx, s.ty = s.tx + (s.x - s.tx) * min(1, elapsed * 14), s.ty + (s.y - s.ty) * min(1, elapsed * 14)
                s.vx, s.vy = s.vx * drag, s.vy * drag - GRAVITY * elapsed
                s.x, s.y = s.x + s.vx * elapsed, s.y + s.vy * elapsed
                local fade = (1 - t) ^ 1.4
                local twinkle = t > 0.6 and (0.6 + 0.4 * sin(s.age * 40 + k)) or 1   -- crackle as it dies
                local a = fade * twinkle * visAlpha
                local h = s.head
                h:ClearAllPoints(); h:SetPoint("CENTER", self, "BOTTOMLEFT", s.x, s.y)
                h:SetSize(s.size, s.size); h:SetVertexColor(s.r, s.g, s.b, a); h:Show()
                local tl = s.tail
                tl:ClearAllPoints(); tl:SetPoint("CENTER", self, "BOTTOMLEFT", s.tx, s.ty)
                tl:SetSize(s.size * 0.7, s.size * 0.7); tl:SetVertexColor(s.r, s.g, s.b, a * 0.45); tl:Show()
            end
        end
    end
end
