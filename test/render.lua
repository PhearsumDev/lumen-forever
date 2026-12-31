-- lays out Lumen's real frames from their anchors, for render.py to draw
dofile("test/mock.lua")
GAME_LOCALE = LANG
local M = MockMethods
M.SetFont = function(s, f, z) assert(type(z) == "number"); s._fs = z end
M.SetPoint = function(s, p, a, b, c, d)
    local rel, rp, x, y
    if type(a) == "number" then rel, rp, x, y = nil, p, a, b
    elseif type(b) == "number" then rel, rp, x, y = a, p, b, c
    else rel, rp, x, y = a, b or p, c or 0, d or 0 end
    s._pts = s._pts or {}; s._pts[p] = { p, rel or rawget(s, "_parent"), rp, x or 0, y or 0 }
end
M.ClearAllPoints = function(s) s._pts = {} end
M.SetAllPoints = function(s, r) s._pts = {}; s:SetPoint("TOPLEFT", r or rawget(s, "_parent"), "TOPLEFT"); s:SetPoint("BOTTOMRIGHT", r or rawget(s, "_parent"), "BOTTOMRIGHT") end
M.CreateTexture = function(s, n, layer, _, sub) local t = CreateFrame("Texture", n, s); t._layer, t._sub = layer or "ARTWORK", sub or 0; return t end
M.SetColorTexture = function(s, r, g, b, a) s._tex, s._ct = nil, { r, g, b, a or 1 } end
M.SetTexture = function(s, p) assert(type(p) == "string"); s._tex, s._ct = p, nil end
M.SetTexCoord = function(s, a, b, c, d, ...) if ... then s._tc = nil; s._turn = { a, b, c, d, ... } else s._tc = { a, b, c, d }; s._turn = nil end end
M.SetRotation = function(s, a) s._rot = a end
M.SetTextColor = function(s, r, g, b, a) s._col = { r, g, b, a or 1 } end
M.SetJustifyH = function(s, j) s._just = j end
M.SetThumbTexture = function(s, t) s._thumb = t end
M.SetCooldown = function(s, a, b) s._cs, s._cl = a, b end
M.SetSwipeTexture = function(s, t) s._swt = t end
M.SetSwipeColor = function(s, r, g, b, a) s._swc = { r, g, b, a or 1 } end
M.SetClipsChildren = function(s, v) s._clip = v end
M.GetStringWidth = function(s) return PYW(s._text or "", s._fs or 12) end
local function lines(s) return rawget(s, "_w") > 0 and PYL(s._text or "", s._fs or 12, s._w) or select(2, (s._text or ""):gsub("\n", "")) + 1 end
M.GetStringHeight = function(s) return lines(s) * (s._fs or 12) * 1.2 end
C_Spell.GetSpellName = function() return "Frostbolt" end
-- as in the game: hiding or showing a frame also tells the visible frames inside it
local function Tell(o, ev)
    for _, c in ipairs({ unpack(ALL) }) do if rawget(c, "_parent") == o and c._shown then Tell(c, ev); if c._scripts[ev] then c._scripts[ev](c) end end end
end
M.Hide = function(s) local was = s:IsVisible(); s._shown = false; if was then if s._scripts.OnHide then s._scripts.OnHide(s) end Tell(s, "OnHide") end end
M.Show = function(s) local was = s:IsVisible(); s._shown = true; if not was and s:IsVisible() then if s._scripts.OnShow then s._scripts.OnShow(s) end Tell(s, "OnShow") end end
M.SetStartPoint = function(s, p, rel, x, y) s._a = { rel, x, y } end
M.SetEndPoint = function(s, p, rel, x, y) s._b = { rel, x, y } end
M.SetThickness = function(s, t) s._th = t end
M.CreateLine = function(s, n, layer, _, sub) local t = CreateFrame("Line", n, s); t._layer, t._sub = layer or "ARTWORK", sub or 0; return t end
local XF = { LEFT = 0, RIGHT = 1 }
local function fx(p) return p:find("LEFT") and 0 or p:find("RIGHT") and 1 or .5 end
local function fy(p) return p:find("TOP") and 1 or p:find("BOTTOM") and 0 or .5 end
local memo
local function Rect(o)
    if memo[o] then return unpack(memo[o]) end
    if o == UIParent then return 0, 0, 1920, 1080 end
    memo[o] = { 0, 0, 0, 0 }
    local w, h = rawget(o, "_w") or 0, rawget(o, "_h") or 0
    if o._kind == "FontString" then
        if w == 0 then w = o:GetStringWidth() end
        h = o:GetStringHeight()
    end
    local X, Y = {}, {}
    for _, p in pairs(rawget(o, "_pts") or {}) do
        local l, b, r, t = Rect(p[2] or UIParent)
        local rx, ry = l + (r - l) * fx(p[3]) + p[4], b + (t - b) * fy(p[3]) + p[5]
        X[fx(p[1])] = rx; Y[fy(p[1])] = ry
    end
    local function solve(T, s)
        if T[0] and T[1] then return T[0], T[1] elseif T[0] then return T[0], T[0] + s elseif T[1] then return T[1] - s, T[1]
        elseif T[.5] then return T[.5] - s / 2, T[.5] + s / 2 end return 0, s end
    -- a point like LEFT also pins the middle of the other axis: only used if nothing better
    if X[0] or X[1] then X[.5] = nil end
    if Y[0] or Y[1] then Y[.5] = nil end
    local l, r = solve(X, w); local b, t = solve(Y, h)
    memo[o] = { l, b, r, t }
    return l, b, r, t
end
M.GetCenter = function(s) memo = {}; local l, b, r, t = Rect(s); return (l + r) / 2, (b + t) / 2 end
M.GetEffectiveScale = function() return 1 end
M.IsMouseOver = function(s) memo = {}; local l, b, r, t = Rect(s); return CURSOR_X >= l and CURSOR_X <= r and CURSOR_Y >= b and CURSOR_Y <= t end
local oldVal = M.SetValue
LAYERS = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4 }
function Dump(root)
    memo = {}
    local function Under(o) while o do if o == root then return true end o = rawget(o, "_parent") end end
    -- slider thumbs sit at their value
    for _, o in ipairs(ALL) do if rawget(o, "_thumb") then local k = (o._val - o._min) / (o._max - o._min); o._thumb._pts = { CENTER = { "CENTER", o, "LEFT", 6 + k * (o._w - 12), 0 } } end end
    local out = {}
    for i, o in ipairs(ALL) do
        if (o._kind == "Texture" or o._kind == "FontString" or o._kind == "Cooldown") and o:IsVisible() and Under(o) then
            local fr = o._kind == "Cooldown" and o or o._parent
            local a, lvl, clip, depth = 1, 0, nil, 0
            local q = fr; while q and q ~= root do a = a * q:GetAlpha(); if rawget(q, "_clip") and not clip then clip = { Rect(q) } end; depth = depth + 1; lvl = lvl + (q._level > 1 and q._level or 1) ; q = rawget(q, "_parent") end
            local l, b, r, t = Rect(o)
            out[#out + 1] = { kind = o._kind, l = l, b = b, r = r, t = t, a = a, lvl = lvl, layer = LAYERS[rawget(o, "_layer") or "OVERLAY"], sub = rawget(o, "_sub") or 0, i = i,
                tex = rawget(o, "_tex"), ct = rawget(o, "_ct"), vc = rawget(o, "_vc"), tc = rawget(o, "_tc"), rot = rawget(o, "_rot"), turn = rawget(o, "_turn"), add = rawget(o, "_blend") == "ADD",
                text = rawget(o, "_text"), col = rawget(o, "_col"), fs = rawget(o, "_fs"), just = rawget(o, "_just"), wrap = rawget(o, "_w") > 0, clip = clip,
                swt = rawget(o, "_swt"), swc = rawget(o, "_swc"), k = rawget(o, "_cs") and (NOW - o._cs) / o._cl }
        end
    end
    for i, o in ipairs(ALL) do
        if o._kind == "Line" and o:IsVisible() and Under(o) and rawget(o, "_a") then
            local l, b = Rect(o._a[1])
            local lvl, q, clip = 0, o._parent, nil
            while q and q ~= root do if rawget(q, "_clip") and not clip then clip = { Rect(q) } end; lvl = lvl + (q._level > 1 and q._level or 1); q = rawget(q, "_parent") end
            out[#out + 1] = { kind = "Line", l = l + o._a[2], b = b + o._a[3], r = l + o._b[2], t = b + o._b[3], th = o._th, a = 1, lvl = lvl, layer = LAYERS[o._layer], sub = o._sub, i = i, vc = o._vc, add = true, clip = clip }
        end
    end
    return out, { Rect(root) }
end
ColorPickerFrame = CreateFrame("Frame"); ColorPickerFrame._shown = false
LoadLumen(); Fire("ADDON_LOADED", "Lumen"); Fire("PLAYER_LOGIN"); RunTimers(); RunTimers()
if LumenNotice then LumenNotice:Hide() end
NS.db.gcd.enabled, NS.db.swing.enabled, NS.db.power.enabled, NS.db.cast.enabled = true, true, true, true
SettingsPanel._pts = { CENTER = { "CENTER", UIParent, "CENTER", 0, 0 } }
CURSOR_X, CURSOR_Y = 5, 5
canvasBox = SETTINGS and (function() for _, o in ipairs(ALL) do if rawget(o, "_parent") == SettingsPanel and o._w == 640 then return o end end end)()
-- anything too big for its space, off the page, or overlapping its neighbour on a row
function Problems(page, where)
    memo = {}
    local out, PL, PB, PR, PT = {}, Rect(page)
    local function Under(o) while o do if o == page then return true end if rawget(o, "_clip") then return false end o = rawget(o, "_parent") end end
    for _, o in ipairs(ALL) do
        if (o._kind == "FontString" and (o._text or "") ~= "" or o._kind == "Button") and o:IsVisible() and Under(o) then
            local l, b, r, t = Rect(o)
            if l < PL - 1 or b < PB - 1 or r > PR + 1 or t > PT + 1 then out[#out + 1] = where .. ": off the page: " .. tostring(o._text) end
            if o._kind == "FontString" then
                local w, h = rawget(o, "lumenFitW"), rawget(o, "lumenFitH")
                if w and o:GetStringWidth() > w + .5 or h and o:GetStringHeight() > h + .5 then out[#out + 1] = where .. ": too big (" .. math.floor(w and o:GetStringWidth() or o:GetStringHeight()) .. "/" .. (w or h) .. "): " .. o._text:sub(1, 60) end
                if rawget(o, "_w") > 0 and not w then for word in o._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gmatch("%S+") do
                    if PYW(word, o._fs or 12) > o._w + 2 then out[#out + 1] = where .. ": word too long for its space: " .. word end end end
                if o._fs and o._fs < 10 and not o._text:find("^v%d") then out[#out + 1] = where .. ": small " .. o._fs .. ": " .. o._text:sub(1, 50) end
            end
        end
    end
    -- text on text, or text under a button beside it
    local T = {}
    for _, o in ipairs(ALL) do if o._kind == "FontString" and (o._text or "") ~= "" and o:IsVisible() and Under(o) then local l, b, r, t = Rect(o)
        if rawget(o,"_w") > 0 then local j = o._just; local w = math.min(r - l, PYMAX(o._text, o._fs or 12, o._w)); if j == "LEFT" then r = l + w elseif j == "RIGHT" then l = r - w else local c=(l+r)/2; l, r = c - w/2, c + w/2 end end
        T[#T + 1] = { l + 1, b + 2, r - 1, t - 2, o } end end
    for i = 1, #T do for j = i + 1, #T do local a, b = T[i], T[j]
        if a[1] < b[3] and b[1] < a[3] and a[2] < b[4] and b[2] < a[4] then out[#out + 1] = where .. ": overlap: " .. a[5]._text:sub(1, 30) .. " / " .. b[5]._text:sub(1, 30) end end end
    return table.concat(out, "\n")
end
