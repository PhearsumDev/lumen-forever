-- Lumen - Editor.lua
-- The settings screen: one page with your cursor always in view (click a part
-- of it, or its name, and that part's settings show beside it), plus Looks and
-- Behaviour. The same pages are used in the game's Options > AddOns list and
-- in Lumen's own window. Also the one-time "new look" message and the tour.
local ADDON, ns = ...
local MEDIA = ns.MEDIA
local UI = ns.UI
local C, FONT, PALETTE, GREY = UI.C, UI.FONT, UI.PALETTE, UI.GREY
local Text, OneLine, Fill, Border = UI.Text, UI.OneLine, UI.Fill, UI.Border
local Tooltip, FlatButton, Sound = UI.Tooltip, UI.FlatButton, UI.Sound
local Changed, Refresh, TexScale = UI.Changed, UI.Refresh, UI.TexScale
local refreshers, tints = UI.refreshers, UI.tints
local floor, max, min, abs, sin, cos, pi = math.floor, math.max, math.min, math.abs, math.sin, math.cos, math.pi

local W, H = 640, 560                    -- a page
local LX, LW = 16, 300                   -- left side: the picture and the parts
local RX, RW = 340, 280                  -- right side: settings
local TOP = 48                           -- below the bar
local ROW = 27

local function db() return ns.db end

------------------------------------------------------------------------
-- The parts of your cursor, in the order they're listed
------------------------------------------------------------------------
local function Own(e) if e.matchRing then return ns.RingColor() end return e.r, e.g, e.b end
local function Simple(key)
    return function() return db()[key].enabled end, function(v) db()[key].enabled = v end
end
local PARTS, PART = {}, {}
local function Part(key, name, get, set, colour)
    local p = { key = key, name = name, get = get, set = set, colour = colour }
    PARTS[#PARTS + 1] = p; PART[key] = p
end
do
    local g, s = Simple("ring"); Part("ring", "Ring", g, s, function() return ns.RingColor() end)
    g, s = Simple("trail"); Part("trail", "Trail", g, s, function()
        local t = db().trail
        if t.rainbow then return ns.HSV(GetTime() * 0.35, 0.6, 1) end
        return Own(t)
    end)
    Part("gcd", "GCD & casts",
        function() return db().gcd.enabled or db().cast.enabled end,
        function(v) db().gcd.enabled = v; db().cast.enabled = v end,
        function()
            if db().gcd.enabled or not db().cast.enabled then return Own(db().gcd) end
            return ns.CastColour(db(), "cast")
        end)
    g, s = Simple("swing"); Part("swing", "Swing timer", g, s, function() return ns.SwingColour(db().swing, "m_") end)
    g, s = Simple("power"); Part("power", "Power", g, s, function() return ns.PowerArcColour(db().power) end)
    g, s = Simple("sonar"); Part("sonar", "Sonar", g, s, function() return Own(db().sonar) end)
    g, s = Simple("fireworks"); Part("fireworks", "Fireworks", g, s, function()
        if db().fireworks.colourful then return 1, 0.86, 0.45 end
        return Own(db().fireworks)
    end)
    Part("sword", "Sword", function() return db().sword.enabled end, function(v) ns.SetSword(v and true or false) end,
        function() return Own(db().sword) end)
end

-- what each part is, on its tooltip
PART.ring.tip = "Draws a ring around your cursor."
PART.trail.tip = "Leaves a fading trail behind the cursor as it moves."
PART.gcd.tip = "A ring that fills as your global cooldown runs, so you can see when you're free to cast again. It sits on your ring and follows it around."
PART.swing.short = "Swing"                -- "Swing timer" is too long for its button in some languages
PART.swing.tip = "A ring around everything else that fills as your next auto-attack comes round."
PART.power.tip = "Your rage, energy or mana as an arc under the cursor, and combo points as pips across the top."
PART.sonar.tip = "Rings ripple outward from your ring every few seconds, and whenever you shake the mouse."
PART.fireworks.tip = "A burst of fireworks from your ring when you shake the mouse."
PART.sword.tip = "Swaps your rings, trails and extras for a sword held in the gauntlet. Switch it off to get them back."

local sel = "ring"                       -- the part being edited, on every copy of the page
local editors = {}                       -- every built copy of the editor page
local selectedAt = 0
local TourDid = function() end           -- set further down

local function SelectPart(key)
    if not PART[key] then return end
    if sel ~= key then selectedAt = GetTime() end
    sel = key
    for _, e in ipairs(editors) do e.ShowPart(key) end
    Refresh()
end
ns.EditingPart = function() return sel end

-- fonts can measure late the first time, and other languages are longer:
-- everything whose width follows its text is laid out again from here
local layouts = {}
function ns.Relayout() for _, fn in ipairs(layouts) do fn() end end

local function AutoWidth(b, least, most)
    b.label.lumenFitW = nil
    b.label:SetFont(FONT, 12, ""); b.label.lumenNow = 12
    local w = (b.label:GetStringWidth() or 40) + 20
    b.label.lumenFitW = most - 12
    b:SetWidth(max(least, min(most, w)))
    if w > most then b.label:SetText(b.label.lumenSrc) end      -- shrink to fit
end

------------------------------------------------------------------------
-- Settings rows: a label on the left, one control on the right
------------------------------------------------------------------------
local function NewPanel(parent, x, y, w)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(w, 10)
    f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    local p = { frame = f, w = w, items = {}, height = 0 }
    function p.Layout()
        local y = 0
        for _, it in ipairs(p.items) do
            local show = not it.showIf or (it.showIf() and true or false)
            if it.f:IsShown() ~= show then it.f:SetShown(show) end
            if show then
                if it.y ~= y then
                    it.y = y
                    it.f:ClearAllPoints()
                    it.f:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -y)
                end
                local h = it.h
                if it.note then                         -- as tall as its text, whatever the language
                    local th = it.note:GetStringHeight() or 0
                    if th > 0 then h = min(h, math.ceil(th) + 9) end
                end
                y = y + h
            else
                it.y = nil
            end
        end
        p.height = y
    end
    table.insert(refreshers, p.Layout)
    layouts[#layouts + 1] = p.Layout
    return p
end

local function Add(p, f, h, showIf) p.items[#p.items + 1] = { f = f, h = h, showIf = showIf } end

local function Heading(p, label, showIf)
    local f = CreateFrame("Frame", nil, p.frame)
    f:SetSize(p.w, 24)
    local fs = Text(f, 12, C.gold, "LEFT")
    fs:SetPoint("BOTTOMLEFT", 0, 4)
    fs:SetText(label)
    Add(p, f, #p.items == 0 and 22 or 25, showIf)
    if #p.items == 1 then f:SetHeight(20) end
    return f, fs
end

local function NoteRow(p, text, h, showIf)
    local f = CreateFrame("Frame", nil, p.frame)
    f:SetSize(p.w, h)
    local fs = Text(f, 11, C.dim, "LEFT")
    fs:SetPoint("TOPLEFT", 0, -3)
    fs:SetWidth(p.w)
    if fs.SetJustifyV then fs:SetJustifyV("TOP") end
    fs.lumenFitH = h - 4
    fs:SetText(text)
    Add(p, f, h, showIf)
    p.items[#p.items].note = fs
    return fs, f
end

-- room: how much of the row the control takes, so long labels can shrink
local function RowBase(p, kind, label, room, tip, enabledFn, showIf)
    local row = CreateFrame(kind, nil, p.frame)
    row:SetSize(p.w, ROW)
    row:EnableMouse(true)
    local hl = Fill(row, { 1, 0.95, 0.85, 0.05 }, "BACKGROUND")
    hl:SetPoint("TOPLEFT", -6, 0); hl:SetPoint("BOTTOMRIGHT", 6, 0); hl:Hide()
    local fs = OneLine(Text(row, 12, C.text, "LEFT"))
    fs:SetPoint("LEFT")
    fs.lumenFitW = p.w - room - 8
    fs:SetText(label)
    row.label = fs
    row:SetScript("OnEnter", function() hl:Show() end)
    row:SetScript("OnLeave", function() hl:Hide() end)
    Tooltip(row, label, tip)
    if enabledFn then
        table.insert(refreshers, function() row:SetAlpha(enabledFn() and 1 or 0.4) end)
    end
    Add(p, row, ROW, showIf)
    return row
end

-- the on/off pill. Returns a function that shows a state, gliding there if it's on screen
local function Pill(parent, anchor)
    local pill = parent:CreateTexture(nil, "ARTWORK")
    pill:SetTexture(MEDIA .. "ui_pill")
    pill:SetSize(30, 15)
    pill:SetPoint("RIGHT", anchor or parent, "RIGHT", anchor and 0 or 0, 0)
    local knob = parent:CreateTexture(nil, "OVERLAY")
    knob:SetTexture(MEDIA .. "ui_knob")
    knob:SetSize(11, 11)
    local pos, target
    local function Draw()
        knob:ClearAllPoints()
        knob:SetPoint("LEFT", pill, "LEFT", 2 + pos * 15, 0)
        local function Mix(a, b, i) return a[i] + (b[i] - a[i]) * pos end
        pill:SetVertexColor(Mix(C.off, C.accent, 1), Mix(C.off, C.accent, 2), Mix(C.off, C.accent, 3), C.off[4] + (1 - C.off[4]) * pos)
        knob:SetVertexColor(Mix(C.dim, C.ink, 1), Mix(C.dim, C.ink, 2), Mix(C.dim, C.ink, 3), 1)
    end
    local ticker = CreateFrame("Frame", nil, parent)
    ticker:Hide()
    ticker:SetScript("OnUpdate", function(self, elapsed)
        pos = pos + (target - pos) * min(1, elapsed * 16)
        if abs(target - pos) < 0.01 then pos = target; self:Hide() end
        Draw()
    end)
    return function(on)
        local want = on and 1 or 0
        if pos == nil or not parent:IsVisible() then pos, target = want, want; ticker:Hide(); Draw()
        elseif want ~= target then target = want; ticker:Show() end
    end, pill
end

local function SwitchRow(p, label, get, set, tip, enabledFn, showIf)
    local row = RowBase(p, "Button", label, 34, tip, enabledFn, showIf)
    local show = Pill(row)
    show(get())
    row:SetScript("OnClick", function()
        local v = not get()
        set(v)
        Sound(v)
        Changed()
    end)
    table.insert(refreshers, function() show(get()) end)
    return row
end

local function SliderRow(p, label, minv, maxv, step, get, set, fmt, tip, enabledFn, showIf)
    local SW, VW = 102, 60
    local row = RowBase(p, "Frame", label, SW + VW, tip, enabledFn, showIf)
    local val = OneLine(Text(row, 12, C.dim, "RIGHT"))
    val:SetPoint("RIGHT")
    val.lumenFitW = VW - 4
    local s = CreateFrame("Slider", nil, row)
    s:SetOrientation("HORIZONTAL")
    s:SetSize(SW, 16)
    s:SetPoint("RIGHT", -VW, 0)
    s:SetMinMaxValues(minv, maxv)
    s:SetValueStep(step)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    s:EnableMouse(true)
    s:SetHitRectInsets(-4, -4, -5, -5)
    s:EnableMouseWheel(true)
    local track = s:CreateTexture(nil, "BACKGROUND")
    track:SetHeight(3); track:SetPoint("LEFT", 6, 0); track:SetPoint("RIGHT", -6, 0)
    track:SetColorTexture(unpack(C.off))
    local thumb = s:CreateTexture(nil, "OVERLAY")
    thumb:SetTexture(MEDIA .. "ui_knob"); thumb:SetSize(12, 12)
    thumb:SetVertexColor(1, 0.97, 0.91, 1)
    s:SetThumbTexture(thumb)
    local fill = s:CreateTexture(nil, "ARTWORK")
    fill:SetHeight(3); fill:SetPoint("LEFT", track, "LEFT"); fill:SetPoint("RIGHT", thumb, "CENTER")
    fill:SetColorTexture(unpack(C.accent))
    local function Round(v) return max(minv, min(maxv, floor(v / step + 0.5) * step)) end
    s:SetScript("OnValueChanged", function(self, v)
        v = Round(v)
        val:SetText(fmt and fmt(v) or tostring(v))
        if UI.Refreshing() then return end
        if abs(v - get()) > step * 0.01 then set(v); Changed() end
    end)
    s:SetScript("OnMouseWheel", function(self, delta) self:SetValue(Round(self:GetValue() + delta * step)) end)
    Tooltip(s, label, tip)
    table.insert(refreshers, function()
        local v = max(minv, min(maxv, get()))
        if not (s.IsDraggingThumb and s:IsDraggingThumb()) then s:SetValue(v) end
        val:SetText(fmt and fmt(Round(v)) or tostring(Round(v)))
    end)
    row.slider = s
    return row
end

-- a box of choices, the chosen one filled in. opts = { { value, text or nil, icon = fn, dot = fn, onClick = fn }, ... }
local function Choices(row, opts, get, set)
    local g = CreateFrame("Frame", nil, row)
    g:SetHeight(21)
    g:SetPoint("RIGHT")
    g:SetFrameLevel(row:GetFrameLevel() + 2)
    local btns = {}
    for i, o in ipairs(opts) do
        local b = CreateFrame("Button", nil, g)
        b:SetHeight(21)
        b.value = o[1]
        b.bg = Fill(b, C.card); b.bg:SetAllPoints()
        if o.dot then
            b.dot = b:CreateTexture(nil, "ARTWORK")
            b.dot:SetTexture(MEDIA .. "ui_knob"); b.dot:SetSize(9, 9); b.dot:SetPoint("LEFT", 7, 0)
        end
        if o[2] then
            b.label = OneLine(Text(b, 11, C.dim))
            b.label:SetPoint("CENTER", o.dot and 7 or 0, 0)
            b.label:SetText(o[2])
        end
        if o.icon then b.pics = o.icon(b) end
        b:SetScript("OnEnter", function() if get() ~= o[1] then b.bg:SetColorTexture(unpack(C.cardHi)) end end)
        b:SetScript("OnLeave", function() if get() ~= o[1] then b.bg:SetColorTexture(unpack(C.card)) end end)
        b:SetScript("OnClick", function()
            Sound(true)
            set(o[1])
            if o.onClick then o.onClick(b) end
            Changed()
        end)
        if o.tip then Tooltip(b, o[2], o.tip) end
        btns[i] = b
    end
    Border(g)
    local function Layout()
        local most = row:GetWidth() - 84               -- always leave the label some room
        local size, total = 12
        repeat
            size, total = size - 1, 0
            for i, b in ipairs(btns) do
                local w = 38
                if b.label then
                    b.label:SetFont(FONT, size, "")
                    w = (b.label:GetStringWidth() or 30) + 14 + (b.dot and 13 or 0)
                end
                b.w = max(32, w)
                total = total + b.w
            end
        until total <= most or size <= 9
        local x = 0
        for _, b in ipairs(btns) do
            b:ClearAllPoints(); b:SetPoint("LEFT", g, "LEFT", x, 0); b:SetWidth(b.w)
            x = x + b.w
        end
        g:SetWidth(total)
        row.label.lumenFitW = row:GetWidth() - total - 8
        row.label:SetText(row.label.lumenSrc)
    end
    layouts[#layouts + 1] = Layout
    Layout()
    table.insert(refreshers, function()
        local cur = get()
        for i, b in ipairs(btns) do
            local on = b.value == cur
            b.bg:SetColorTexture(unpack(on and C.accent or C.card))
            local ink = on and C.ink or C.dim
            if b.label then
                b.label:SetTextColor(unpack(ink))
                b.label:SetShadowColor(0, 0, 0, on and 0 or 0.7)
            end
            for _, t in ipairs(b.pics or {}) do t:SetVertexColor(ink[1], ink[2], ink[3], 1) end
            if b.dot then local r, gg, bb = opts[i].dot(); b.dot:SetVertexColor(r, gg, bb, 1) end
        end
    end)
    g.buttons = btns
    return g
end

local function ChoiceRow(p, label, opts, get, set, tip, enabledFn, showIf)
    local row = RowBase(p, "Frame", label, 150, tip, enabledFn, showIf)
    row.choices = Choices(row, opts, get, set)
    return row
end

-- little pictures for the combo point shapes and line thicknesses
local function Pips(tex)
    return function(b)
        local t = {}
        for i = 1, 3 do
            t[i] = b:CreateTexture(nil, "ARTWORK")
            t[i]:SetTexture(MEDIA .. tex); t[i]:SetSize(9, 9); t[i]:SetPoint("CENTER", (i - 2) * 8, 0)
        end
        return t
    end
end
local function Line(h)
    return function(b)
        local t = b:CreateTexture(nil, "ARTWORK")
        t:SetTexture("Interface\\Buttons\\WHITE8X8"); t:SetSize(20, h); t:SetPoint("CENTER")
        return { t }
    end
end
local THICKNESS = { { 1, icon = Line(1) }, { 2, icon = Line(3) }, { 3, icon = Line(6) } }

------------------------------------------------------------------------
-- Colours: twelve swatches, and the game's own picker for anything else
------------------------------------------------------------------------
local function OpenPicker(r, g, b, onPick)
    local f = ColorPickerFrame
    if not f then return end
    local function Read()
        if f.GetColorRGB then onPick(f:GetColorRGB()) end
    end
    local function Cancel() onPick(r, g, b) end
    if f.SetupColorPickerAndShow then
        f:SetupColorPickerAndShow({ r = r, g = g, b = b, hasOpacity = false, swatchFunc = Read, cancelFunc = Cancel })
    else
        f:Hide()
        f.hasOpacity, f.previousValues = false, { r, g, b }
        f.func, f.opacityFunc, f.cancelFunc = nil, nil, nil
        f:SetColorRGB(r, g, b)
        f.func, f.cancelFunc = Read, Cancel
        f:Show()
    end
    pcall(f.SetFrameStrata, f, "FULLSCREEN_DIALOG")
end

local function Swatches(parent, w, get, set, after)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(w, 22)
    local n = #PALETTE + 1
    local gap = (w - n * 20) / (n - 1)
    local marks = {}
    for i = 1, n do
        local c = PALETTE[i]
        local b = CreateFrame("Button", nil, holder)
        b:SetSize(20, 20)
        b:SetPoint("LEFT", (i - 1) * (20 + gap), 0)
        local ring = b:CreateTexture(nil, "BACKGROUND")
        ring:SetTexture(MEDIA .. "ui_knob"); ring:SetAllPoints(); ring:SetVertexColor(1, 1, 1, 0)
        local well = b:CreateTexture(nil, "BORDER")
        well:SetTexture(MEDIA .. "ui_knob"); well:SetPoint("CENTER"); well:SetSize(17, 17)
        well:SetVertexColor(C.bg[1], C.bg[2], C.bg[3], 1)
        local dot = b:CreateTexture(nil, "ARTWORK")
        dot:SetTexture(MEDIA .. "ui_knob"); dot:SetPoint("CENTER"); dot:SetSize(14, 14)
        if c then dot:SetVertexColor(c[1], c[2], c[3], 1)
        else
            dot:SetVertexColor(C.cardHi[1], C.cardHi[2], C.cardHi[3], 1)
            local plus = Text(b, 13, C.text); plus:SetPoint("CENTER", 0, 0); plus:SetText("+")
            Tooltip(b, "Any colour", "Opens the game's colour picker.")
        end
        b:HookScript("OnEnter", function() if not b.on then ring:SetVertexColor(1, 1, 1, 0.4) end end)
        b:HookScript("OnLeave", function() if not b.on then ring:SetVertexColor(1, 1, 1, 0) end end)
        b:SetScript("OnClick", function()
            Sound(true)
            if c then
                set(c[1], c[2], c[3])
                Changed()
            else
                local r, g, bb = get()
                OpenPicker(r, g, bb, function(nr, ng, nb)
                    if nr then set(nr, ng, nb); Changed() end
                end)
            end
            if after then after() end
        end)
        marks[i] = { b = b, ring = ring, c = c, dot = dot }
    end
    if not ColorPickerFrame then marks[n].b:Hide() end
    table.insert(refreshers, function()
        local r, g, b = get()
        local found
        for _, m in ipairs(marks) do
            local on
            if m.c then
                on = r and abs(r - m.c[1]) < 0.01 and abs(g - m.c[2]) < 0.01 and abs(b - m.c[3]) < 0.01
                found = found or on
            else                                       -- a colour of your own shows on the last one
                on = r and not found
                if on then m.dot:SetVertexColor(r, g, b, 1) else m.dot:SetVertexColor(C.cardHi[1], C.cardHi[2], C.cardHi[3], 1) end
            end
            m.b.on = on
            m.ring:SetVertexColor(1, 1, 1, on and 1 or 0)
        end
    end)
    return holder
end

-- A colour that follows something ("By type", "Ring"), or is your own. Picking
-- your own opens the swatches underneath.
-- def: get = the settings table, prefix = "m_" etc, auto / rainbow = has those choices too
local openPop
local function ClosePop() if openPop then openPop:Hide(); openPop = nil end end
local function ColourRow(p, label, def, tip, enabledFn, showIf)
    local x = def.prefix or ""
    local function T() return def.get() end
    local function Mode()
        local t = T()
        if def.auto and t[x .. "auto"] then return "auto" end
        if def.rainbow and t.rainbow then return "rainbow" end
        return t[x .. "matchRing"] and "ring" or "pick"
    end
    local function SetMode(m)
        local t = T()
        if def.auto then t[x .. "auto"] = (m == "auto") end
        if def.rainbow then t.rainbow = (m == "rainbow") end
        if m == "ring" then t[x .. "matchRing"] = true elseif m == "pick" then t[x .. "matchRing"] = false end
    end
    local pop
    local opts = {}
    if def.auto then opts[#opts + 1] = { "auto", "By type", tip = def.autoTip } end
    opts[#opts + 1] = { "ring", "Ring", tip = "Use the ring's colour, including rainbow." }
    if def.rainbow then opts[#opts + 1] = { "rainbow", "Rainbow", tip = "Each particle takes the next hue, making a prism ribbon." } end
    opts[#opts + 1] = { "pick", "Pick", dot = function() local t = T(); return t[x .. "r"], t[x .. "g"], t[x .. "b"] end,
        onClick = function()
            local was = pop:IsShown()
            ClosePop()
            if not was then pop:Show(); openPop = pop end
        end }
    local row = ChoiceRow(p, label, opts, Mode, function(m) if m ~= "pick" then ClosePop() end SetMode(m) end, tip, enabledFn, showIf)
    pop = CreateFrame("Frame", nil, row)
    pop:SetSize(274, 34)
    pop:SetPoint("TOPRIGHT", row, "BOTTOMRIGHT", 4, 1)
    pop:SetFrameLevel(p.frame:GetFrameLevel() + 40)
    pop:EnableMouse(true)
    Fill(pop, C.card):SetAllPoints()
    Border(pop, { C.accent[1], C.accent[2], C.accent[3], 0.7 })
    local sw = Swatches(pop, 258, function()
        local t = T()
        if Mode() ~= "pick" then return nil end
        return t[x .. "r"], t[x .. "g"], t[x .. "b"]
    end, function(r, g, b)
        local t = T()
        t[x .. "r"], t[x .. "g"], t[x .. "b"] = r, g, b
        SetMode("pick")
    end, ClosePop)
    sw:SetPoint("CENTER")
    pop:Hide()
    pop:SetScript("OnHide", function(self) self:Hide(); if openPop == self then openPop = nil end end)
    row.pop = pop
    return row
end

-- a few colours on one row, each a dot and a name; clicking one opens the
-- swatches underneath. items = { { prefix, label, key }, ... }; pick(key) is told which
local function ColourDots(p, get, items, pick, enabledFn, showIf)
    local row = CreateFrame("Frame", nil, p.frame)
    row:SetSize(p.w, ROW)
    local w = (p.w - 6 * (#items - 1)) / #items
    row.buttons = {}
    for i, it in ipairs(items) do
        local x = it[1]
        local b = CreateFrame("Button", nil, row)
        b:SetSize(w, 21)
        b:SetPoint("LEFT", (i - 1) * (w + 6), 0)
        local bg = Fill(b, C.card); bg:SetAllPoints()
        local dot = b:CreateTexture(nil, "ARTWORK")
        dot:SetTexture(MEDIA .. "ui_knob"); dot:SetSize(9, 9); dot:SetPoint("LEFT", 8, 0)
        local fs = OneLine(Text(b, 11, C.dim, "LEFT")); fs:SetPoint("LEFT", 22, 0)
        fs.lumenFitW = w - 26
        fs:SetText(it[2])
        local pop = CreateFrame("Frame", nil, row)
        pop:SetSize(274, 34)
        pop:SetPoint("TOPRIGHT", row, "BOTTOMRIGHT", 4, 1)
        pop:SetFrameLevel(p.frame:GetFrameLevel() + 40)
        pop:EnableMouse(true)
        Fill(pop, C.card):SetAllPoints()
        Border(pop, { C.accent[1], C.accent[2], C.accent[3], 0.7 })
        Swatches(pop, 258, function() local t = get(); return t[x .. "r"], t[x .. "g"], t[x .. "b"] end,
            function(r, g, bl) local t = get(); t[x .. "r"], t[x .. "g"], t[x .. "b"] = r, g, bl; pick(it[3]) end, ClosePop):SetPoint("CENTER")
        pop:Hide()
        pop:SetScript("OnHide", function(self) self:Hide(); if openPop == self then openPop = nil end end)
        b:SetScript("OnEnter", function() bg:SetColorTexture(unpack(C.cardHi)) end)
        b:SetScript("OnLeave", function() bg:SetColorTexture(unpack(C.card)) end)
        b:SetScript("OnClick", function()
            Sound(true)
            local was = pop:IsShown()
            ClosePop()
            if not was then pop:Show(); openPop = pop end
            pick(it[3])
        end)
        Tooltip(b, it[2], "Click to change the colour.")
        table.insert(refreshers, function() local t = get(); dot:SetVertexColor(t[x .. "r"], t[x .. "g"], t[x .. "b"], 1) end)
        b.pop = pop
        row.buttons[i] = b
    end
    if enabledFn then table.insert(refreshers, function() row:SetAlpha(enabledFn() and 1 or 0.4) end) end
    Add(p, row, ROW, showIf)
    return row
end

-- X and Y: exact steps to go with dragging
local function StepRow(p, label, get, set, tip, showIf)
    local row = RowBase(p, "Frame", label, 110, tip, nil, showIf)
    local function Nudge(d)
        if IsShiftKeyDown and IsShiftKeyDown() then d = d * 5 end
        local v = max(-60, min(60, get() + d))
        if v ~= get() then set(v); Changed() end
    end
    local plus = FlatButton(row, "+", 24, 21, function() Nudge(1) end); plus:SetPoint("RIGHT")
    local val = OneLine(Text(row, 12, C.text)); val:SetPoint("RIGHT", plus, "LEFT", 0, 0); val:SetWidth(56)
    local minus = FlatButton(row, "-", 24, 21, function() Nudge(-1) end); minus:SetPoint("RIGHT", val, "LEFT", 0, 0)
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel", function(_, d) Nudge(d) end)
    table.insert(refreshers, function()
        local v = get()
        val:SetText((v > 0 and "+" or "") .. v .. " px")
    end)
    row.plus, row.minus = plus, minus
    return row
end

-- the ring styles or trail particles, as pictures
local function StyleGrid(p, list, cols, get, set, tintFn, iconSize)
    local rows = math.ceil(#list / cols)
    local gap, ch = 4, 40
    local cw = (p.w - gap * (cols - 1)) / cols
    local holder = CreateFrame("Frame", nil, p.frame)
    holder:SetSize(p.w, rows * (ch + gap))
    local btns = {}
    for i, st in ipairs(list) do
        local b = CreateFrame("Button", nil, holder)
        b:SetSize(cw, ch)
        b:SetPoint("TOPLEFT", ((i - 1) % cols) * (cw + gap), -floor((i - 1) / cols) * (ch + gap))
        Fill(b, C.well):SetAllPoints()
        Border(b)
        local icon = b:CreateTexture(nil, "ARTWORK")
        icon:SetTexture(MEDIA .. st.tex); icon:SetSize(iconSize, iconSize); icon:SetPoint("CENTER")
        b.icon = icon
        b:SetScript("OnClick", function() set(i); Sound(true); Changed() end)
        b:SetScript("OnEnter", function(self)
            if get() ~= i then self:SetBorderColor(C.accent[1], C.accent[2], C.accent[3], 0.45) end
            GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(ns.Translate(st.name), 1, 1, 1); GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function(self)
            if get() ~= i then self:SetBorderColor(unpack(C.line)) end
            GameTooltip:Hide()
        end)
        btns[i] = b
    end
    table.insert(tints, function()
        if not holder:IsVisible() then return end
        local r, g, b = tintFn()
        for i, btn in ipairs(btns) do
            if list[i].fullColour then btn.icon:SetVertexColor(1, 1, 1, 1) else btn.icon:SetVertexColor(r, g, b, 1) end
        end
    end)
    table.insert(refreshers, function()
        local cur = get()
        for i, b in ipairs(btns) do
            if i == cur then b:SetBorderColor(C.accent[1], C.accent[2], C.accent[3], 1) else b:SetBorderColor(unpack(C.line)) end
        end
    end)
    Add(p, holder, rows * (ch + gap) + 4)
end

------------------------------------------------------------------------
-- The picture: your cursor, to scale, with the part you're editing lit up
------------------------------------------------------------------------
local THICK = { "ring_thin", "ring_classic", "ring_bold" }
local CROP_MARGIN = (1 - ns.RING_FRACTION) / 2 - 0.02
local REST = 0.4                                       -- how bright the parts you're not editing are
local GHOST = 0.45                                     -- the part you're editing, while it's off
local CYCLE = 5                                        -- the part you're editing replays this often, in seconds

-- half a ring texture, filled from the bottom up to p (as the swing timer draws it)
local function Half(tex, side, path, hub, size, p, r, g, b, a)
    if p <= 0.001 or a <= 0.005 then tex:Hide() return end
    local h = 1
    if p < 1 then h = CROP_MARGIN + (1 - 2 * CROP_MARGIN) * (1 - cos(p * pi)) / 2 end
    tex:SetTexture(path)
    if side == "L" then tex:SetTexCoord(0, 0.5, 1 - h, 1) else tex:SetTexCoord(0.5, 1, 1 - h, 1) end
    tex:ClearAllPoints()
    tex:SetPoint("BOTTOMLEFT", hub, "CENTER", side == "L" and -size / 2 or 0, -size / 2)
    tex:SetSize(size / 2, size * h)
    tex:SetVertexColor(r, g, b, a)
    tex:Show()
end

local function OffHandSpeed()
    if not UnitAttackSpeed then return nil end
    local ok, _, off = pcall(UnitAttackSpeed, "player")
    if not ok then return nil end
    local ok2, n = pcall(function() return off + 0 end)
    return ok2 and n and n > 0 and n or nil
end

local function Rotate(tex, a) if tex.SetRotation then tex:SetRotation(a) end end

-- the settings to draw: yours, with the part you're editing counted as on so
-- it takes its proper place even while it's off
local viewFor, viewKey, view
local function View(key)
    local D = db()
    if not key or PART[key].get() then return D end
    if viewFor ~= D or viewKey ~= key then
        viewFor, viewKey = D, key
        view = setmetatable({ [key] = setmetatable({ enabled = true }, { __index = function(_, k) return D[key][k] end }) },
            { __index = function(_, k) return D[k] end })
    end
    return view
end

-- editing: true on the editor page (parts dim, light up and can be clicked), false on Looks.
-- react (the Reactions page): called every frame, returns the reaction to draw and its caption
local function BuildStage(page, editing, react)
    local st = CreateFrame("Button", nil, page)
    st:SetSize(LW, LW)
    st:SetPoint("TOPLEFT", page, "TOPLEFT", LX, -TOP)
    if st.SetClipsChildren then st:SetClipsChildren(true) end
    Fill(st, C.well):SetAllPoints()
    Border(st)
    local wash = st:CreateTexture(nil, "BACKGROUND", nil, 1)
    wash:SetTexture(MEDIA .. "p_glow"); wash:SetPoint("CENTER"); wash:SetSize(330, 330); wash:SetVertexColor(0.16, 0.20, 0.27, 0.55)

    local art = CreateFrame("Frame", nil, st)              -- everything drawn is on a child, so it's clipped to the box
    art:SetAllPoints()
    local hub = CreateFrame("Frame", nil, art)             -- the middle of the ring
    hub:SetSize(2, 2); hub:SetPoint("CENTER")
    local function New(layer, sub, path, blend)
        local t = art:CreateTexture(nil, layer, nil, sub)
        if path then t:SetTexture(MEDIA .. path) end
        if blend then t:SetBlendMode(blend) end
        t:Hide()
        return t
    end
    local function Centre(t, size) t:SetSize(size, size); t:ClearAllPoints(); t:SetPoint("CENTER", hub, "CENTER") end

    local ringShadow = New("ARTWORK", 0, "ring_shadow")
    local ringHalo = New("ARTWORK", 1, "ring_halo", "ADD")
    local ringTex = New("ARTWORK", 3)
    local gcdTrack, gcdFull = New("ARTWORK", 1), New("ARTWORK", 2)
    local cd
    pcall(function() cd = CreateFrame("Cooldown", nil, art) end)
    if cd then
        cd:SetPoint("CENTER", hub, "CENTER")
        if cd.SetDrawEdge then cd:SetDrawEdge(false) end
        if cd.SetDrawBling then cd:SetDrawBling(false) end
        if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
        if cd.SetReverse then cd:SetReverse(true) end
        cd:EnableMouse(false)
        cd:Hide()
    end
    local swTrack, swL, swR = New("ARTWORK", 1), New("ARTWORK", 2), New("ARTWORK", 2)
    local swGlowL, swGlowR = New("ARTWORK", 3, nil, "ADD"), New("ARTWORK", 3, nil, "ADD")
    local pwTrack, pwFill, pwPips = New("ARTWORK", 1), New("ARTWORK", 2), {}
    local pwGlow = {}
    for i = 1, 5 do pwPips[i] = New("ARTWORK", 2); pwGlow[i] = New("ARTWORK", 1, "p_glow", "ADD") end
    local dots = {}
    for i = 1, 24 do dots[i] = New("BORDER", 2) end
    local bolt = ns.canLine and ns.NewBolt(art, "BORDER", 2)
    local ping = New("BORDER", 3, "ring_soft")
    local sparks = {}
    for i = 1, 24 do sparks[i] = New("OVERLAY", 1, "p_glow", "ADD") end
    local blade, ball, core = New("ARTWORK", 4, "fx_sword"), New("OVERLAY", 2, "p_glow", "ADD"), New("OVERLAY", 3, "p_glow", "ADD")
    local bolts = {}
    for i = 1, 6 do bolts[i] = New("ARTWORK", 5, "p_glow", "ADD") end
    local top = CreateFrame("Frame", nil, st)              -- the pointer sits above the cooldown sweep
    top:SetAllPoints(); top:SetFrameLevel(st:GetFrameLevel() + 6)
    local pointer = top:CreateTexture(nil, "OVERLAY")
    pointer:SetTexture("Interface\\Cursor\\Point")
    pointer:SetSize(26, 26); pointer:SetPoint("TOPLEFT", st, "CENTER", -2, 2)
    local offNote = Text(top, 13, C.dim)
    offNote:SetPoint("CENTER", 0, -40); offNote:SetText("Lumen is switched off")
    local caption = Text(top, 11, C.dim)                   -- which bit is playing: "Melee", "Channels"
    caption:SetPoint("BOTTOM", 0, 8)
    local captionNow

    local pings = react and ns.BuildPings(art)

    local radii = {}
    st.radii, st.scaleNow, st.hot, st.lit = radii, 1, nil, {}
    st.art = art
    local spin, cdStart, cdTex = 0, nil, nil

    -- which part of the picture the mouse is on
    local function PartUnderMouse()
        if not (st:IsMouseOver() and db().enabled) then return nil end
        local mx, my = GetCursorPosition()
        local s = st:GetEffectiveScale()
        local cx, cy = hub:GetCenter()
        if not (mx and cx and s and s > 0) then return nil end
        local dx, dy = mx / s - cx, my / s - cy
        local dist = math.sqrt(dx * dx + dy * dy)
        local best, bestD = nil, 13
        for key, r in pairs(radii) do
            local reach = true
            if key == "power" then reach = abs(dy) > dist * 0.45 end       -- the arc below and the pips above
            local e = abs(dist - r)
            if reach and e < bestD then best, bestD = key, e end
        end
        if bestD > 7 and st.lit.trail and dx > 8 and dy < -4 and dy > -dx * 1.7 then best = "trail" end
        if not best and st.lit.sword and dist < 130 then best = "sword" end
        return best
    end
    st.PartUnderMouse = PartUnderMouse

    -- how bright to draw a part, or nil if it isn't showing
    local function Bright(key)
        if PART[key].get() then
            if not editing or sel == key then return 1 end
            return st.hot == key and 0.8 or REST
        end
        if (editing and sel == key) or (react and key == "ring") then return GHOST end
    end
    local function Track(t, path, size, a) t:SetTexture(path); Centre(t, size); t:SetVertexColor(GREY[1], GREY[2], GREY[3], 0.18 * a); t:Show() end

    local function DrawRing(D, sc, a, elapsed, tighten)
        local r = D.ring
        local style = ns.RING_STYLES[r.style] or ns.RING_STYLES[1]
        a = a * (0.35 + 0.65 * r.alpha)
        local cr, cg, cb = ns.Tint(false, ns.RingColor())
        local rsize = ns.RingSize(D) * sc * (1 + (st.flare or 0) * 0.9)
        local size = rsize * TexScale(style) * (r.pulse and (1 + sin(GetTime() * r.pulseSpeed * pi * 2) * r.pulseDepth) or 1) * tighten
        if r.spin ~= 0 and style.kind ~= "reticle" and not style.laurel then spin = (spin + r.spin * elapsed * pi / 180) % (pi * 2) else spin = 0 end
        ringTex:SetTexture(MEDIA .. (style.laurel and style.tex or (style.ringTex or style.tex)))
        Centre(ringTex, size); Rotate(ringTex, spin)
        if style.fullColour then local fr, fg, fb = ns.Tint(false, 1, 1, 1); ringTex:SetVertexColor(fr, fg, fb, a) else ringTex:SetVertexColor(cr, cg, cb, a) end
        ringTex:Show()
        local gs = rsize / ns.RING_FRACTION
        if r.halo and style.kind ~= "reticle" then Centre(ringHalo, gs); ringHalo:SetVertexColor(cr, cg, cb, r.haloAlpha * a); ringHalo:Show() else ringHalo:Hide() end
        if r.shadow and style.kind ~= "reticle" then Centre(ringShadow, gs); ringShadow:SetVertexColor(0, 0, 0, r.shadowAlpha * a); ringShadow:Show() else ringShadow:Hide() end
        radii.ring = rsize / 2
    end

    -- The trail as it'd look just after the cursor swept up and to the left.
    local function HideTrail()
        for _, d in ipairs(dots) do d:Hide() end
        if bolt then bolt.Clear() end
    end
    local function DrawTrail(D, sc, a)
        local t = D.trail
        local ts = ns.TRAIL_STYLES[t.style] or ns.TRAIL_STYLES[1]
        local now = GetTime()
        local ox, oy = 0, 0
        if not t.followRing then ox, oy = (t.offsetX - D.ring.offsetX) * sc, -(t.offsetY - D.ring.offsetY) * sc end
        if ts.bolt and bolt then
            local r, g, b
            if t.rainbow then r, g, b = ns.HSV(now * 0.35, 0.6, 1) else r, g, b = Own(t) end
            r, g, b = ns.Tint(true, r, g, b)
            local cx, cy = LW / 2 + D.ring.offsetX * sc + ox, LW / 2 - D.ring.offsetY * sc + oy
            local n = max(4, min(12, floor(t.life * 16 + 0.5)))
            bolt.n = 0
            for i = n, 1, -1 do                                -- oldest first; age stands in for distance
                local d = (i - 1) * 19
                bolt.Add(cx + d * 0.78, cy - d * 0.63, now - (i - 1) / n * 0.8, 0)
            end
            bolt.Draw(now, 1, t.size * sc * 2.6, r, g, b, t.alpha * a, true)
            for _, d in ipairs(dots) do d:Hide() end
            return
        end
        if bolt then bolt.Clear() end
        local n = max(4, min(#dots, floor(t.life * 260 / t.spacing + 0.5)))
        for i, dot in ipairs(dots) do
            if i <= n then
                local k = (i - 1) / n
                local step = t.spacing * sc * 0.6
                if ts.own then step = min(step, 26) end             -- up this close, only a couple would fit
                local d = 6 + i * step
                local x, y = d * 0.78, -d * 0.63
                local rot, wide = ts.spin and (i * 0.7 + now * 0.4) or 0, 1
                if t.drift then x = x + sin(now * 1.3 + i * 2.4) * 9 * k; y = y + k * 14 end
                if ts.snow then x = x + sin(now * 1.5 + i) * 5 * k; y = y - k * 18 end
                if ts.confetti then x = x + sin(i * 5.1) * 9 * k; y = y - k * 20 end
                local sz = t.size * sc * 0.62 * (t.shrink and 1 - 0.75 * k or 1)
                local al = (1 - k) * (1 - k * 0.4)
                if ts.own then
                    if ts.rise then y = y + (ts.rise[1] + ts.rise[2]) / 2 * t.life * k * sc * 0.6 end
                    x = x + sin(i * 5.1) * (ts.spread or 0) * t.life * k * sc * 0.6
                    if ts.sway then x = x + sin(now * 1.4 + i * 2.1) * 7 * k end
                    if ts.aim then rot = 2.462 end                 -- up and to the left
                    if ts.flutter then x, y = x + sin(i * 2.7) * 13, y + cos(i * 2.7) * 13; wide = 0.5 + 0.5 * abs(cos(now * 0.9 + i * 1.7)) end
                    sz = sz * (ts.scale or 1)
                    if ts.linger then al = 1 - k * k end
                    if ts.grow then
                        sz = t.size * sc * 0.62 * (ts.scale or 1) * (0.6 + ts.grow * k)
                        al = sin(pi * min(1, k * 0.8 + 0.2)) * (ts.alpha or 1)
                    end
                    if ts.glint then al = al * (0.65 + 0.35 * sin(now * 5 + i * 1.9)) end
                end
                local r, g, b
                if ts.fullColour then r, g, b = 1, 1, 1
                elseif t.rainbow then r, g, b = ns.HSV(now * 0.35 - i * 0.04, 0.6, 1)
                else
                    r, g, b = Own(t)
                    if ts.vary then
                        local v = ts.vary[(i * 3) % #ts.vary + 1]
                        local w = v[4] + (v[5] - v[4]) * ((i * 7) % 5) / 4
                        r, g, b = r + (v[1] - r) * w, g + (v[2] - g) * w, b + (v[3] - b) * w
                    end
                end
                r, g, b = ns.Tint(true, r, g, b)
                sz = max(3, sz)
                dot:SetTexture(MEDIA .. ts.tex)
                dot:SetBlendMode(t.additive and "ADD" or "BLEND")
                dot:SetSize(sz * wide, sz)
                dot:ClearAllPoints(); dot:SetPoint("CENTER", hub, "CENTER", ox + x, oy + y)
                Rotate(dot, rot)
                dot:SetVertexColor(r, g, b, t.alpha * al * a)
                dot:Show()
            else
                dot:Hide()
            end
        end
    end

    -- While you're editing the GCD ring it plays through whatever's switched on:
    -- a GCD, a cast, a channel and an interrupted cast, each with its flash.
    local plan = {}
    local function Plan(D, now)
        local g, c = D.gcd, D.cast
        local GAP = 0.45
        local total = (g.enabled and 1.5 + 0.3 + GAP or 0) + (c.enabled and (2 + 0.35 + GAP) + (2 + GAP) + (1.1 + 0.45 + GAP) or 0)
        plan.kind, plan.at = nil, 0
        if total == 0 then return plan end
        local t = (now - selectedAt) % total
        local function Step(kind, len)
            if t and t < len then plan.kind, plan.at, t = kind, t, nil elseif t then t = t - len end
        end
        if g.enabled then Step("gcd", 1.5); Step("ready", 0.3); Step(nil, GAP) end
        if c.enabled then
            Step("cast", 2); Step("landed", 0.35); Step(nil, GAP)
            Step("channel", 2); Step(nil, GAP)
            Step("cut", 1.1); Step("failed", 0.45); Step(nil, GAP)
        end
        return plan
    end
    local CAPTION = { gcd = "GCD", ready = "GCD", cast = "Casts", landed = "Casts", channel = "Channels", cut = "Interrupted", failed = "Interrupted" }

    local function DrawGCD(D, sc, a, pl, now)
        local g, c = D.gcd, D.cast
        local reticle = g.enabled and ns.GCDOnReticle(D)
        if reticle and not c.enabled then gcdTrack:Hide(); gcdFull:Hide(); if cd then cd:Hide() end return end
        local d = ns.GCDDiameter(D) * sc
        radii.gcd = d / 2
        local path, size = MEDIA .. (THICK[g.thickness] or THICK[2]), d / ns.RING_FRACTION
        a = a * g.alpha
        Track(gcdTrack, path, size, a)
        local kind, at = pl and pl.kind, pl and pl.at
        if reticle and (kind == "gcd" or kind == "ready") then kind = nil end      -- the brackets show those

        -- the parts that sweep round
        local len = (kind == "gcd" and 1.5) or ((kind == "cast" or kind == "channel" or kind == "cut") and 2) or nil
        if len and cd then
            local r, gg, b
            if kind == "gcd" then r, gg, b = Own(g) else r, gg, b = ns.CastColour(D, kind == "channel" and "channel" or "cast") end
            local drain = kind == "channel" and c.drain or false
            gcdFull:Hide()
            if cdTex ~= path then cd:SetSwipeTexture(path); cdTex = path end
            if cd.lumenDrain ~= drain then if cd.SetReverse then cd:SetReverse(not drain) end cd.lumenDrain = drain end
            cd:SetSize(size, size)
            cd:SetSwipeColor(r, gg, b, a)
            local start = now - at
            if not cdStart or abs(cdStart - start) > 0.1 or cd.lumenLen ~= len then cd:SetCooldown(start, len); cdStart, cd.lumenLen = start, len end
            cd:Show()
            return
        end
        if cd then cd:Hide() end
        cdStart = nil

        -- the flashes, as they look on your cursor
        local r, gg, b, grow, fade
        if kind == "ready" and g.flash then
            local k = at / 0.3
            r, gg, b = Own(g); grow, fade = 1 + 0.35 * k, 1 - k
        elseif kind == "landed" and c.flash then
            local k = at / 0.35
            r, gg, b = ns.CastColour(D, "cast"); r, gg, b = 0.5 + r * 0.5, 0.5 + gg * 0.5, 0.5 + b * 0.5
            grow, fade = 1 + 0.3 * k, 1 - k
        elseif kind == "failed" and c.failFlash then
            local k = at / 0.45
            r, gg, b = ns.CastColour(D, "fail"); grow, fade = 1 + 0.08 * sin(k * 18) * (1 - k), 1 - k
        elseif not pl then                               -- not being edited: a still, full ring
            if g.enabled and not reticle then r, gg, b = Own(g) else r, gg, b = ns.CastColour(D, "cast") end
            grow, fade = 1, 1
        end
        if not r then gcdFull:Hide() return end
        gcdFull:SetTexture(path); Centre(gcdFull, size * grow)
        gcdFull:SetVertexColor(r, gg, b, a * fade); gcdFull:Show()
    end

    -- Melee fills each half for its own hand; ranged fills both together. With
    -- both switched on, the one you're editing takes turns.
    local function DrawSwing(D, sc, a, cycle, now)
        local s = D.swing
        local mode = (s.melee and "Melee") or (s.ranged and "Ranged") or nil
        if cycle and s.melee and s.ranged and floor((now - selectedAt) / CYCLE) % 2 == 1 then mode = "Ranged" end
        st.caption = cycle and (mode or "Nothing chosen") or st.caption
        if not mode and not cycle then                   -- nothing to show on your cursor either
            swTrack:Hide(); swL:Hide(); swR:Hide(); swGlowL:Hide(); swGlowR:Hide()
            return
        end
        local d = ns.SwingDiameter(D) * sc
        radii.swing = d / 2
        local path, size = MEDIA .. (THICK[s.thickness] or THICK[2]), d / ns.RING_FRACTION
        a = a * s.alpha
        Track(swTrack, path, size, a)
        if not mode then swL:Hide(); swR:Hide(); swGlowL:Hide(); swGlowR:Hide() return end
        local mr, mg, mb = ns.SwingColour(s, "m_")
        local rr, rg, rb, two = mr, mg, mb, false
        if mode == "Melee" and (cycle or OffHandSpeed()) then rr, rg, rb = ns.SwingColour(s, "o_"); two = true end
        local lenL, lenR = 2.4, two and 1.7 or 2.4
        local function Fill_(len) return cycle and cycle < len and cycle / len or 1 end
        local function Flash_(len) return cycle and s.flash and cycle >= len and cycle < len + 0.25 and 1 - (cycle - len) / 0.25 or 0 end
        Half(swL, "L", path, hub, size, Fill_(lenL), mr, mg, mb, a)
        Half(swR, "R", path, hub, size, Fill_(lenR), rr, rg, rb, a)
        Half(swGlowL, "L", path, hub, size, 1, mr, mg, mb, a * Flash_(lenL))
        Half(swGlowR, "R", path, hub, size, 1, rr, rg, rb, a * Flash_(lenR))
    end

    local function DrawPower(D, sc, a, cycle)
        local pw = D.power
        local ptype = ns.PowerType()
        local mine = editing and sel == "power"
        local pr = ns.PowerRadius(D) * sc
        radii.power = pr
        a = a * pw.alpha
        local f = pr / 140
        local aw, ah = 256 * f, 128 * f
        local path = MEDIA .. ({ "pw_arc1", "pw_arc2", "pw_arc3" })[pw.thickness or 2]
        if pw.bar and (ptype ~= 0 or pw.mana) then
            pwTrack:SetTexture(path); pwTrack:SetSize(aw, ah)
            pwTrack:ClearAllPoints(); pwTrack:SetPoint("TOPLEFT", hub, "CENTER", -aw / 2, -20 * f)
            pwTrack:SetVertexColor(GREY[1], GREY[2], GREY[3], 0.18 * a); pwTrack:Show()
            local fill = cycle and min(0.72, 0.15 + cycle * 0.2) or 0.66
            local r, g, b = ns.PowerArcColour(pw, ptype)
            pwFill:SetTexture(path); pwFill:SetTexCoord(0, fill, 0, 1); pwFill:SetSize(aw * fill, ah)
            pwFill:ClearAllPoints(); pwFill:SetPoint("TOPLEFT", hub, "CENTER", -aw / 2, -20 * f)
            pwFill:SetVertexColor(r, g, b, a); pwFill:Show()
        else
            pwTrack:Hide(); pwFill:Hide()
        end
        local base = ({ 7, 9, 11 })[pw.thickness or 2] * sc
        local step = ns.PipStep(base, pr)
        local lit = cycle and min(5, floor(cycle * 1.6)) or 3
        if cycle and not pw.bar and not pw.combo then st.caption = "Nothing chosen" end
        local r, g, b = ns.PowerComboColour(pw)
        for i, t in ipairs(pwPips) do
            if pw.combo and (mine or ns.PowerUsesCombo()) then
                local ang = pi / 2 + (3 - i) * step
                t:SetTexture(MEDIA .. ({ "pw_dot", "pw_diamond", "pw_bar" })[pw.pipShape or 1])
                t:SetSize(base / 0.75, base / 0.75)
                t:ClearAllPoints(); t:SetPoint("CENTER", hub, "CENTER", cos(ang) * pr, sin(ang) * pr)
                t:SetVertexColor(r, g, b, a * (i <= lit and 1 or 0.25)); t:Show()
                if cycle and lit == 5 and pw.pulse then          -- full: a pulse, then a steady glow
                    local k = max(0, 1 - (cycle - 3.125) / 0.6)
                    local w = base / 0.75 * 2.6 * (1 + 0.3 * k)
                    pwGlow[i]:SetSize(w, w)
                    pwGlow[i]:ClearAllPoints(); pwGlow[i]:SetPoint("CENTER", hub, "CENTER", cos(ang) * pr, sin(ang) * pr)
                    pwGlow[i]:SetVertexColor(r, g, b, a * (0.45 + 0.55 * k)); pwGlow[i]:Show()
                else
                    pwGlow[i]:Hide()
                end
            else
                t:Hide(); pwGlow[i]:Hide()
            end
        end
    end

    local function DrawSonar(D, sc, a, now)
        local e = D.sonar
        local k = ((now - selectedAt) % (editing and 2.2 or CYCLE)) / 1.4
        if k >= 1 then ping:Hide() return end
        local r, g, b = Own(e)
        Centre(ping, e.size * sc * (0.15 + 0.85 * (1 - (1 - k) * (1 - k))) / ns.RING_FRACTION)
        ping:SetVertexColor(r, g, b, (1 - k) ^ 1.6 * a); ping:Show()
    end

    local MIX = { { 1, 0.90, 0.55 }, { 1, 0.97, 0.90 }, { 1, 0.78, 0.35 }, { 0.60, 0.86, 1 }, { 1, 0.60, 0.62 }, { 0.75, 1, 0.70 } }
    local function DrawFireworks(D, a, now)
        local e = D.fireworks
        local k = ((now - selectedAt) % (editing and 2.6 or CYCLE)) / 1.4
        for i, s in ipairs(sparks) do
            if k < 1 then
                local ang = i / #sparks * pi * 2 + 0.2
                local d = (26 + (34 + (i * 7) % 5 * 8) * (1 - (1 - k) * (1 - k))) * e.size * 1.25
                local r, g, b
                if e.colourful then local c = MIX[i % #MIX + 1]; r, g, b = c[1], c[2], c[3] else r, g, b = Own(e) end
                local sz = (9 + i % 3 * 3) * e.size * (1 - k * 0.4)
                s:SetSize(sz, sz)
                s:ClearAllPoints(); s:SetPoint("CENTER", hub, "CENTER", cos(ang) * d, sin(ang) * d - k * k * 26)
                s:SetVertexColor(r, g, b, (1 - k) * a); s:Show()
            else
                s:Hide()
            end
        end
    end

    local function DrawSword(D, sc, a, now)
        local e, K = D.sword, ns.SWORD
        local S = e.length * sc / K.fraction
        local ang = e.angle * pi / 180
        local ca, sa = cos(ang), sin(ang)
        local gx, gy = e.right * sc, -e.down * sc
        local cx, cy = gx - K.grip * S * sa, gy + K.grip * S * ca
        blade:SetSize(S, S); blade:ClearAllPoints(); blade:SetPoint("CENTER", st, "CENTER", cx, cy)
        Rotate(blade, ang); blade:SetVertexColor(1, 1, 1, a); blade:Show()
        local bx, by = cx + K.holeX * S * ca - K.holeY * S * sa, cy + K.holeX * S * sa + K.holeY * S * ca
        local r, g, b = Own(e)
        if e.ball then
            local hs = 0.34 * S * (1 + 0.05 * sin(now * 17))
            ball:SetSize(hs, hs); ball:ClearAllPoints(); ball:SetPoint("CENTER", st, "CENTER", bx, by); ball:SetVertexColor(r, g, b, 0.75 * a); ball:Show()
            core:SetSize(0.15 * S, 0.15 * S); core:ClearAllPoints(); core:SetPoint("CENTER", st, "CENTER", bx, by)
            core:SetVertexColor(0.8 + r * 0.2, 0.9 + g * 0.1, 1, 0.95 * a); core:Show()
        else
            ball:Hide(); core:Hide()
        end
        for i, t in ipairs(bolts) do
            if e.trail then
                local sz = max(4, 0.13 * S * (1 - i / 9))
                t:SetSize(sz, sz); t:ClearAllPoints()
                t:SetPoint("CENTER", st, "CENTER", bx - i * 9, by - i * 4 + sin(i * 2.6 + floor(now * 12)) * 5)
                t:SetVertexColor(r, g, b, (1 - i / 7) * 0.8 * a); t:Show()
            else
                t:Hide()
            end
        end
    end

    local function HideSet(...)
        for i = 1, select("#", ...) do
            local t = select(i, ...)
            if t.Hide then t:Hide() else for _, x in ipairs(t) do x:Hide() end end
        end
    end

    st:SetScript("OnUpdate", function(self, elapsed)
        if not db() then return end
        local now = GetTime()
        local key = editing and sel or react and "ring" or nil
        local D = View(key)
        st.hot = editing and not st.drag and PartUnderMouse() or nil
        offNote:SetShown(not D.enabled)
        pointer:SetVertexColor(1, 1, 1, 1)

        -- what's on show, and how bright
        local lit = st.lit
        for _, p in ipairs(PARTS) do lit[p.key] = D.enabled and Bright(p.key) or nil end
        if key and key ~= "sonar" then lit.sonar = nil end             -- on the editor, these two only play while you edit them
        if key and key ~= "fireworks" then lit.fireworks = nil end
        if key == "sword" and not PART.sword.get() then                -- turning it on puts everything else away, so show it alone
            for _, p in ipairs(PARTS) do if p.key ~= "sword" then lit[p.key] = nil end end
        end
        if react then lit.sword = nil end                              -- it's the ring that reacts
        for k in pairs(radii) do radii[k] = nil end

        -- to scale: as big as fits
        local outer = max(20, lit.ring and D.ring.size or 0, lit.gcd and ns.GCDDiameter(D) or 0, lit.swing and ns.SwingDiameter(D) or 0,
            lit.power and ns.PowerRadius(D) * 2 + 12 or 0, lit.sonar and (editing and D.sonar.size or min(D.sonar.size, D.ring.size * 2.2)) or 0)
        if lit.sword then outer = max(outer, (D.sword.length + max(abs(D.sword.right), abs(D.sword.down))) * 1.35) end
        local sc = min(4, 262 / outer)
        if react then sc = min(2.4, 215 / (outer * (1 + D.hover.by / 100))) end        -- room to grow, and for the pings
        st.scaleNow = sc
        hub:ClearAllPoints()
        hub:SetPoint("CENTER", st, "CENTER", D.ring.offsetX * sc, -D.ring.offsetY * sc)

        -- the part you're editing replays every few seconds; everything else holds still
        local function Cycle(k) if key == k and D.enabled then return (now - selectedAt) % CYCLE end end

        local rx, rcaption
        if react then
            rx, rcaption = react(now, elapsed)
            st.flare = rx.shake
            ns.SetHover(1 + rx.grow * D.hover.by / 100, rx.tint, rx.r, rx.g, rx.b, D.hover.trail, rx.pop)
        end

        local tighten = 1
        local pl = Cycle("gcd") and Plan(D, now) or nil
        st.caption = pl and CAPTION[pl.kind] or nil
        if pl and pl.kind == "gcd" and ns.GCDOnReticle(D) then tighten = 1 + 0.45 * (1 - pl.at / 1.5) end
        if lit.ring then DrawRing(D, sc, lit.ring, elapsed, tighten) else HideSet(ringTex, ringHalo, ringShadow) end
        if lit.trail then DrawTrail(D, sc, lit.trail) else HideTrail() end
        if lit.gcd then DrawGCD(D, sc, lit.gcd, pl, now) else HideSet(gcdTrack, gcdFull); if cd then cd:Hide() end end
        if lit.swing then DrawSwing(D, sc, lit.swing, Cycle("swing"), now) else HideSet(swTrack, swL, swR, swGlowL, swGlowR) end
        if lit.power then DrawPower(D, sc, lit.power, Cycle("power")) else HideSet(pwTrack, pwFill, pwPips, pwGlow) end
        if lit.sonar then DrawSonar(D, sc, lit.sonar, now) else ping:Hide() end
        if lit.fireworks then DrawFireworks(D, lit.fireworks, now) else HideSet(sparks) end
        if lit.sword then DrawSword(D, sc, lit.sword, now) else HideSet(blade, ball, core, bolts) end

        if react then
            st.caption = D.enabled and rcaption or nil
            if D.enabled then
                local ox, oy = D.ring.offsetX * sc, -D.ring.offsetY * sc
                local r, g, b = ns.Tint(false, ns.RingColor())
                pings.Draw(rx, hub, "CENTER", 0, 0, ns.RingSize(D) * sc / 2, ns.OuterRadius(D) * sc, sc,
                    LW / 2 + ox, LW / 2 - ox, LW / 2 - oy, LW / 2 + oy - 26, r, g, b, 1)       -- stopping short of the caption
            else
                pings.Hide()
            end
            ns.SetHover()
        end

        if st.caption ~= captionNow then captionNow = st.caption; caption:SetText(captionNow or "") end

        -- dragging the ring, or a trail with its own spot
        local g = st.drag
        if g then
            local mx, my = GetCursorPosition()
            local es = st:GetEffectiveScale()
            local dx, dy = (mx - g.mx) / es, (my - g.my) / es
            if not g.moving and dx * dx + dy * dy > 16 then g.moving = true end        -- a click isn't a drag
            if g.moving then
                local e = db()[g.key]
                local function To(v) return max(-60, min(60, floor(v + 0.5))) end
                local x, y = To(g.x + dx / g.sc), To(g.y - dy / g.sc)
                if x ~= e.offsetX or y ~= e.offsetY then e.offsetX, e.offsetY = x, y; Changed() end
            end
        end
    end)

    if editing then
        st:SetScript("OnMouseDown", function()
            local key = PartUnderMouse()
            if not key then return end
            if key ~= sel then Sound(true) end
            SelectPart(key)
            local own = key == "ring" or (key == "trail" and not db().trail.followRing)
            if own and PART[key].get() then
                local mx, my = GetCursorPosition()
                st.drag = { key = key, mx = mx, my = my, x = db()[key].offsetX, y = db()[key].offsetY, sc = st.scaleNow }
            end
            TourDid("preview")
        end)
        st:SetScript("OnMouseUp", function() st.drag = nil end)
        st:HookScript("OnHide", function() st.drag = nil end)
    end
    return st
end

------------------------------------------------------------------------
-- Each part's settings
------------------------------------------------------------------------
local function Pct(v) return floor(v * 100 + 0.5) .. "%" end
local function Px(v) return v .. " px" end
local function Every(v) return v == 0 and "shake only" or string.format("%.1fs", v) end

local function Position(p, key, tipX, tipY, showIf)
    local e = function() return db()[key] end
    StepRow(p, "X offset", function() return e().offsetX end, function(v) e().offsetX = v end, tipX, showIf)
    StepRow(p, "Y offset", function() return e().offsetY end, function(v) e().offsetY = v end, tipY, showIf)
end
local function ResetOffsets(f, key)
    local b = FlatButton(f, "Reset", 60, 18, function() local e = db()[key]; e.offsetX, e.offsetY = 0, 0; Changed() end)
    b:SetPoint("BOTTOMRIGHT", 0, 2)
    Tooltip(b, "Reset position", "Puts it back on the cursor's click point.")
    table.insert(refreshers, function() local e = db()[key]; b:SetShown(e.offsetX ~= 0 or e.offsetY ~= 0) end)
end

local PANELS = {}
function PANELS.ring(p)
    local r = function() return db().ring end
    StyleGrid(p, ns.RING_STYLES, 7, function() return r().style end, function(v) r().style = v end, ns.RingColor, 33)
    SliderRow(p, "Size", 16, 140, 1, function() return r().size end, function(v) r().size = v end, Px)
    SliderRow(p, "Opacity", 0.1, 1, 0.05, function() return r().alpha end, function(v) r().alpha = v end, Pct)
    Heading(p, "Colour")
    local function Mode() return (r().classColour and "class") or (r().rainbow and "rainbow") or "pick" end
    local function SetMode(m) r().classColour = (m == "class"); r().rainbow = (m == "rainbow") end
    ChoiceRow(p, "Use", { { "pick", "Pick" },
        { "class", "Class", tip = "Colours your ring in your class's colour, and everything set to \"Ring\" (trail, GCD ring, Sonar...) follows it. "
            .. "Anything you've given its own colour keeps it. Each character gets its own class colour." },
        { "rainbow", "Rainbow" } }, Mode, SetMode)
    local sw = Swatches(p.frame, p.w, function() if Mode() == "pick" then return r().r, r().g, r().b end end,
        function(a, b, c) r().r, r().g, r().b = a, b, c; SetMode("pick") end)
    Add(p, sw, 26, function() return Mode() == "pick" end)
    SliderRow(p, "Rainbow speed", 0.02, 1, 0.01, function() return r().rainbowSpeed end, function(v) r().rainbowSpeed = v end,
        function(v) return string.format("%.2f", v) end, nil, nil, function() return Mode() == "rainbow" end)
    -- class colour: what follows the ring, and a way to bring the rest along
    local line = CreateFrame("Frame", nil, p.frame); line:SetSize(p.w, 26)
    local status = OneLine(Text(line, 11, C.dim, "LEFT")); status:SetPoint("LEFT")
    local match = FlatButton(line, "Match all", 88, 20, function()
        db().trail.matchRing, db().trail.rainbow, db().gcd.matchRing = true, false, true
        db().swing.m_matchRing, db().swing.o_matchRing = true, true
        Changed()
    end)
    match:SetPoint("RIGHT")
    Tooltip(match, "Match all", "Sets the trail, GCD ring and swing timer to follow your ring, so they take your class colour too. "
        .. "You can give any of them its own colour again on its page.")
    table.insert(refreshers, function()
        local no, D = {}, db()
        if not D.trail.matchRing or D.trail.rainbow then no[#no + 1] = "trail" end
        if not D.gcd.matchRing then no[#no + 1] = "GCD ring" end
        if not (D.swing.m_matchRing and D.swing.o_matchRing) then no[#no + 1] = "swing timer" end
        match:SetShown(#no > 0)
        status.lumenFitW = #no > 0 and p.w - 94 or p.w
        status:SetText(#no == 0 and "Trail, GCD ring and swing timer follow it." or ("Not following: |cffffffff" .. table.concat(no, ", ") .. "|r"))
    end)
    Add(p, line, 26, function() return Mode() == "class" end)
    Heading(p, "Effects")
    SliderRow(p, "Halo", 0, 1, 0.05, function() return r().halo and r().haloAlpha or 0 end,
        function(v) r().halo = v > 0.01; if v > 0.01 then r().haloAlpha = v end end,
        function(v) return v < 0.01 and "off" or Pct(v) end, "A soft additive glow around the ring.")
    SliderRow(p, "Breathe", 0, 3, 0.1, function() return r().pulse and r().pulseSpeed or 0 end,
        function(v) r().pulse = v > 0.05; if v > 0.05 then r().pulseSpeed = v end end,
        function(v) return v < 0.05 and "off" or string.format("%.1fx", v) end, "Gently pulses the ring's size.")
    SliderRow(p, "Spin", -180, 180, 5, function() return r().spin end, function(v) r().spin = v end,
        function(v) return v == 0 and "off" or (v .. "°/s") end,
        "Rotates the ring. Looks best with Dotted, Dashed or Runes. Negative spins the other way. The reticle doesn't spin.",
        function() return (ns.RING_STYLES[r().style] or {}).kind ~= "reticle" end)
    SwitchRow(p, "Dark outline", function() return r().shadow end, function(v) r().shadow = v end,
        "A faint dark edge so the ring stays visible on bright snow, fire and spell effects.")
    ResetOffsets(Heading(p, "Position, or drag the ring"), "ring")
    Position(p, "ring",
        "Moves the ring left or right of the cursor's click point. Positive is right. The trail, sonar and fireworks follow it.",
        "Moves the ring up or down from the cursor's click point. Positive is down. The trail, sonar and fireworks follow it.")
end

function PANELS.trail(p)
    local t = function() return db().trail end
    StyleGrid(p, ns.TRAIL_STYLES, 6, function() return t().style end, function(v) t().style = v end, PART.trail.colour, 26)
    SliderRow(p, "Size", 4, 48, 1, function() return t().size end, function(v) t().size = v end, Px)
    SliderRow(p, "Length", 0.1, 1.5, 0.05, function() return t().life end, function(v) t().life = v end,
        function(v) return string.format("%.2fs", v) end, "How long each particle lingers before fading out.")
    local loose = function() return not (ns.TRAIL_STYLES[t().style] or {}).bolt end          -- lightning is one piece
    SliderRow(p, "Spacing", 2, 30, 1, function() return t().spacing end, function(v) t().spacing = v end, Px,
        "Distance between particles. Lower is a smooth ribbon, higher is a dotted path.", loose)
    SliderRow(p, "Opacity", 0.1, 1, 0.05, function() return t().alpha end, function(v) t().alpha = v end, Pct)
    ColourRow(p, "Colour", { get = t, rainbow = true })
    Heading(p, "Motion")
    SwitchRow(p, "Shrink as it fades", function() return t().shrink end, function(v) t().shrink = v end, nil, loose)
    SwitchRow(p, "Drift", function() return t().drift end, function(v) t().drift = v end, "Particles float away like embers.", loose)
    SwitchRow(p, "Additive glow", function() return t().additive end, function(v) t().additive = v end,
        "Brightens what's underneath. Turn off for solid particles (hearts look best off).", loose)
    ResetOffsets(Heading(p, "Position"), "trail")
    SwitchRow(p, "Follow the ring", function() return t().followRing end, function(v) t().followRing = v end,
        "The trail starts wherever your ring is, including its X and Y offset. Switch off to place the trail yourself.")
    Position(p, "trail",
        "Moves where the trail comes from, left or right of the click point. Positive is right.",
        "Moves where the trail comes from, up or down from the click point. Positive is down.",
        function() return not t().followRing end)
end

function PANELS.gcd(p)
    local g, c = function() return db().gcd end, function() return db().cast end
    local gOn, cOn = function() return g().enabled end, function() return c().enabled end
    Heading(p, "GCD")
    SwitchRow(p, "Show GCD ring", gOn, function(v) g().enabled = v end,
        "A ring that fills as your global cooldown runs, so you can see when you're free to cast again. It sits on your ring and follows it around.")
    local from = NoteRow(p, "", 20)
    table.insert(refreshers, function()
        local ref = ns.GCDReference and ns.GCDReference()
        local name = ref and C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(ref)
        from:SetText("Timing from: |cffffffff" .. (type(name) == "string" and name or "waiting for your first cast") .. "|r")
    end)
    ColourRow(p, "Colour", { get = g }, nil, gOn)
    SwitchRow(p, "Flash when ready", function() return g().flash end, function(v) g().flash = v end,
        "A quick pulse the moment the GCD ends.", gOn)
    SwitchRow(p, "Reticle tightens instead", function() return g().reticleTighten end, function(v) g().reticleTighten = v end,
        "When your ring is the Reticle, its brackets close in on the cursor as the GCD runs, instead of showing a separate ring.", gOn)
    Heading(p, "Casts")
    SwitchRow(p, "Show casts on the GCD ring", cOn, function(v) c().enabled = v end,
        "While you cast, the GCD ring's spot fills as your cast does. It works with the GCD ring off too, and nothing else moves.")
    ColourRow(p, "Casts", { get = c, prefix = "c_" }, nil, cOn)
    ColourRow(p, "Channels", { get = c, prefix = "h_" }, nil, cOn)
    ColourRow(p, "Interrupted", { get = c, prefix = "f_" }, nil, cOn)
    SwitchRow(p, "Channels empty as they go", function() return c().drain end, function(v) c().drain = v end,
        "Channelled spells start full and empty, so you can tell them apart from casts at a glance.", cOn)
    SwitchRow(p, "Flash when a cast lands", function() return c().flash end, function(v) c().flash = v end,
        "A quick flash the moment a cast goes off.", cOn)
    SwitchRow(p, "Red flash if interrupted", function() return c().failFlash end, function(v) c().failFlash = v end,
        "Flashes in the Interrupted colour when a cast is cut short or fails.", cOn)
    Heading(p, "Look")
    ChoiceRow(p, "Placement", { { "inside", "Inside" }, { "outside", "Outside" } }, function() return g().placement end, function(v) g().placement = v end,
        "Inside your ring, or just outside it.")
    ChoiceRow(p, "Thickness", THICKNESS, function() return g().thickness end, function(v) g().thickness = v end)
    SliderRow(p, "Opacity", 0.1, 1, 0.05, function() return g().alpha end, function(v) g().alpha = v end, Pct)
end

function PANELS.swing(p)
    local s = function() return db().swing end
    Heading(p, "Weapons")
    SwitchRow(p, "Melee", function() return s().melee end, function(v) s().melee = v end, "Main hand and off hand swings.")
    SwitchRow(p, "Ranged", function() return s().ranged end, function(v) s().ranged = v end,
        "Auto Shot and wand shots. Shown instead of melee while you're shooting.")
    Heading(p, "Colour")
    ColourRow(p, "Main hand and ranged", { get = s, prefix = "m_" })
    ColourRow(p, "Off hand", { get = s, prefix = "o_" })
    Heading(p, "Look")
    ChoiceRow(p, "Thickness", THICKNESS, function() return s().thickness end, function(v) s().thickness = v end)
    SliderRow(p, "Opacity", 0.1, 1, 0.05, function() return s().alpha end, function(v) s().alpha = v end, Pct)
    SwitchRow(p, "Flash on each swing", function() return s().flash end, function(v) s().flash = v end, "A quick pulse on the half that just swung.")
    NoteRow(p, "The left half fills for your main hand, the right half for your off hand, and each swings "
        .. "when it reaches the top. With one weapon, or shooting, both halves fill together. "
        .. "It only shows while you're auto-attacking.", 76)
    NoteRow(p, "Melee is timed from the hits your target takes, so it's spot on when you're the one hitting it "
        .. "and can wobble when lots of people are. Ranged is exact.", 62)
end

function PANELS.power(p)
    local w = function() return db().power end
    local bar, combo = function() return w().bar end, function() return w().combo end
    Heading(p, "Arc")
    SwitchRow(p, "Power arc", bar, function(v) w().bar = v end, "Rage, energy, mana and so on, along the bottom.")
    ColourRow(p, "Colour", { get = w, prefix = "b_", auto = true,
        autoTip = "The game's colour for whatever you have: red rage, gold energy, blue mana. Changes with a druid's form." }, nil, bar)
    SwitchRow(p, "Include mana", function() return w().mana end, function(v) w().mana = v end,
        "Switch off to keep the arc for rage and energy only. Handy on a healer or caster, where it'd always be there.", bar)
    Heading(p, "Combo points")
    SwitchRow(p, "Show combo points", combo, function(v) w().combo = v end, "Pips across the top for rogues, and druids in cat form.")
    ChoiceRow(p, "Shape", { { 1, icon = Pips("pw_dot") }, { 2, icon = Pips("pw_diamond") }, { 3, icon = Pips("pw_bar") } },
        function() return w().pipShape end, function(v) w().pipShape = v end, "Dots, diamonds or bars.", combo)
    ColourRow(p, "Colour", { get = w, prefix = "c_", auto = true, autoTip = "Orange, like the game's own combo points." }, nil, combo)
    SwitchRow(p, "Glow at full combo points", function() return w().pulse end, function(v) w().pulse = v end,
        "The pips glow, and pulse once, when you can't get any more combo points.", combo)
    Heading(p, "Look")
    ChoiceRow(p, "Thickness", THICKNESS, function() return w().thickness end, function(v) w().thickness = v end)
    SliderRow(p, "Opacity", 0.1, 1, 0.05, function() return w().alpha end, function(v) w().alpha = v end, Pct)
    SwitchRow(p, "Only in combat", function() return w().inCombatOnly end, function(v) w().inCombatOnly = v end,
        "Hides it the rest of the time. Off, it's always there, whether or not your swing timer is.")
    NoteRow(p, "The arc fills from left to right as your power builds. Combo points light up one by one, "
        .. "and glow when you can't get any more. Both sit just outside your other rings.", 66)
end

function PANELS.sonar(p)
    local e = function() return db().sonar end
    ColourRow(p, "Colour", { get = e })
    SliderRow(p, "Every", 0, 10, 0.5, function() return e().interval end, function(v) e().interval = v end, Every,
        "How often a ping goes out on its own. Set to zero to ping only when you shake.")
    SliderRow(p, "Reach", 60, 260, 5, function() return e().size end, function(v) e().size = v end, Px)
    NoteRow(p, PART.sonar.tip, 44)
end

function PANELS.fireworks(p)
    local e = function() return db().fireworks end
    SliderRow(p, "Every", 0, 10, 0.5, function() return e().interval end, function(v) e().interval = v end, Every,
        "How often a burst goes off on its own. Set to zero for shakes only.")
    SliderRow(p, "Size", 0.6, 1.6, 0.05, function() return e().size end, function(v) e().size = v end, Pct)
    SwitchRow(p, "Mixed colours", function() return e().colourful end, function(v) e().colourful = v end,
        "Gold, white, blue, pink and green sparks. Switch off to use the colour below.")
    ColourRow(p, "Colour", { get = e }, nil, nil, function() return not e().colourful end)
    SwitchRow(p, "Celebrate level-ups", function() return e().levelUp end, function(v) e().levelUp = v end,
        "A little fireworks show when you level up.")
    NoteRow(p, PART.fireworks.tip, 44)
end

function PANELS.sword(p)
    local e = function() return db().sword end
    Heading(p, "Lightning")
    SwitchRow(p, "Lightning ball", function() return e().ball end, function(v) e().ball = v end, "A crackling ball of lightning in the hole of the blade.")
    SwitchRow(p, "Lightning trail", function() return e().trail end, function(v) e().trail = v end, "A jagged bolt that follows the ball as you move.")
    ColourRow(p, "Colour", { get = e })
    Heading(p, "Position")
    SliderRow(p, "Right", -40, 80, 1, function() return e().right end, function(v) e().right = v end, Px, "How far right of the click point the grip sits.")
    SliderRow(p, "Down", -40, 80, 1, function() return e().down end, function(v) e().down = v end, Px, "How far below the click point the grip sits.")
    SliderRow(p, "Length", 24, 160, 2, function() return e().length end, function(v) e().length = v end, Px)
    SliderRow(p, "Angle", 0, 355, 5, function() return e().angle end, function(v) e().angle = v end,
        function(v) return v .. "°" end, "0° points the blade straight up. 45° points it past the fingertip.")
    SwitchRow(p, "Hide over units and objects", function() return e().hideOnTargets end, function(v) e().hideOnTargets = v end,
        "Hides the sword while the game shows its attack, loot or talk cursor.")
    NoteRow(p, "Puts a sword in your cursor's hand, with a ball of lightning in the blade. "
        .. "While it's on, your rings, trails and extras are switched off. Switch it off and they come back.", 64)
    NoteRow(p, "The defaults are set for a 32 x 32 cursor. If yours is bigger, type:\n|cffffffff/console cursorSizePreferred 0|r", 48)
end

-- buttons that play a part on your real cursor
local TRY = {
    gcd = { { "Preview GCD", function() ns.PreviewGCD() end, "Plays one GCD on your cursor. Keep the mouse over this window." },
            { "Preview a cast", function() ns.PreviewCast("cast") end, "Plays a two-second cast on your cursor, ending with the flash. Keep the mouse over this window." } },
    swing = { { "Preview", function() ns.PreviewSwing() end, "Plays two swings on your cursor with your current weapons. Keep the mouse over this window." } },
    power = { { "Preview", function() ns.PreviewPower() end, "Fills the arc and counts up five combo points on your cursor. Keep the mouse over this window." } },
    fireworks = { { "Preview", function() ns.Firework(1) end, "Sets off a burst on your cursor. Keep the mouse over this window." } },
}

------------------------------------------------------------------------
-- The bar across the top of each page
------------------------------------------------------------------------
local function ProfileMenu(anchor, w)
    local list = CreateFrame("Frame", nil, anchor)
    list:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
    list:SetWidth(w)
    list:SetFrameLevel(anchor:GetFrameLevel() + 60)
    list:EnableMouse(true)
    Fill(list, C.bg):SetAllPoints()
    Border(list, { C.accent[1], C.accent[2], C.accent[3], 0.5 })
    list:Hide()
    local rows = {}
    local function Row(i)
        if rows[i] then return rows[i] end
        local r = CreateFrame("Button", nil, list)
        r:SetHeight(22)
        r:SetPoint("TOPLEFT", 1, -1 - (i - 1) * 22); r:SetPoint("TOPRIGHT", -1, -1 - (i - 1) * 22)
        local hl = Fill(r, { 1, 0.95, 0.85, 0.08 }); hl:SetAllPoints(); hl:Hide()
        r.text = OneLine(Text(r, 12, C.text, "LEFT"))
        r.text:SetPoint("LEFT", 9, 0); r.text:SetPoint("RIGHT", -6, 0)
        r.text.lumenRaw = true
        r:SetScript("OnEnter", function() hl:Show() end)
        r:SetScript("OnLeave", function() hl:Hide() end)
        r:SetScript("OnClick", function()
            list:Hide()
            if r.name ~= ns.CurrentProfile() and ns.SetProfile(r.name) then
                Sound(true)
                Refresh()
                ns.Print("now using profile |cffffffff" .. r.name .. "|r")
            end
        end)
        rows[i] = r
        return r
    end
    local function Load()
        local names = ns.ProfileNames()
        for i, name in ipairs(names) do
            local r = Row(i)
            r.name = name
            r.text:SetText(name)
            r.text:SetTextColor(unpack(name == ns.CurrentProfile() and C.gold or C.text))
            r:Show()
        end
        for i = #names + 1, #rows do rows[i]:Hide() end
        list:SetHeight(#names * 22 + 2)
    end
    anchor:SetScript("OnClick", function()
        Sound(true)
        if list:IsShown() then list:Hide() else Load(); list:Show() end
    end)
    anchor:HookScript("OnHide", function() list:Hide() end)
    table.insert(refreshers, function() if list:IsShown() then Load() end end)
    return list
end

local function ProfileButton(parent, w)
    local b = FlatButton(parent, "", w, 24, function() end)
    b.label:ClearAllPoints()
    b.label:SetPoint("LEFT", 9, 0); b.label:SetPoint("RIGHT", -20, 0)
    b.label:SetJustifyH("LEFT")
    OneLine(b.label)
    b.label.lumenRaw, b.label.lumenFitW = true, nil
    local arrow = Text(b, 10, C.dim); arrow:SetPoint("RIGHT", -8, 0); arrow:SetText("v")
    b.menu = ProfileMenu(b, max(w, 150))
    Tooltip(b, "Current profile", "The settings this character uses. Every character on the same profile shares it.")
    table.insert(refreshers, function() b.label:SetText(ns.CurrentProfile()) end)
    return b
end

local function UndoButton(parent, w, h)
    local b = FlatButton(parent, "Undo", w, h, function() ns.UndoLast(); TourDid("bar") end)
    Tooltip(b, "Undo", "Goes back to how you had this profile before you picked, imported or rolled a look, or reset it.")
    table.insert(refreshers, function()
        local can = ns.CanUndo()
        b:SetEnabled(can); b:SetAlpha(can and 1 or 0.35)
    end)
    return b
end

-- has: a control the page already shows itself ("undo", "profile"), so the bar leaves it out
local function Bar(page, title, other, otherPage, otherTip, has)
    local fs = OneLine(Text(page, 18, C.text, "LEFT"))
    fs:SetPoint("LEFT", page, "TOPLEFT", LX, -25)
    fs:SetText(title)
    -- master switch
    local master = CreateFrame("Button", nil, page)
    master:SetSize(34, 24)
    master:SetPoint("TOPRIGHT", -20, -13)
    local show = Pill(master)
    show(db().enabled)
    master:SetScript("OnClick", function() local v = not db().enabled; db().enabled = v; Sound(v); Changed() end)
    Tooltip(master, "Enabled", "Master switch for everything Lumen draws.")
    table.insert(refreshers, function() show(db().enabled) end)
    page.master = master
    local lang = ns.LanguageButton(page)
    lang:SetSize(40, 24)
    lang:SetPoint("RIGHT", master, "LEFT", -12, 0)
    local prev, undo = lang, nil
    if has ~= "undo" then
        undo = UndoButton(page, 60, 24)
        undo:SetPoint("RIGHT", lang, "LEFT", -6, 0)
        page.undo, prev = undo, undo
    end
    if other then
        local b = FlatButton(page, other, 60, 24, function() ns.OpenTab(otherPage); TourDid("bar") end)
        b:SetPoint("RIGHT", prev, "LEFT", -6, 0)
        Tooltip(b, other, otherTip)
        page.other, prev = b, b
    end
    if has ~= "profile" then ProfileButton(page, 118):SetPoint("RIGHT", prev, "LEFT", -6, 0) end
    local function Layout()
        if undo then AutoWidth(undo, 50, 84) end
        if page.other then AutoWidth(page.other, 56, 96) end
        fs.lumenFitW = 170
        fs:SetText(title)
    end
    layouts[#layouts + 1] = Layout
    Layout()
end

------------------------------------------------------------------------
-- Page 1: the editor
------------------------------------------------------------------------
local function BuildEditor(page)
    Bar(page, "Your cursor", "Looks", "Looks", "Ready-made looks to start from, and yours to share.")
    local stage = BuildStage(page, true)
    page.stage = stage

    -- under the picture: a hint, or buttons to try the part on your cursor
    local strip = CreateFrame("Frame", nil, page)
    strip:SetSize(LW, 34)
    strip:SetPoint("TOPLEFT", stage, "BOTTOMLEFT")
    local hint = OneLine(Text(strip, 11, C.dim, "LEFT"))
    hint:SetPoint("LEFT")
    local tries = {}
    for i = 1, 2 do
        local b = FlatButton(strip, "Preview", 96, 22, function() end)
        b:SetPoint("RIGHT", -(i - 1) * 102, 0)
        b:SetScript("OnClick", function() Sound(true); if b.fn then b.fn() end end)
        b:HookScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(ns.Translate(self.title or ""), 1, 1, 1)
            GameTooltip:AddLine(ns.Translate(self.tip or ""), C.dim[1], C.dim[2], C.dim[3], true)
            GameTooltip:Show()
        end)
        b:HookScript("OnLeave", function() GameTooltip:Hide() end)
        tries[i] = b
    end
    local hintNow
    local function Hint()
        local over = stage.hot
        local text = over and PART[over].name
        if not text then
            text = "Click any part to edit it"
        end
        if text ~= hintNow then hintNow = text; hint:SetText(text) end
    end
    stage:HookScript("OnUpdate", Hint)

    -- the parts
    local parts = CreateFrame("Frame", nil, page)
    parts:SetSize(LW, 4 * 38 - 6)
    parts:SetPoint("TOPLEFT", strip, "BOTTOMLEFT")
    page.parts = parts
    page.chips = {}
    for i, part in ipairs(PARTS) do
        local chip = CreateFrame("Button", nil, parts)
        chip:SetSize(147, 32)
        chip:SetPoint("TOPLEFT", ((i - 1) % 2) * 153, -floor((i - 1) / 2) * 38)
        local bg = Fill(chip, C.card); bg:SetAllPoints()
        Border(chip)
        local dot = chip:CreateTexture(nil, "ARTWORK")
        dot:SetTexture(MEDIA .. "ui_knob"); dot:SetSize(8, 8); dot:SetPoint("LEFT", 9, 0)
        local name = OneLine(Text(chip, 12, C.text, "LEFT"))
        name:SetPoint("LEFT", 23, 0)
        name.lumenFitW = 82
        name:SetText(part.short or part.name)
        local pill = CreateFrame("Button", nil, chip)
        pill:SetSize(36, 30); pill:SetPoint("RIGHT", -8, 0)
        local show = Pill(pill)
        show(part.get())
        pill:SetScript("OnClick", function()
            local v = not part.get()
            part.set(v)
            Sound(v)
            ns.ApplySettings()
            SelectPart(part.key)
            TourDid("parts")
        end)
        chip:SetScript("OnClick", function() Sound(true); SelectPart(part.key); TourDid("parts") end)
        chip:SetScript("OnEnter", function() bg:SetColorTexture(unpack(C.cardHi)) end)
        chip:SetScript("OnLeave", function() bg:SetColorTexture(unpack(sel == part.key and C.cardHi or C.card)) end)
        Tooltip(chip, part.name, part.tip)
        table.insert(refreshers, function()
            local on, chosen = part.get(), sel == part.key
            show(on)
            name:SetTextColor(unpack((on or chosen) and C.text or C.dim))
            bg:SetColorTexture(unpack(chosen and C.cardHi or C.card))
            if chosen then chip:SetBorderColor(C.accent[1], C.accent[2], C.accent[3], 1) else chip:SetBorderColor(unpack(C.line)) end
        end)
        table.insert(tints, function()
            if not chip:IsVisible() then return end
            if part.get() then local r, g, b = part.colour(); dot:SetVertexColor(r, g, b, 1) else dot:SetVertexColor(1, 0.95, 0.85, 0.2) end
        end)
        page.chips[part.key] = { chip = chip, pill = pill }
    end

    -- the settings
    local title = OneLine(Text(page, 17, C.text, "LEFT"))
    title:SetPoint("LEFT", page, "TOPLEFT", RX, -TOP - 10)
    title.lumenFitW = 180
    local turnOn = FlatButton(page, "Turn on", 90, 22, function() PART[sel].set(true); Changed() end)
    turnOn:SetPoint("RIGHT", page, "TOPLEFT", RX + RW, -TOP - 10)
    page.turnOn = turnOn
    local right = CreateFrame("Frame", nil, page)              -- everything on the right, for the tour
    right:SetPoint("TOPLEFT", RX - 8, -TOP + 4); right:SetPoint("BOTTOMRIGHT", -10, 6)
    page.right = right
    local panels = {}
    function page.ShowPart(key)
        ClosePop()
        if not panels[key] then
            panels[key] = NewPanel(page, RX, -TOP - 26, RW)
            PANELS[key](panels[key])
        end
        for k, p in pairs(panels) do p.frame:SetShown(k == key) end
        title:SetText(PART[key].name)
        local try = TRY[key]
        for i, b in ipairs(tries) do
            local def = try and try[#try + 1 - i]
            b:SetShown(def and true or false)
            if def then
                b.label:SetText(def[1]); b.title, b.fn, b.tip = def[1], def[2], def[3]
                AutoWidth(b, #try == 2 and 147 or 80, #try == 2 and 147 or 130)
            end
        end
        tries[2]:ClearAllPoints(); tries[2]:SetPoint("RIGHT", tries[1], "LEFT", -6, 0)
        hint:SetShown(not (try and #try == 2))                 -- two buttons need the whole strip
        hint.lumenFitW = try and 165 or LW
        hintNow = nil
        Hint()
    end
    page.panels = panels
    layouts[#layouts + 1] = function() page.ShowPart(sel) end
    table.insert(refreshers, function()
        local on = PART[sel].get()
        turnOn:SetShown(not on)
        if panels[sel] then panels[sel].frame:SetAlpha(on and 1 or 0.5) end
    end)
    editors[#editors + 1] = page
    page.ShowPart(sel)
end

------------------------------------------------------------------------
-- Page 2: looks
------------------------------------------------------------------------
local function BuildLooks(page)
    Bar(page, "Looks", "Fine-tune", "Cursor", "Back to the editor, to change any part of it.", "undo")
    local stage = BuildStage(page, false)
    page.stage = stage
    local hint = OneLine(Text(page, 12, C.dim, "LEFT"))
    hint:SetPoint("LEFT", stage, "BOTTOMLEFT", 0, -17)
    hint.lumenFitW = LW
    local function Action(i, label, fn, tip)
        local b = FlatButton(page, label, 147, 30, fn)
        b:SetPoint("TOPLEFT", stage, "BOTTOMLEFT", ((i - 1) % 2) * 153, -34 - floor((i - 1) / 2) * 36)
        if tip then Tooltip(b, label, tip) end
        return b
    end
    Action(1, "Surprise me", function() ns.Surprise() end, "Rolls a random look. Press again for another. Undo brings your own look back.")
    local undo = UndoButton(page, 147, 30)
    undo:SetPoint("TOPLEFT", stage, "BOTTOMLEFT", 153, -34)
    page.undo = undo
    Action(3, "Share this look...", function() ns.ShowShare() end,
        "Copies your look as a short code to paste in a comment, on Discord or in a whisper. It holds how Lumen looks, not how it behaves.")
    Action(4, "Import a look...", function() ns.ShowImport() end,
        "Paste in a look someone shared. You see it on your cursor before you decide to keep it.")
    local about = Text(page, 11, C.dim, "LEFT")
    about:SetPoint("TOPLEFT", stage, "BOTTOMLEFT", 0, -112)
    about:SetWidth(LW)
    about.lumenFitH = 56
    about:SetText("A look changes your ring, trail, sonar and fireworks. Surprise me colours your timers to match, too. Your ring stays where you put it.")

    local function Gold(y, text)
        local fs = Text(page, 12, C.gold, "LEFT"); fs:SetPoint("TOPLEFT", page, "TOPLEFT", RX, y); fs:SetText(text)
    end
    local function Put(i)                                -- wear a ready-made look
        ns.ClearRolled()
        ns.ApplyPreset(i)
        Sound(true)
        Refresh()
        ns.Print("look applied: |cffffffff" .. ns.PRESETS[i].name .. "|r")
    end

    local function ClassCard()
        -- one card for the class looks: your own class's to begin with, and a dot for each of the others
        Gold(-TOP + 2, "Class looks")
        local how = OneLine(Text(page, 11, C.dim, "RIGHT")); how:SetPoint("TOPRIGHT", page, "TOPLEFT", RX + RW, -TOP + 1)
        how.lumenFitW = 170; how:SetText("click a colour to try it")
        local cc = CreateFrame("Button", nil, page)
        cc:SetSize(RW, 88)
        cc:SetPoint("TOPLEFT", page, "TOPLEFT", RX, -TOP - 17)
        local cbg = Fill(cc, C.card); cbg:SetAllPoints()
        Border(cc)
        local cwell = Fill(cc, C.well, "BORDER"); cwell:SetSize(74, 74); cwell:SetPoint("LEFT", 7, 0)
        local cicon = cc:CreateTexture(nil, "ARTWORK"); cicon:SetPoint("CENTER", cwell)
        local csub = cc:CreateTexture(nil, "OVERLAY"); csub:SetSize(22, 22); csub:SetPoint("BOTTOMRIGHT", cwell, "BOTTOMRIGHT", -2, 2)
        local cname = OneLine(Text(cc, 14, C.text, "LEFT")); cname:SetPoint("TOPLEFT", 91, -11); cname.lumenFitW = 110
        local yours = OneLine(Text(cc, 11, C.gold, "RIGHT")); yours:SetPoint("TOPRIGHT", -9, -12); yours.lumenFitW = 74; yours:SetText("Your class")
        local cline = OneLine(Text(cc, 11, C.dim, "LEFT")); cline:SetPoint("TOPLEFT", 91, -31); cline.lumenFitW = 180
        local picked                                       -- the one you clicked, or are wearing; until then, your own class's
        local function Shown() return picked or ns.MyClassLook() or ns.CLASS_LOOKS[1] end
        cc:SetScript("OnEnter", function() cbg:SetColorTexture(unpack(C.cardHi)) end)
        cc:SetScript("OnLeave", function() cbg:SetColorTexture(unpack(cc.on and C.cardHi or C.card)) end)
        cc:SetScript("OnClick", function() Put(Shown()) end)
        cc.dots = {}
        for n, i in ipairs(ns.CLASS_LOOKS) do
            local p = ns.PRESETS[i]
            local b = CreateFrame("Button", nil, cc)
            b:SetSize(20, 20)
            b:SetPoint("BOTTOMLEFT", 88 + (n - 1) * 21, 8)
            local ring = b:CreateTexture(nil, "BACKGROUND"); ring:SetTexture(MEDIA .. "ui_knob"); ring:SetAllPoints()
            local well = b:CreateTexture(nil, "BORDER"); well:SetTexture(MEDIA .. "ui_knob"); well:SetPoint("CENTER"); well:SetSize(17, 17)
            well:SetVertexColor(C.card[1], C.card[2], C.card[3], 1)
            local dot = b:CreateTexture(nil, "ARTWORK"); dot:SetTexture(MEDIA .. "ui_knob"); dot:SetPoint("CENTER"); dot:SetSize(13, 13)
            local mark = Fill(b, C.gold); mark:SetSize(11, 2); mark:SetPoint("TOP", b, "BOTTOM", 0, 1)      -- under your own class's
            local r, g, bb = ns.ClassDot(p.class); dot:SetVertexColor(r, g, bb, 1)
            b:SetScript("OnEnter", function() if Shown() ~= i then ring:SetVertexColor(1, 1, 1, 0.4) end end)
            b:SetScript("OnLeave", function() ring:SetVertexColor(1, 1, 1, Shown() == i and 1 or 0) end)
            b:SetScript("OnClick", function() picked = i; Put(i) end)
            Tooltip(b, p.name, p.desc)
            table.insert(refreshers, function() ring:SetVertexColor(1, 1, 1, Shown() == i and 1 or 0); mark:SetShown(ns.MyClassLook() == i) end)
            cc.dots[n] = b
        end
        page.classCard = cc
        table.insert(refreshers, function()
            local cur = ns.WearingLook()
            if cur and ns.PRESETS[cur].class then picked = cur end
            local shown = Shown()
            yours:SetShown(shown == ns.MyClassLook())
            local p = ns.PRESETS[shown]
            local style, trail = ns.RING_STYLES[p.ring.style], ns.TRAIL_STYLES[p.trail.style]
            local size = 56 * TexScale(style)
            cicon:SetTexture(MEDIA .. style.tex); cicon:SetSize(size, size); cicon:SetVertexColor(p.color[1], p.color[2], p.color[3], 1)
            csub:SetTexture(MEDIA .. trail.tex); csub:SetBlendMode(p.trail.additive and "ADD" or "BLEND")
            csub:SetVertexColor(p.trail.r, p.trail.g, p.trail.b, 1)
            cname:SetText(p.name); cline:SetText(p.desc)
            cc.on = cur == shown
            cbg:SetColorTexture(unpack(cc.on and C.cardHi or C.card))
            if cc.on then cc:SetBorderColor(C.accent[1], C.accent[2], C.accent[3], 1) else cc:SetBorderColor(unpack(C.line)) end
        end)
        local match = NewPanel(page, RX, -TOP - 110, RW)
        SwitchRow(match, "Match my class", ns.MatchingClass, function(v) ns.ClearRolled(); ns.SetMatchClass(v) end,
            "Gives each class its own look, starting with the one above. Change it however you like: Lumen remembers one for each class, "
            .. "on all your characters. Switch it off and your own look comes back.")
    end
    if ns.CLASS_LOOKS then ClassCard() end                 -- (not there yet if Lumen was updated without restarting the game)

    Gold(-TOP - 144, "More looks")
    local cw, ch, gap = (RW - 6) / 2, 45, 6
    local cards, n = {}, 0
    for i, p in ipairs(ns.PRESETS) do if not p.class then
        n = n + 1
        local b = CreateFrame("Button", nil, page)
        b:SetSize(cw, ch)
        b:SetPoint("TOPLEFT", page, "TOPLEFT", RX + ((n - 1) % 2) * (cw + gap), -TOP - 162 - floor((n - 1) / 2) * (ch + 4))
        local bg = Fill(b, C.card); bg:SetAllPoints()
        Border(b)
        local well = Fill(b, C.well, "ARTWORK"); well:SetSize(36, 36); well:SetPoint("LEFT", 7, 0)
        local icon = b:CreateTexture(nil, "OVERLAY")
        icon:SetTexture(MEDIA .. (p.icon or ns.RING_STYLES[p.ring.style].tex)); icon:SetSize(38, 38); icon:SetPoint("CENTER", well)
        local tex = p.trail.enabled and ns.TRAIL_STYLES[p.trail.style]
        local sub
        if tex then
            sub = b:CreateTexture(nil, "OVERLAY", nil, 1)
            sub:SetTexture(MEDIA .. tex.tex); sub:SetSize(12, 12); sub:SetPoint("BOTTOMRIGHT", well, "BOTTOMRIGHT", -1, 1)
            if p.trail.additive then sub:SetBlendMode("ADD") end
        end
        local name = Text(b, 12, C.text, "LEFT")
        name:SetPoint("LEFT", well, "RIGHT", 7, 0); name:SetWidth(cw - 53)
        name:SetText(p.name)
        table.insert(tints, function()
            if not b:IsVisible() then return end
            local r, g, bb = p.color[1], p.color[2], p.color[3]
            if p.rainbow then r, g, bb = ns.HSV(GetTime() * 0.15 + i * 0.1, 0.65, 1) end
            if ns.RING_STYLES[p.ring.style].fullColour then icon:SetVertexColor(1, 1, 1, 1) else icon:SetVertexColor(r, g, bb, 1) end
            if sub then
                if tex.fullColour then sub:SetVertexColor(1, 1, 1, 1)
                elseif p.trail.rainbow then sub:SetVertexColor(ns.HSV(GetTime() * 0.35, 0.6, 1))
                else sub:SetVertexColor(r, g, bb, 1) end
            end
        end)
        b:SetScript("OnEnter", function() bg:SetColorTexture(unpack(C.cardHi)) end)
        b:SetScript("OnLeave", function() bg:SetColorTexture(unpack(b.on and C.cardHi or C.card)) end)
        b:SetScript("OnClick", function() Put(i) end)
        Tooltip(b, p.name, p.desc or (ns.RING_STYLES[p.ring.style].name .. " ring  \194\183  " .. (tex and (tex.name .. " trail") or "no trail")))
        cards[i] = { b = b, bg = bg }
    end end
    page.cards = cards
    table.insert(refreshers, function()
        local rolled, cur = UI.RolledName(), ns.WearingLook()
        for i, c in pairs(cards) do
            c.b.on = (i == cur)
            c.bg:SetColorTexture(unpack(c.b.on and C.cardHi or C.card))
            if c.b.on then c.b:SetBorderColor(C.accent[1], C.accent[2], C.accent[3], 1) else c.b:SetBorderColor(unpack(C.line)) end
        end
        hint:SetText(cur and ns.PRESETS[cur].name or rolled and ("Rolled |cffffffff" .. rolled .. "|r") or "Your own look")
    end)
end

------------------------------------------------------------------------
-- Page 3: reactions. What Lumen does when you hover, hold a key or shake.
-- The picture acts out one of them at a time: whichever's picked underneath,
-- or whichever setting you last touched.
------------------------------------------------------------------------
local EFFECT = { ping = "Ping", light = "Light", lines = "Lines" }

local function BuildReactions(page)
    Bar(page, "Reactions")
    local h, k = function() return db().hover end, function() return db().keys end
    local chips, playing, playedAt = {}, "enemy", GetTime()
    local rx, want = ns.NewReaction(), {}

    local function Play(what)
        playing, playedAt = what, GetTime()
        for _, c in ipairs(chips) do c.Show_() end
    end

    -- half a second at rest, then the reaction, then rest again
    local CAPTION = { enemy = "Enemy", neutral = "Neutral", friend = "Friendly", object = "Object",
                      shift = "Shift", ctrl = "Ctrl", alt = "Alt", shake = "Shake to flare" }
    local function React(now, elapsed)
        local at = (now - playedAt) % CYCLE
        local on = at > 0.5 and at < 3.4
        local caption = CAPTION[playing]
        local grow, kind = false, nil
        for _, e in ipairs(ns.PING_EFFECTS) do want[e] = false end
        rx.shake = 0
        local effect = k()[playing]
        if playing == "shake" then
            if not db().general.shake then caption = caption .. "  \194\183  off" end
            if at > 0.5 and at < 1.6 then rx.shake = sin((at - 0.5) / 1.1 * pi) end
        elseif effect then                                 -- one of the keys
            if effect == "none" then
                caption = caption .. "  \194\183  off"
            else
                want[effect] = on
                caption = caption .. "  \194\183  " .. (EFFECT[effect] or effect)
                if not k().enabled then caption = caption .. "  \194\183  off" end
            end
        else
            grow, kind = on and h().grow, on and h().colour and playing or nil
            if not (h().grow or h().colour) then           -- all off: show what it would do
                grow, kind = on, on and playing or nil
                caption = caption .. "  \194\183  off"
            end
        end
        if not effect and not PART.ring.get() then caption = "Your ring is switched off" end
        ns.StepReaction(rx, h(), elapsed, grow, kind, want)
        return rx, caption
    end

    local stage = BuildStage(page, false, React)
    page.stage, page.Play = stage, Play

    -- under the picture: what to act out
    local function Label(y, text)
        local fs = OneLine(Text(page, 11, C.dim, "LEFT"))
        fs:SetPoint("TOPLEFT", stage, "BOTTOMLEFT", 0, y)
        fs.lumenFitW = LW
        fs:SetText(text)
    end
    page.chips = {}
    local function Chip(what, label, x, y, w, tip)
        local b = CreateFrame("Button", nil, page)
        b:SetSize(w, 28)
        b:SetPoint("TOPLEFT", stage, "BOTTOMLEFT", x, y)
        local bg = Fill(b, C.card); bg:SetAllPoints()
        Border(b)
        local fs = OneLine(Text(b, 12, C.text)); fs:SetPoint("CENTER"); fs.lumenFitW = w - 12
        fs:SetText(label)
        function b.Show_()
            local on = playing == what
            bg:SetColorTexture(unpack(on and C.cardHi or C.card))
            if on then b:SetBorderColor(C.accent[1], C.accent[2], C.accent[3], 1) else b:SetBorderColor(unpack(C.line)) end
        end
        b:SetScript("OnEnter", function() bg:SetColorTexture(unpack(C.cardHi)) end)
        b:SetScript("OnLeave", function() b.Show_() end)
        b:SetScript("OnClick", function() Sound(true); Play(what) end)
        Tooltip(b, label, tip)
        chips[#chips + 1] = b
        page.chips[what] = b
    end
    local SHOWS = "Shows it in the picture. Nothing changes on your cursor."
    Label(-12, "Show me hovering over")
    Chip("enemy", "Enemy", 0, -30, 147, SHOWS); Chip("neutral", "Neutral", 153, -30, 147, SHOWS)
    Chip("friend", "Friendly", 0, -64, 147, SHOWS); Chip("object", "Object", 153, -64, 147, SHOWS)
    Label(-106, "Show me holding")
    for i, def in ipairs(ns.PING_KEYS) do Chip(def[1], def[2], (i - 1) * 102, -124, 96, SHOWS) end

    -- the settings
    local p = NewPanel(page, RX, -TOP, RW)
    page.panel = p
    local growOn, colourOn = function() return h().grow end, function() return h().colour end
    local function Hover() if playing == "shake" or k()[playing] then Play("enemy") end end

    Heading(p, "Hovering")
    SwitchRow(p, "Grow over what you can click", growOn, function(v) h().grow = v; Hover() end,
        "Your ring swells a little over people, creatures and things like herbs, chests and mailboxes. Your timers grow with it. Nameplates and unit frames count too.")
    SliderRow(p, "Grow by", 10, 60, 5, function() return h().by end, function(v) h().by = v; Hover() end,
        function(v) return v .. "%" end, nil, growOn)
    SwitchRow(p, "Colour by who it is", colourOn, function(v) h().colour = v; Hover() end,
        "Your ring takes on a colour for enemies, neutral creatures and friends. Everything else about it stays as it is.")
    ColourDots(p, h, { { "e_", "Enemy", "enemy" }, { "n_", "Neutral", "neutral" }, { "f_", "Friendly", "friend" } }, Play, colourOn)
    SwitchRow(p, "Colour the trail too", function() return h().trail end, function(v) h().trail = v; Hover() end,
        "Off, only the ring changes colour.", colourOn)
    SwitchRow(p, "Also over buttons and bags", function() return h().ui end, function(v) h().ui = v end,
        "Grows over the game's own buttons as well. Off, your ring stays calm as you cross your action bars.", growOn)
    NoteRow(p, "The game is hiding who's who in combat, so the colours only show outside it.", 34,
        function() return h().colour and ns.hoverSeen.combat.locked > 0 and ns.hoverSeen.combat.ok == 0 end)

    Heading(p, "Holding a key")
    local keysOn = function() return k().enabled end
    SwitchRow(p, "Show my cursor", keysOn, function(v)
            k().enabled = v
            if not k()[playing] then Play("shift") end
        end, "Hold a key and Lumen shows you where your cursor is, for as long as you hold it. It works after Lumen has faded out, too.")
    local opts = {
        { "none", "Off" },
        { "ping", "Ping", tip = "Rings close in on your cursor." },
        { "light", "Light", tip = "A soft glow around your cursor. It brightens and never darkens the game." },
        { "lines", "Lines", tip = "Lines across the whole screen that meet at your cursor." },
    }
    for _, def in ipairs(ns.PING_KEYS) do
        local key = def[1]
        ChoiceRow(p, def[2], opts, function() return k()[key] end, function(v) k()[key] = v; Play(key) end, nil, keysOn)
    end
    SliderRow(p, "Hold for", 0, 1, 0.05, function() return k().hold end, function(v) k().hold = v end,
        function(v) return string.format("%.2fs", v) end, "How long you hold the key before anything shows, so your keybinds don't set it off.", keysOn)

    Heading(p, "Shaking")
    SwitchRow(p, "Shake to flare", function() return db().general.shake end, function(v) db().general.shake = v; Play("shake") end,
        "Wiggle the mouse quickly and the ring swells up so you can spot it instantly.")
    NoteRow(p, "Sonar and fireworks go off on a shake as well, when they're switched on.", 34)

    for _, c in ipairs(chips) do c.Show_() end
    page.Restart = function() playedAt = GetTime() end
end

------------------------------------------------------------------------
-- Page 4: behaviour
------------------------------------------------------------------------
local function BuildBehaviour(page)
    Bar(page, "Behaviour", nil, nil, nil, "profile")
    local g = function() return db().general end
    local L, R = NewPanel(page, LX, -TOP, 290), NewPanel(page, RX, -TOP, RW)

    Heading(L, "Profile")
    local line = CreateFrame("Frame", nil, L.frame); line:SetSize(L.w, 30)
    local dd = ProfileButton(line, 138); dd:SetPoint("LEFT")
    local new = FlatButton(line, "New...", 70, 24, function() UI.ShowNewProfile() end)
    new:SetPoint("LEFT", dd, "RIGHT", 6, 0)
    Tooltip(new, "New profile", "Save a new profile and switch this character to it. Start from a copy of this one or from defaults.")
    local armed = 0
    local del
    del = FlatButton(line, "Delete", 70, 24, function()
        local cur = ns.CurrentProfile()
        if cur == ns.DEFAULT_PROFILE then return end
        if GetTime() - armed < 3 then
            armed = 0
            ns.DeleteProfile(cur)
            Refresh()
            ns.Print("deleted profile |cffffffff" .. cur .. "|r, now using |cffffffff" .. ns.CurrentProfile() .. "|r")
        else
            armed = GetTime()
            del.label:SetText("Sure?"); del.label:SetTextColor(1, 0.45, 0.45)
            C_Timer.After(3, function()
                if GetTime() - armed >= 2.9 then del.label:SetText("Delete"); del.label:SetTextColor(unpack(C.text)) end
            end)
        end
    end)
    del:SetPoint("LEFT", new, "RIGHT", 6, 0)
    Tooltip(del, "Delete profile", "Click twice to delete this profile. Characters that used it go back to Default. Default can't be deleted.")
    table.insert(refreshers, function()
        del:SetAlpha(ns.CurrentProfile() == ns.DEFAULT_PROFILE and 0.35 or 1)
        del.label:SetText("Delete"); del.label:SetTextColor(unpack(C.text))
        armed = 0
    end)
    Add(L, line, 32)
    NoteRow(L, "Changes save straight away, for every character on this profile.", 36)

    Heading(L, "Visibility")
    SwitchRow(L, "Only in combat", function() return g().combatOnly end, function(v) g().combatOnly = v end, "Hide everything while you're out of combat.")
    SwitchRow(L, "Hide while turning camera", function() return g().hideMouselook end, function(v) g().hideMouselook = v end,
        "Hides the effect while you hold a mouse button to steer, when the real cursor is hidden too. Switch it off to keep your ring, and a glow of trail, on the spot where your cursor will come back.")
    -- one slider: off, then 1 to 15 seconds in half-second steps
    SliderRow(L, "Fade out when idle", 0, 29, 1,
        function() return g().fadeIdle and floor((max(1, min(15, g().idleDelay)) - 1) * 2 + 1.5) or 0 end,
        function(v) g().fadeIdle = v > 0; if v > 0 then g().idleDelay = 1 + (v - 1) * 0.5 end end,
        function(v) return v == 0 and "off" or string.format("%.1fs", 1 + (v - 1) * 0.5) end,
        "Fades away when the mouse sits still and pops back the moment you move it.")

    Heading(L, "Start again")
    local again = CreateFrame("Frame", nil, L.frame); again:SetSize(L.w, 30)
    local reset = FlatButton(again, "Reset to defaults", 150, 26, function()
        ns.ResetAll()
        ns.ClearRolled()
        Refresh()
        ns.Print("profile |cffffffff" .. ns.CurrentProfile() .. "|r reset to defaults")
    end)
    reset:SetPoint("LEFT")
    Tooltip(reset, "Reset to defaults", "Resets the current profile to Lumen's defaults. Every character using it is affected. Undo brings your settings back.")
    Add(L, again, 32)

    Heading(R, "Help")
    local help = CreateFrame("Frame", nil, R.frame); help:SetSize(R.w, 30)
    local tour = FlatButton(help, "Show me around", 137, 26, function() ns.StartTour() end); tour:SetPoint("LEFT")
    Tooltip(tour, "Show me around", "A short tour of the settings, in four steps.")
    local report = FlatButton(help, "Copy a report...", 137, 26, function() ns.ShowReport() end); report:SetPoint("RIGHT")
    Tooltip(report, "Copy a report", "Having a problem? This copies your Lumen settings, game version, screen, class, addon list and any Lumen errors, "
        .. "ready to paste into a bug report. No character or realm names.")
    Add(R, help, 32)
    Heading(R, "Backup")
    NoteRow(R, "Save your current look to Lumen's Settings.lua. It loads as the Default profile if saved settings are ever lost.", 46)
    local keep = CreateFrame("Frame", nil, R.frame); keep:SetSize(R.w, 30)
    local save = FlatButton(keep, "Save to file...", 137, 26, function() ns.ShowExport() end); save:SetPoint("LEFT")
    Add(R, keep, 32)
    Heading(R, "Commands")
    NoteRow(R, "|cffffffff/lumen|r  open these settings\n|cffffffff/lumen toggle|r  switch on / off\n|cffffffff/lumen undo|r, |cffffffff/lumen reset|r  undo, defaults\n"
        .. "|cffffffff/lumen gcd|r, |cffffffffswing|r or |cffffffffpower|r  edit that part\n|cffffffff/lumen reactions|r  hovering and key pings\n|cffffffff/lumen share|r, |cffffffff/lumen import|r  look codes\n"
        .. "|cffffffff/lumen surprise|r  roll a random look\n|cffffffff/lumen tour|r  show me around\n|cffffffff/lumen window|r  the standalone window\n"
        .. "|cffffffff/lumen report|r  copy a report for bug reports\n|cffffffff/lumen cursortest|r  sword cursor (test)", 186)

    local ver = Text(page, 10, C.dim, "RIGHT")
    ver:SetPoint("BOTTOMRIGHT", -20, 10)
    ver:SetText("v" .. ns.VERSION)
end

------------------------------------------------------------------------
-- The one-time message after updating, and the tour. Both sit on top of the
-- editor page they're about, so they go away with it.
------------------------------------------------------------------------
local STEPS = {
    { "This is your cursor", "Your setup, as it looks right now. Click any part of it to edit that part.",
      function(p) return p.stage, 0, p.stage, 0 end, "preview", { "TOPLEFT", RX, -TOP - 70 } },
    { "Every part has a switch", "Everything Lumen can draw is listed here. Pick one to edit it, or use its switch to turn it on or off.",
      function(p) return p.parts, 6, p.parts, 6 end, "parts", { "TOPLEFT", RX, -TOP - 330 } },
    { "Its settings are here", "They change to match the part you picked, and the picture updates as you go. Try a few, then press Next.",
      function(p) return p.right, 0, p.right, 0 end, nil, { "TOPLEFT", LX + 10, -TOP - 90 } },
    { "Looks and Undo", "Looks has ready-made styles to try. If you don't like one, Undo takes you back to what you had.",
      function(p) return p.other, 5, p.undo, 5 end, "bar", { "TOPLEFT", RX, -TOP - 40 } },
}

local function Shade(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:EnableMouse(true)                                 -- clicks outside the lit area do nothing
    Fill(f, { 0, 0, 0, 0.66 }):SetAllPoints()
    return f
end

local tourPage, tourStep
local function BuildTour(page)
    local t = CreateFrame("Frame", nil, page)
    t:SetAllPoints(page.cover or page)
    t:SetFrameLevel(page:GetFrameLevel() + 200)
    t:EnableMouse(false)
    local top, bottom, left, right = Shade(t), Shade(t), Shade(t), Shade(t)
    local edge = CreateFrame("Frame", nil, t)
    edge:EnableMouse(false)
    Border(edge, { C.gold[1], C.gold[2], C.gold[3], 0.9 })
    top:SetPoint("TOPLEFT", t); top:SetPoint("BOTTOMRIGHT", edge, "TOPRIGHT", W, 0)
    bottom:SetPoint("BOTTOMLEFT", t); bottom:SetPoint("TOPRIGHT", edge, "BOTTOMRIGHT", W, 0)
    left:SetPoint("TOPRIGHT", edge, "TOPLEFT"); left:SetPoint("BOTTOMLEFT", edge, "BOTTOMLEFT", -W, 0)
    right:SetPoint("TOPLEFT", edge, "TOPRIGHT"); right:SetPoint("BOTTOMRIGHT", edge, "BOTTOMRIGHT", W, 0)
    if t.SetClipsChildren then t:SetClipsChildren(true) end
    local box = CreateFrame("Frame", nil, t)
    box:SetSize(280, 148)
    box:SetFrameLevel(t:GetFrameLevel() + 10)
    box:EnableMouse(true)
    Fill(box, C.card):SetAllPoints()
    Border(box, { C.gold[1], C.gold[2], C.gold[3], 0.9 })
    local title = OneLine(Text(box, 15, C.text, "LEFT")); title:SetPoint("TOPLEFT", 16, -14); title.lumenFitW = 200
    local count = Text(box, 11, C.dim, "RIGHT"); count:SetPoint("TOPRIGHT", -16, -17)
    local body = Text(box, 12, C.dim, "LEFT"); body:SetPoint("TOPLEFT", 16, -38); body:SetWidth(248); body.lumenFitH = 62
    local nextB = FlatButton(box, "Next", 90, 26, function() ns.TourNext() end); nextB:SetPoint("BOTTOMRIGHT", -14, 12)
    local skip = FlatButton(box, "Skip", 90, 26, function() ns.EndTour() end); skip:SetPoint("RIGHT", nextB, "LEFT", -8, 0)
    function t.Show_(i)
        local s = STEPS[i]
        local a, padA, b, padB = s[3](page)
        edge:ClearAllPoints()
        edge:SetPoint("TOPLEFT", a, "TOPLEFT", -padA, padA)
        edge:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", padB, -padB)
        box:ClearAllPoints()
        box:SetPoint(s[5][1], page, "TOPLEFT", s[5][2], s[5][3])
        title:SetText(s[1]); body:SetText(s[2])
        count:SetText(i .. " / " .. #STEPS)
        nextB.label:SetText(i == #STEPS and "Done" or "Next")
        skip:SetShown(i < #STEPS)
        t:Show()
    end
    t.title, t.nextB, t.skip = title, nextB, skip
    t:SetScript("OnHide", function() if tourPage == page then ns.EndTour() end end)
    t:Hide()
    page.tour = t
    return t
end

function ns.EndTour()
    local p = tourPage
    tourPage, tourStep = nil, nil
    if p and p.tour then p.tour:Hide() end
end
function ns.TourNext()
    if not tourPage then return end
    if tourStep >= #STEPS then ns.EndTour() return end
    tourStep = tourStep + 1
    ClosePop()
    tourPage.tour.Show_(tourStep)
end
function ns.TourStep() return tourStep end
-- doing what a step shows moves it on
TourDid = function(what)
    if tourPage and STEPS[tourStep][4] == what then ns.TourNext() end
end

-- the editor on screen, or nil
local function VisibleEditor()
    for _, e in ipairs(editors) do if e:IsVisible() then return e end end
end
local function BeginTour(page)
    ns.EndTour()
    if page.welcome then page.welcome:Hide() end
    if not page.tour then BuildTour(page) end
    tourPage, tourStep = page, 1
    ClosePop()
    page.tour.Show_(1)
end
function ns.StartTour()
    if not ns.db then return end
    if not VisibleEditor() then ns.OpenTab("Cursor") end
    local page = VisibleEditor()
    if page then BeginTour(page) end
end

-- once per account, the first time the new screen opens, and only for people
-- who knew the old one
local function Welcome(page)
    if type(LumenDB.notices) ~= "table" then LumenDB.notices = {} end
    if LumenDB.notices.editor then return end
    LumenDB.notices.editor = true
    if ns.freshInstall then return end
    local f = page.welcome
    if not f then
        f = CreateFrame("Frame", nil, page)
        f:SetAllPoints(page.cover or page)
        f:SetFrameLevel(page:GetFrameLevel() + 200)
        f:EnableMouse(true)
        Fill(f, { 0, 0, 0, 0.7 }):SetAllPoints()
        local box = CreateFrame("Frame", nil, f)
        box:SetSize(400, 176); box:SetPoint("CENTER", 0, 20)
        Fill(box, C.card):SetAllPoints()
        Border(box, { C.gold[1], C.gold[2], C.gold[3], 0.9 })
        local title = OneLine(Text(box, 17, C.text, "LEFT")); title:SetPoint("TOPLEFT", 20, -18); title.lumenFitW = 360
        title:SetText("Lumen's settings have a new look")
        local body = Text(box, 12, C.dim, "LEFT"); body:SetPoint("TOPLEFT", 20, -46); body:SetWidth(360); body.lumenFitH = 74
        body:SetText("Everything about your cursor is now on one page, so you can see each change as you make it. Your own setup hasn't changed.")
        f.yes = FlatButton(box, "Show me around", 150, 28, function() f:Hide(); BeginTour(page) end)
        f.yes:SetPoint("BOTTOMRIGHT", -18, 16)
        f.no = FlatButton(box, "No thanks", 110, 28, function() f:Hide() end)
        f.no:SetPoint("RIGHT", f.yes, "LEFT", -8, 0)
        f:SetScript("OnHide", function(self) self:Hide() end)          -- closing the settings counts as no thanks
        page.welcome = f
    end
    f:Show()
end

------------------------------------------------------------------------
-- Where the pages live
------------------------------------------------------------------------
local PAGES = {
    { "Cursor", BuildEditor, "Your cursor" },
    { "Looks", BuildLooks, "Looks" },
    { "Reactions", BuildReactions, "Reactions" },
    { "Behaviour", BuildBehaviour, "Behaviour" },
}
if not ns.BuildPings then table.remove(PAGES, 3) end      -- updated without restarting: the game hasn't seen Reactions.lua yet
-- names from before 1.20, and the slash commands: the part they open
local ALIAS = { Overview = "ring", Ring = "ring", Trail = "trail", GCD = "gcd", Swing = "swing", Power = "power",
                Extras = "sonar", Sonar = "sonar", Fireworks = "fireworks", Sword = "sword" }

local function Opened(page, i)
    Refresh()
    UI.FitAll(); ns.Relayout()                          -- fonts can measure late the first time
    if i == 1 then selectedAt = GetTime(); Welcome(page) end
    if page.Restart then page.Restart() end
end

-- Lumen's own window: /lumen window, or /lumen in combat
local TITLE_H = 40
local function BuildWindow()
    UI.Built()
    local f = CreateFrame("Frame", "LumenOptions", UIParent)
    ns.window = f
    f:SetSize(W, TITLE_H + H)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()
    table.insert(UISpecialFrames, "LumenOptions")
    Fill(f, C.bg):SetAllPoints()
    Border(f, { 1, 0.93, 0.80, 0.2 })
    local head = Fill(f, C.card, "BACKGROUND", 1)
    head:SetPoint("TOPLEFT", 1, -1); head:SetPoint("TOPRIGHT", -1, -1); head:SetHeight(TITLE_H - 1)
    local title = Text(f, 15, C.gold); title:SetPoint("LEFT", f, "TOPLEFT", LX, -TITLE_H / 2); title:SetText("Lumen")
    local close = CreateFrame("Button", nil, f)
    close:SetSize(26, 26); close:SetPoint("RIGHT", f, "TOPRIGHT", -10, -TITLE_H / 2)
    local cx = Text(close, 17, C.dim); cx:SetPoint("CENTER", 0, 1); cx:SetText("x")
    close:SetScript("OnEnter", function() cx:SetTextColor(1, 1, 1) end)
    close:SetScript("OnLeave", function() cx:SetTextColor(unpack(C.dim)) end)
    close:SetScript("OnClick", function() f:Hide() end)

    local tabs, pages = {}, {}
    local function Select(i)
        for k, tb in ipairs(tabs) do
            tb.label:SetTextColor(unpack(k == i and C.text or C.dim))
            tb.bar:SetShown(k == i)
            if k ~= i then pages[k]:Hide() end
        end
        pages[i]:Show()
        f.tab = i
        if f:IsVisible() then Opened(pages[i], i) end
    end
    f.SelectTab, f.tabIndex, f.pages = Select, {}, pages
    for i, def in ipairs(PAGES) do
        f.tabIndex[def[1]] = i
        local tb = CreateFrame("Button", nil, f)
        tb:SetHeight(TITLE_H)
        tb.label = Text(tb, 13, C.dim); tb.label:SetPoint("CENTER"); tb.label:SetText(def[3])
        tb.bar = Fill(tb, C.gold, "OVERLAY"); tb.bar:SetHeight(2); tb.bar:SetPoint("BOTTOMLEFT", 8, 0); tb.bar:SetPoint("BOTTOMRIGHT", -8, 0)
        tb:SetScript("OnEnter", function() tb.label:SetTextColor(unpack(C.text)) end)
        tb:SetScript("OnLeave", function() if f.tab ~= i then tb.label:SetTextColor(unpack(C.dim)) end end)
        tb:SetScript("OnClick", function() Sound(true); Select(i) end)
        tabs[i] = tb
        local page = CreateFrame("Frame", nil, f)
        page:SetSize(W, H)
        page:SetPoint("TOPLEFT", 0, -TITLE_H)
        page:Hide()
        pages[i] = page
        def[2](page)
    end
    local function Layout()
        local x = 96
        for _, tb in ipairs(tabs) do
            tb:SetWidth((tb.label:GetStringWidth() or 60) + 28)
            tb:ClearAllPoints(); tb:SetPoint("TOPLEFT", x, 0)
            x = x + tb:GetWidth()
        end
    end
    layouts[#layouts + 1] = Layout
    Layout()

    f:SetScript("OnUpdate", function(self, elapsed)
        if self.fade and self.fade < 1 then
            self.fade = min(1, self.fade + elapsed * 7)
            self:SetAlpha(self.fade)
        end
        for _, fn in ipairs(tints) do fn() end
    end)
    f:SetScript("OnShow", function(self)
        self.fade = 0
        self:SetAlpha(0)
        Opened(pages[self.tab], self.tab)
        if PlaySound and SOUNDKIT and SOUNDKIT.IG_CHARACTER_INFO_OPEN then PlaySound(SOUNDKIT.IG_CHARACTER_INFO_OPEN) end
    end)
    f:SetScript("OnHide", function()
        if PlaySound and SOUNDKIT and SOUNDKIT.IG_CHARACTER_INFO_CLOSE then PlaySound(SOUNDKIT.IG_CHARACTER_INFO_CLOSE) end
    end)
    Select(1)
end

-- The game's Options > AddOns > Lumen. Each page is built the first time it's opened.
local categories = {}            -- page name -> settings category
local mainCategory
local function NewCanvas(i)
    local def = PAGES[i]
    local canvas = CreateFrame("Frame")
    canvas:Hide()
    canvas:SetScript("OnShow", function(self)
        if not self.page and ns.db then
            UI.Built()
            -- the Options window is see-through: back the page so name plates
            -- and the world don't show through the text
            Fill(self, { C.bg[1], C.bg[2], C.bg[3], 1 }):SetAllPoints()
            local page = CreateFrame("Frame", nil, self)
            page:SetSize(W, H)
            page:SetPoint("TOPLEFT")
            page.cover = self                           -- the message and tour shade the whole panel
            def[2](page)
            self.page = page
            local function Scale()                      -- shrink if the panel is smaller than the page, and centre it
                local w, h = self:GetWidth(), self:GetHeight()
                if w and h and w > 50 and h > 50 then
                    local s = min(1, w / W, h / H)
                    page:SetScale(s)
                    page:ClearAllPoints()
                    page:SetPoint("TOPLEFT", self, "TOPLEFT", max(0, (w / s - W) / 2), 0)
                end
            end
            self:HookScript("OnSizeChanged", Scale)
            Scale()
        end
        if self.page then Opened(self.page, i) end
    end)
    canvas:SetScript("OnUpdate", function() for _, fn in ipairs(tints) do fn() end end)
    -- the game calls these on its own buttons; Lumen saves as you go
    canvas.OnCommit = function() end
    canvas.OnDefault = function() end
    canvas.OnRefresh = function() Refresh() end
    return canvas
end

local legacyPanels                     -- older clients: Interface Options panels
local function RegisterLegacy()
    if legacyPanels then return true end
    if not InterfaceOptions_AddCategory then return false end
    legacyPanels = {}
    for i, def in ipairs(PAGES) do
        local panel = NewCanvas(i)
        panel.name = (i == 1) and "Lumen" or ns.Translate(def[3])
        if i > 1 then panel.parent = "Lumen" end
        panel.okay, panel.cancel, panel.default, panel.refresh = function() end, function() end, function() end, function() Refresh() end
        InterfaceOptions_AddCategory(panel)
        legacyPanels[def[1]] = panel
    end
    return true
end

local function RegisterSettings()
    if mainCategory then return true end
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then
        return RegisterLegacy()
    end
    local ok = pcall(function()
        local main = Settings.RegisterCanvasLayoutCategory(NewCanvas(1), "Lumen")
        categories[PAGES[1][1]] = main
        for i = 2, #PAGES do
            if Settings.RegisterCanvasLayoutSubcategory then
                categories[PAGES[i][1]] = Settings.RegisterCanvasLayoutSubcategory(main, NewCanvas(i), ns.Translate(PAGES[i][3]))
            end
        end
        Settings.RegisterAddOnCategory(main)
        mainCategory = main
    end)
    return ok and mainCategory ~= nil
end
ns.RegisterSettings = RegisterSettings
function ns.SettingsMode()
    if mainCategory then return "Options > AddOns" end
    if legacyPanels then return "Interface Options (older panel)" end
    return "Lumen's own window"
end

local function CategoryID(cat)
    if not cat then return nil end
    if cat.GetID then return cat:GetID() end
    return cat.ID
end

-- Open the game's settings on a Lumen page. Returns false if it can't (no
-- settings API, or in combat), so the caller can use the standalone window.
local function OpenSettings(name)
    if not RegisterSettings() then return false end
    if InCombatLockdown() then return false end
    if legacyPanels then
        local panel = legacyPanels[name or PAGES[1][1]] or legacyPanels[PAGES[1][1]]
        if not InterfaceOptionsFrame_OpenToCategory then return false end
        InterfaceOptionsFrame_OpenToCategory(panel)
        InterfaceOptionsFrame_OpenToCategory(panel)          -- the old panel needs asking twice
        return true
    end
    local cat = categories[name or PAGES[1][1]] or mainCategory
    local ok = pcall(Settings.OpenToCategory, CategoryID(cat))
    if ok and SettingsPanel and SettingsPanel.IsShown and not SettingsPanel:IsShown() then ok = false end
    if ok and cat ~= mainCategory and SettingsPanel and SettingsPanel.SelectCategory then
        pcall(SettingsPanel.SelectCategory, SettingsPanel, cat)      -- make sure the sub-page is the one showing
    end
    return ok
end

local function ShowWindow(name)
    if not ns.window then BuildWindow() end
    local i = name and ns.window.tabIndex[name]
    if i then ns.window.SelectTab(i) end
    ns.window:Show()
end

-- Open the settings on a page ("Looks") or a part of your cursor ("GCD")
function ns.OpenTab(name)
    if not ns.db then return end
    if ALIAS[name] then SelectPart(ALIAS[name]); name = "Cursor" end
    if ns.window and ns.window:IsShown() then ShowWindow(name) return end
    if not OpenSettings(name) then ShowWindow(name) end
end

-- /lumen: the AddOns settings (or the window, if that's what's open, or in combat)
function ns.ToggleOptions()
    if not ns.db then return end
    if ns.window and ns.window:IsShown() then ns.window:Hide() return end
    local open = (SettingsPanel and SettingsPanel:IsShown() and SettingsPanel)
        or (legacyPanels and InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() and InterfaceOptionsFrame)
    if open then
        if HideUIPanel then pcall(HideUIPanel, open) else open:Hide() end
        return
    end
    if not OpenSettings() then ShowWindow() end
end

-- the addon compartment button (## AddonCompartmentFunc in the TOC)
function Lumen_OpenOptions() ns.ToggleOptions() end

-- /lumen window: always the standalone window
function ns.ToggleWindow()
    if not ns.db then return end
    if not ns.window then BuildWindow() end
    ns.window:SetShown(not ns.window:IsShown())
end

local reg = CreateFrame("Frame")
reg:RegisterEvent("PLAYER_LOGIN")
reg:SetScript("OnEvent", function(self)
    RegisterSettings()
    self:UnregisterAllEvents()
end)
