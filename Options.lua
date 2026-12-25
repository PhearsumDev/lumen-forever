-- Lumen - Options.lua
-- What the settings screen is made of: colours, text, switches and sliders,
-- plus the dialogs (new profile, copy, import, notices, sword test).
-- The pages themselves are in Editor.lua.
local ADDON, ns = ...
local MEDIA = ns.MEDIA
local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local floor, max, min = math.floor, math.max, math.min

-- plain ivory, with the game's gold for headings, so the brightest colours on
-- the page are the ones on your cursor
local C = {
    bg      = { 0.070, 0.060, 0.047, 0.97 },
    well    = { 0.030, 0.032, 0.040, 1 },
    card    = { 0.114, 0.098, 0.078, 1 },
    cardHi  = { 0.175, 0.153, 0.122, 1 },
    line    = { 1, 0.93, 0.80, 0.13 },
    accent  = { 0.88, 0.84, 0.75, 1 },
    gold    = { 1.00, 0.82, 0.00, 1 },
    ink     = { 0.075, 0.063, 0.050, 1 },
    text    = { 0.94, 0.92, 0.87, 1 },
    dim     = { 0.64, 0.60, 0.54, 1 },
    off     = { 1, 0.95, 0.85, 0.16 },
}

local PALETTE = {
    { 0.55, 0.78, 1.00 }, { 0.30, 0.60, 1.00 }, { 0.72, 0.50, 1.00 }, { 0.55, 0.30, 0.90 },
    { 1.00, 0.55, 0.78 }, { 1.00, 0.25, 0.30 }, { 1.00, 0.55, 0.20 }, { 1.00, 0.86, 0.45 },
    { 0.45, 1.00, 0.25 }, { 0.60, 1.00, 0.70 }, { 0.30, 1.00, 0.85 }, { 1.00, 1.00, 1.00 },
}

local built = false              -- any copy of the pages exists
local refreshers, tints = {}, {}
local refreshing = false

local function db() return ns.db end

local function Refresh()
    if not built then return end
    refreshing = true
    for _, fn in ipairs(refreshers) do fn() end
    refreshing = false
end
ns.RefreshOptions = Refresh

local function Changed()
    ns.ApplySettings()
    Refresh()
end

local function Sound(on)
    if PlaySound and SOUNDKIT then
        local id = on and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF
        if id then PlaySound(id) end
    end
end

------------------------------------------------------------------------
-- Primitives
------------------------------------------------------------------------
-- Every piece of text Lumen shows goes through here, so it's translated as
-- it's set (Locale.lua). Each text remembers its English, so switching
-- language can put every text back up in the new one.
local localised = setmetatable({}, { __mode = "k" })

-- Text with a set amount of room (lumenFitW wide and/or lumenFitH tall) steps
-- its font down until it fits: translations often run longer than the English.
local FIT_MIN = 9
local function TooBig(fs)
    return (fs.lumenFitW and (fs:GetStringWidth() or 0) > fs.lumenFitW)
        or (fs.lumenFitH and (fs:GetStringHeight() or 0) > fs.lumenFitH)
end
local function Fit(fs)
    local size = fs.lumenSize
    if not (size and (fs.lumenFitW or fs.lumenFitH)) then return end
    if fs.lumenNow ~= size then fs:SetFont(FONT, size, "") end
    while size > FIT_MIN and TooBig(fs) do
        size = size - 1
        fs:SetFont(FONT, size, "")
    end
    fs.lumenNow = size
end
local function FitAll() for fs in pairs(localised) do Fit(fs) end end

local function Localise(fs)
    local raw = fs.SetText
    fs.SetText = function(self, s)
        self.lumenSrc = s
        -- lumenRaw: a name the player typed, never translated
        local out = not self.lumenRaw and ns.Translate and ns.Translate(s) or s
        if self.lumenUpper and type(out) == "string" then out = ns.Upper(out) end
        raw(self, out)
        Fit(self)
    end
    localised[fs] = true
    return fs
end

local function Text(parent, size, color, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size, "")
    fs.lumenSize, fs.lumenNow = size, size
    fs:SetTextColor(unpack(color))
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.7)
    if justify then fs:SetJustifyH(justify) end
    return Localise(fs)
end

-- keep a FontString on one line, ending in "..." if it doesn't fit
local function OneLine(fs)
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    if fs.SetMaxLines then fs:SetMaxLines(1) end
    return fs
end

local function Fill(parent, color, layer, sub)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
    t:SetColorTexture(unpack(color))
    return t
end

local function Border(f, color)
    local c = color or C.line
    local t = Fill(f, c, "BORDER"); t:SetPoint("TOPLEFT"); t:SetPoint("TOPRIGHT"); t:SetHeight(1)
    local b = Fill(f, c, "BORDER"); b:SetPoint("BOTTOMLEFT"); b:SetPoint("BOTTOMRIGHT"); b:SetHeight(1)
    local l = Fill(f, c, "BORDER"); l:SetPoint("TOPLEFT"); l:SetPoint("BOTTOMLEFT"); l:SetWidth(1)
    local r = Fill(f, c, "BORDER"); r:SetPoint("TOPRIGHT"); r:SetPoint("BOTTOMRIGHT"); r:SetWidth(1)
    local edges = { t, b, l, r }
    function f:SetBorderColor(cr, cg, cb, ca) for _, e in ipairs(edges) do e:SetColorTexture(cr, cg, cb, ca) end end
end

local function Gradient(tex, r1, g1, b1, r2, g2, b2)
    tex:SetColorTexture(1, 1, 1, 1)
    if CreateColor and pcall(tex.SetGradient, tex, "HORIZONTAL", CreateColor(r1, g1, b1, 1), CreateColor(r2, g2, b2, 1)) then
        return
    end
    if tex.SetGradientAlpha then tex:SetGradientAlpha("HORIZONTAL", r1, g1, b1, 1, r2, g2, b2, 1) end
end

local function Tooltip(owner, title, body)
    if not body then return end
    owner:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(ns.Translate(title), 1, 1, 1)
        GameTooltip:AddLine(ns.Translate(body), C.dim[1], C.dim[2], C.dim[3], true)
        GameTooltip:Show()
    end)
    owner:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

local FlatButton

-- The language switch in each page's header: a small button showing the
-- language (EN, DE...) that opens a menu.
function ns.LanguageButton(parent)
    local b = FlatButton(parent, "EN", 56, 22, function() end)
    local menu = CreateFrame("Frame", nil, parent)
    menu:SetFrameLevel(parent:GetFrameLevel() + 60)
    menu:SetSize(160, #ns.LANGUAGES * 24 + 8)
    menu:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -4)
    menu:EnableMouse(true)
    local bg = menu:CreateTexture(nil, "BACKGROUND"); bg:SetColorTexture(unpack(C.bg)); bg:SetAllPoints()
    local items = {}
    for i, lang in ipairs(ns.LANGUAGES) do
        local item = FlatButton(menu, lang.name, 152, 22, function()
            menu:Hide()
            ns.ApplyLanguage(lang.code)
        end)
        item:SetPoint("TOP", menu, "TOP", 0, -4 - (i - 1) * 24)
        items[i] = { b = item, code = lang.code }
    end
    menu:Hide()
    b:SetScript("OnClick", function()
        Sound(true)
        for _, it in ipairs(items) do
            local on = it.code == (ns.languageChoice or "auto")
            it.b.label:SetTextColor(unpack(on and C.accent or C.text))
        end
        menu:SetShown(not menu:IsShown())
    end)
    b:SetScript("OnHide", function() menu:Hide() end)
    Tooltip(b, "Language", "The language Lumen's settings are shown in. Game language follows your game client.")
    table.insert(refreshers, function() b.label:SetText(ns.LanguageShort()) end)
    return b
end

-- Switch language now: every text on show is put back up in the new one.
function ns.ApplyLanguage(choice)
    if type(LumenDB) == "table" then LumenDB.language = choice end
    ns.SetLanguage(choice)
    for fs in pairs(localised) do
        if fs.lumenSrc ~= nil then fs:SetText(fs.lumenSrc) end
    end
    Refresh()
    if ns.Relayout then ns.Relayout() end
    ns.Print("The page names in the game's Options list change after a /reload.")
end

function FlatButton(parent, label, w, h, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h or 26)
    local bg = Fill(b, C.card)
    bg:SetAllPoints()
    Border(b)
    local fs = Text(b, 12, C.text)
    fs:SetPoint("CENTER")
    fs.lumenFitW = w - (w < 80 and 6 or 12)
    fs:SetText(label)
    b.label = fs
    b:SetScript("OnEnter", function() bg:SetColorTexture(unpack(C.cardHi)); b:SetBorderColor(C.accent[1], C.accent[2], C.accent[3], 0.6) end)
    b:SetScript("OnLeave", function() bg:SetColorTexture(unpack(C.card)); b:SetBorderColor(unpack(C.line)) end)
    b:SetScript("OnClick", function() Sound(true); onClick() end)
    return b
end

------------------------------------------------------------------------
-- Column layout
------------------------------------------------------------------------
local W = 640                    -- how wide the pages and dialogs are

local function Place(col, f, h, gap)
    f:SetPoint("TOPLEFT", col.page, "TOPLEFT", col.x, col.y)
    col.y = col.y - h - (gap or 6)
end

local function Note(col, text, h)
    local fs = Text(col.page, 11, C.dim, "LEFT")
    fs:SetWidth(col.w)
    fs.lumenFitH = h or 30
    fs:SetText(text)
    fs:SetPoint("TOPLEFT", col.page, "TOPLEFT", col.x, col.y)
    col.y = col.y - (h or 30)
    return fs
end

------------------------------------------------------------------------
-- Widgets
------------------------------------------------------------------------
local function Toggle(col, label, get, set, tip, enabledFn)
    local row = CreateFrame("Button", nil, col.page)
    row:SetSize(col.w, 24)
    local hl = Fill(row, { 1, 1, 1, 0.035 }, "BACKGROUND")
    hl:SetPoint("TOPLEFT", -6, 0); hl:SetPoint("BOTTOMRIGHT", 6, 0); hl:Hide()

    local fs = Text(row, 12, C.text)
    fs:SetPoint("LEFT")
    fs.lumenFitW = col.w - 34 - 8
    fs:SetText(label)

    local pill = row:CreateTexture(nil, "ARTWORK")
    pill:SetTexture(MEDIA .. "ui_pill")
    pill:SetSize(34, 17)
    pill:SetPoint("RIGHT")
    local knob = row:CreateTexture(nil, "OVERLAY")
    knob:SetTexture(MEDIA .. "ui_knob")
    knob:SetSize(13, 13)

    local pos, targetPos = 0, 0
    local function Draw()
        knob:ClearAllPoints()
        knob:SetPoint("LEFT", pill, "LEFT", 2 + pos * 17, 0)
        pill:SetVertexColor(
            C.off[1] + (C.accent[1] - C.off[1]) * pos,
            C.off[2] + (C.accent[2] - C.off[2]) * pos,
            C.off[3] + (C.accent[3] - C.off[3]) * pos,
            C.off[4] + (0.9 - C.off[4]) * pos)
        local function Mix(i) return C.accent[i] + (C.ink[i] - C.accent[i]) * pos end      -- dark on ivory when it's on
        knob:SetVertexColor(Mix(1), Mix(2), Mix(3), 1)
    end
    local function Animate(self, elapsed)
        pos = pos + (targetPos - pos) * min(1, elapsed * 16)
        if math.abs(targetPos - pos) < 0.01 then pos = targetPos; self:SetScript("OnUpdate", nil) end
        Draw()
    end

    row:SetScript("OnEnter", function() hl:Show() end)
    row:SetScript("OnLeave", function() hl:Hide() end)
    row:SetScript("OnClick", function(self)
        local v = not get()
        set(v)
        Sound(v)
        Changed()
    end)
    Tooltip(row, label, tip)

    -- paint straight away: a page built while it's on screen (the game's Options
    -- window) would otherwise leave a switch that starts off unpainted
    pos = get() and 1 or 0; targetPos = pos; Draw()
    table.insert(refreshers, function()
        local want = get() and 1 or 0
        if not row:IsVisible() then pos = want; targetPos = want; Draw()
        elseif want ~= targetPos then targetPos = want; row:SetScript("OnUpdate", Animate)
        elseif pos == targetPos then Draw() end
        local en = not enabledFn or enabledFn()
        row:SetAlpha(en and 1 or 0.4)
    end)
    Place(col, row, 24, 4)
    return row
end

local function Slider(col, label, minv, maxv, step, get, set, fmt, tip, enabledFn)
    local row = CreateFrame("Frame", nil, col.page)
    row:SetSize(col.w, 36)

    local fs = Text(row, 12, C.text)
    fs:SetPoint("TOPLEFT")
    fs:SetText(label)
    local val = Text(row, 12, C.accent, "RIGHT")
    val:SetPoint("TOPRIGHT")

    local s = CreateFrame("Slider", nil, row)
    s:SetOrientation("HORIZONTAL")
    s:SetHeight(16)
    s:SetPoint("BOTTOMLEFT", 0, 0)
    s:SetPoint("BOTTOMRIGHT", 0, 0)
    s:SetMinMaxValues(minv, maxv)
    s:SetValueStep(step)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    s:EnableMouse(true)
    s:SetHitRectInsets(-4, -4, -6, -6)
    s:EnableMouseWheel(true)

    local track = s:CreateTexture(nil, "BACKGROUND")
    track:SetHeight(4)
    track:SetPoint("LEFT", 7, 0)
    track:SetPoint("RIGHT", -7, 0)
    track:SetColorTexture(1, 1, 1, 0.10)

    local thumb = s:CreateTexture(nil, "OVERLAY")
    thumb:SetTexture(MEDIA .. "ui_knob")
    thumb:SetSize(14, 14)
    s:SetThumbTexture(thumb)

    local glow = s:CreateTexture(nil, "ARTWORK", nil, 2)
    glow:SetTexture(MEDIA .. "ui_knob_glow")
    glow:SetSize(30, 30)
    glow:SetPoint("CENTER", thumb, "CENTER")
    glow:SetBlendMode("ADD")
    glow:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0)

    local fill = s:CreateTexture(nil, "ARTWORK")
    fill:SetHeight(4)
    fill:SetPoint("LEFT", track, "LEFT")
    fill:SetPoint("RIGHT", thumb, "CENTER")
    fill:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.85)

    local function Round(v) return floor(v / step + 0.5) * step end
    local function Show(v) val:SetText(fmt and fmt(v) or tostring(v)) end

    s:SetScript("OnValueChanged", function(self, v)
        v = Round(v)
        Show(v)
        if refreshing then return end
        if v ~= get() then set(v); Changed() end
    end)
    s:SetScript("OnMouseWheel", function(self, delta)
        self:SetValue(max(minv, min(maxv, Round(self:GetValue()) + delta * step)))
    end)
    s:SetScript("OnEnter", function() glow:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.35) end)
    s:SetScript("OnLeave", function() glow:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0) end)
    Tooltip(s, label, tip)

    row.slider, row.track, row.fill, row.thumb = s, track, fill, thumb
    table.insert(refreshers, function()
        local v = get()
        if not (s.IsDraggingThumb and s:IsDraggingThumb()) then s:SetValue(v) end
        Show(Round(v))
        local en = not enabledFn or enabledFn()
        row:SetAlpha(en and 1 or 0.4)
    end)
    Place(col, row, 36, 8)
    return row
end

-- Compact colour picker: "Ring" chip (match the ring) + palette swatches
local function ColorRow(col, tbl)
    local row = CreateFrame("Frame", nil, col.page)
    row:SetSize(col.w, 22)
    local chip = CreateFrame("Button", nil, row)
    chip:SetSize(44, 20)
    chip:SetPoint("LEFT")
    local cbg = Fill(chip, C.card); cbg:SetAllPoints()
    Border(chip)
    local ct = Text(chip, 11, C.text); ct:SetPoint("CENTER"); ct:SetText("Ring")
    chip:SetScript("OnClick", function() tbl().matchRing = true; Sound(true); Changed() end)
    Tooltip(chip, "Match ring", "Use the ring's colour, including rainbow.")
    local marks = {}
    for i, c in ipairs(PALETTE) do
        local b = CreateFrame("Button", nil, row)
        b:SetSize(18, 18)
        b:SetPoint("LEFT", chip, "RIGHT", 6 + (i - 1) * 19, 0)
        local sel = b:CreateTexture(nil, "BACKGROUND")
        sel:SetTexture(MEDIA .. "ui_knob"); sel:SetAllPoints(); sel:SetVertexColor(1, 1, 1, 0)
        local dot = b:CreateTexture(nil, "ARTWORK")
        dot:SetTexture(MEDIA .. "ui_knob"); dot:SetPoint("CENTER"); dot:SetSize(13, 13)
        dot:SetVertexColor(c[1], c[2], c[3], 1)
        b:SetScript("OnClick", function()
            local t = tbl()
            t.r, t.g, t.b, t.matchRing = c[1], c[2], c[3], false
            Sound(true)
            Changed()
        end)
        b:SetScript("OnEnter", function() if not b.on then sel:SetVertexColor(1, 1, 1, 0.35) end end)
        b:SetScript("OnLeave", function() if not b.on then sel:SetVertexColor(1, 1, 1, 0) end end)
        marks[i] = { b = b, sel = sel, c = c }
    end
    table.insert(refreshers, function()
        local t = tbl()
        if t.matchRing then
            chip:SetBorderColor(C.accent[1], C.accent[2], C.accent[3], 0.9)
            ct:SetTextColor(unpack(C.text))
        else
            chip:SetBorderColor(unpack(C.line))
            ct:SetTextColor(unpack(C.dim))
        end
        for _, m in ipairs(marks) do
            local on = not t.matchRing and math.abs(t.r - m.c[1]) < 0.01
                and math.abs(t.g - m.c[2]) < 0.01 and math.abs(t.b - m.c[3]) < 0.01
            m.b.on = on
            m.sel:SetVertexColor(1, 1, 1, on and 0.9 or 0)
        end
    end)
    Place(col, row, 22, 8)
end

------------------------------------------------------------------------
-- Looks: Surprise me and Undo
------------------------------------------------------------------------
-- Surprise me: the rolled look's name, kept while it's on, to name its share code
local rolled                    -- { name, profile }
function ns.ClearRolled() rolled = nil end
local function RolledName() return rolled and rolled.profile == ns.CurrentProfile() and rolled.name or nil end

function ns.Surprise()
    if not (ns.db and ns.SurpriseLook) then return end
    local change = ns.BeginChange()
    local look, name = ns.SurpriseLook()
    ns.WearRoll(look)
    ns.EndChange(change)
    rolled = { name = name, profile = ns.CurrentProfile() }
    Refresh()
    ns.Print("surprise: |cffffffff" .. name .. "|r")
end

-- the Undo buttons and /lumen undo
function ns.UndoLast()
    if not ns.db then return end
    if ns.Undo() then
        rolled = nil
        Refresh()
        ns.Print("undone, your previous setup is back.")
    else
        ns.Print("nothing to undo on this profile.")
    end
end

------------------------------------------------------------------------
-- Dialogs
------------------------------------------------------------------------
-- Dialogs (new profile, save to file) cover whichever settings view is open:
-- the game's AddOns settings or the standalone window.
local function ActiveRoot()
    if ns.window and ns.window:IsShown() then return ns.window end
    if SettingsPanel and SettingsPanel:IsShown() then return SettingsPanel end
    return UIParent
end
local function Cover(f, root, inset)
    f:SetParent(root)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", root, "TOPLEFT", inset or 0, -(inset or 0))
    f:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -(inset or 0), inset or 0)
    f:SetFrameStrata(root == UIParent and "DIALOG" or root:GetFrameStrata())
    f:SetFrameLevel(min(9000, root:GetFrameLevel() + 500))     -- above every page control
end

local newProfileFrame
local function ShowNewProfile()
    local f = newProfileFrame
    if not f then
        f = CreateFrame("Frame", nil, UIParent)
        f:EnableMouse(true)
        Fill(f, { 0, 0, 0, 0.55 }):SetAllPoints()
        local box = CreateFrame("Frame", nil, f)
        box:SetSize(380, 244)
        box:SetPoint("CENTER")
        Fill(box, C.bg):SetAllPoints()
        Border(box, { C.accent[1], C.accent[2], C.accent[3], 0.5 })

        local title = Text(box, 15, C.text); title:SetPoint("TOPLEFT", 20, -18); title:SetText("New profile")

        local ebBg = CreateFrame("Frame", nil, box)
        ebBg:SetSize(340, 28); ebBg:SetPoint("TOPLEFT", 20, -50)
        Fill(ebBg, { 0.02, 0.02, 0.03, 1 }):SetAllPoints(); Border(ebBg)
        local eb = CreateFrame("EditBox", nil, ebBg)
        eb:SetAllPoints(); eb:SetTextInsets(8, 8, 0, 0)
        eb:SetFont(FONT, 13, ""); eb:SetTextColor(unpack(C.text))
        eb:SetAutoFocus(false); eb:SetMaxLetters(32)
        f.eb = eb

        -- start from: a copy of the current profile, or defaults
        f.copy = true
        local copyBtn = FlatButton(box, "Copy current profile", 166, 24, function() f.copy = true; f.Update() end)
        copyBtn:SetPoint("TOPLEFT", 20, -90)
        local blankBtn = FlatButton(box, "Start from defaults", 166, 24, function() f.copy = false; f.Update() end)
        blankBtn:SetPoint("LEFT", copyBtn, "RIGHT", 8, 0)

        local hint = Text(box, 11, C.dim, "LEFT")
        hint:SetPoint("TOPLEFT", 20, -124); hint:SetWidth(340)
        local err = Text(box, 11, { 1, 0.45, 0.45, 1 }, "LEFT")
        err:SetPoint("TOPLEFT", 20, -160); err:SetWidth(340)
        f.err = err

        local function Create()
            local ok, why = ns.NewProfile(eb:GetText(), f.copy)
            if ok then
                f:Hide()
                Refresh()
                ns.Print("now using profile |cffffffff" .. ns.CurrentProfile() .. "|r")
            else
                err:SetText(why)
            end
        end
        local create = FlatButton(box, "Create", 110, 26, Create)
        create:SetPoint("BOTTOMRIGHT", -20, 18)
        local cancel = FlatButton(box, "Cancel", 110, 26, function() f:Hide() end)
        cancel:SetPoint("RIGHT", create, "LEFT", -8, 0)
        eb:SetScript("OnEnterPressed", Create)
        eb:SetScript("OnEscapePressed", function() f:Hide() end)
        eb:SetScript("OnTextChanged", function() err:SetText("") end)

        function f.Update()
            hint:SetText(f.copy and ("Starts as a copy of |cffffffff" .. ns.CurrentProfile() .. "|r.")
                or "Starts from Lumen's defaults.")
            copyBtn:SetBorderColor(unpack(f.copy and { C.accent[1], C.accent[2], C.accent[3], 0.9 } or C.line))
            blankBtn:SetBorderColor(unpack(f.copy and C.line or { C.accent[1], C.accent[2], C.accent[3], 0.9 }))
            copyBtn.label:SetTextColor(unpack(f.copy and C.text or C.dim))
            blankBtn.label:SetTextColor(unpack(f.copy and C.dim or C.text))
        end
        f:SetScript("OnHide", function() eb:ClearFocus() end)
        newProfileFrame = f
    end
    Cover(f, ActiveRoot())
    f.copy = true
    f.err:SetText("")
    f.eb:SetText("")
    f:Show()
    f.Update()
    f.eb:SetFocus()
end

local exportFrame
local function BuildExport()
    local f = CreateFrame("Frame", nil, UIParent)
    f:EnableMouse(true)
    Fill(f, C.bg):SetAllPoints()

    local title = Text(f, 14, C.text, "LEFT")
    title:SetPoint("TOPLEFT", 20, -16)
    local steps = Text(f, 12, C.dim, "LEFT")
    steps:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    steps:SetWidth(W - 60)
    f.title, f.steps = title, steps

    local box = CreateFrame("Frame", nil, f)
    box:SetPoint("TOPLEFT", steps, "BOTTOMLEFT", 0, -14)
    box:SetPoint("BOTTOMRIGHT", -20, 56)
    Fill(box, { 0.02, 0.02, 0.03, 1 }):SetAllPoints()
    Border(box)

    local eb = CreateFrame("EditBox", nil, box)
    eb:SetPoint("TOPLEFT", 10, -10)
    eb:SetPoint("BOTTOMRIGHT", -10, 10)
    eb:SetMultiLine(true)
    eb:SetAutoFocus(false)
    eb:SetFont(FONT, 11, "")
    eb:SetTextColor(0.80, 0.84, 0.95)
    eb:SetScript("OnEscapePressed", function() f:Hide() end)
    -- read-only: any typing puts the text straight back
    eb:SetScript("OnTextChanged", function(self, userInput)
        if userInput then self:SetText(f.text or ""); self:HighlightText() end
    end)
    eb:SetScript("OnMouseUp", function(self) self:HighlightText() end)
    f.eb = eb

    local done = FlatButton(f, "Done", 110, 26, function() f:Hide() end)
    done:SetPoint("BOTTOMRIGHT", -20, 18)
    local again = FlatButton(f, "Select all", 110, 26, function() eb:SetFocus(); eb:HighlightText() end)
    again:SetPoint("RIGHT", done, "LEFT", -8, 0)

    f:SetScript("OnHide", function() eb:ClearFocus() end)
    f:Hide()
    exportFrame = f
end

-- the copy box: a title, a few steps, and text that's selected ready to copy
local function ShowCopy(titleText, stepsText, text)
    if not exportFrame then BuildExport() end
    local root = ActiveRoot()
    Cover(exportFrame, root, root == UIParent and 0 or 6)
    if root == UIParent then exportFrame:SetSize(W, 420); exportFrame:ClearAllPoints(); exportFrame:SetPoint("CENTER") end
    exportFrame.title:SetText(titleText)
    exportFrame.steps:SetText(stepsText)
    exportFrame.text = text
    exportFrame:Show()
    exportFrame.eb:SetText(exportFrame.text)
    exportFrame.eb:SetFocus()
    exportFrame.eb:HighlightText()
end

function ns.ShowExport()
    if not ns.db then return end
    ShowCopy("Save to file",
        "1.  Press |cffffffffCtrl+C|r to copy the text below. It's already selected.\n"
        .. "2.  Open |cffffffffInterface\\AddOns\\Lumen\\Settings.lua|r in Notepad and paste over everything in it.\n"
        .. "3.  Save the file and fully restart the game (not /reload).",
        ns.ExportSettings())
end

-- Share this look: a code for the look in use, named after the profile
function ns.ShowShare()
    if not (ns.db and ns.EncodeLook) then return end
    local profile = ns.CurrentProfile()
    local name = profile == "Default" and "My look" or profile
    name = RolledName() or name
    local code = ns.EncodeLook(name)
    local long = #code > 255 and "\nThis one is too long for a whisper, so use a comment or Discord." or ""
    ShowCopy("Share this look",
        "1.  Press |cffffffffCtrl+C|r to copy the code below. It's already selected.\n"
        .. "2.  Paste it anywhere: a comment, Discord or a whisper. Whoever pastes it into "
        .. "|cffffffffLooks > Import a look|r gets your look.\n"
        .. "It's called |cffffffff" .. ns.CleanLookName(name) .. "|r. It holds how Lumen looks, "
        .. "not when it shows or which timers are on." .. long,
        code)
end

-- /lumen report: everything needed to reproduce a problem, ready to paste
function ns.ShowReport()
    if not (ns.db and ns.BuildReport) then return end
    ShowCopy("Copy a report",
        "1.  Press |cffffffffCtrl+C|r to copy the text below. It's already selected.\n"
        .. "2.  Paste it into a comment or message to the author.\n"
        .. "3.  |cffffffffSay what went wrong|r and what you were doing at the time. The report can't tell.\n"
        .. "It holds your Lumen settings, game version, screen, class, addon list and any Lumen errors. No character or realm names.",
        ns.BuildReport())
end

------------------------------------------------------------------------
-- A tiny live picture of your setup, for the import box
------------------------------------------------------------------------
local GREY = { 0.50, 0.52, 0.60 }
-- how big a ring style's texture is relative to the ring it shows
local function TexScale(style)
    if style.laurel then return 1 / 0.48 end
    if style.kind == "runes" or style.kind == "reticle" then return 1 / 0.8 end
    return 1 / ns.RING_FRACTION
end

-- ring, GCD ring and swing timer in their real colours and order
local function MiniBadge(parent, size)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    local glow = b:CreateTexture(nil, "BACKGROUND")
    glow:SetTexture(MEDIA .. "ring_halo"); glow:SetBlendMode("ADD"); glow:SetPoint("CENTER")
    local sw = b:CreateTexture(nil, "ARTWORK", nil, 1); sw:SetPoint("CENTER")
    local gc = b:CreateTexture(nil, "ARTWORK", nil, 2); gc:SetPoint("CENTER")
    local rg = b:CreateTexture(nil, "ARTWORK", nil, 3); rg:SetPoint("CENTER")
    table.insert(tints, function()
        if not b:IsVisible() then return end
        local D = db()
        if not D then return end
        local r, g, s = D.ring, D.gcd, D.swing
        local style = ns.RING_STYLES[r.style] or ns.RING_STYLES[1]
        local gcdOn = D.enabled and ((g.enabled and not (g.reticleTighten and style.kind == "reticle")) or D.cast.enabled)
        local swOn = D.enabled and s.enabled
        local gd, sd = ns.GCDDiameter(D), ns.SwingDiameter(D)
        local outer = math.max(r.size, gcdOn and gd or 0, swOn and sd or 0)
        local sc = (size - 4) / outer
        local cr, cg, cb = ns.RingColor()
        local ringOn = D.enabled and r.enabled
        local rs = r.size * sc * TexScale(style)
        rg:SetTexture(MEDIA .. (style.laurel and style.tex or (style.ringTex or style.tex)))
        rg:SetSize(rs, rs)
        if ringOn and style.fullColour then rg:SetVertexColor(1, 1, 1, 1)
        elseif ringOn then rg:SetVertexColor(cr, cg, cb, 1) else rg:SetVertexColor(GREY[1], GREY[2], GREY[3], 0.5) end
        glow:SetSize(rs * 1.3, rs * 1.3)
        glow:SetVertexColor(cr, cg, cb, ringOn and (0.35 + 0.15 * math.sin(GetTime() * 2)) or 0)
        if gcdOn then
            local gr, gg, gb
            if g.matchRing then gr, gg, gb = cr, cg, cb else gr, gg, gb = g.r, g.g, g.b end
            if ns.cast and ns.cast.active and D.cast.enabled then
                gr, gg, gb = ns.CastColour(D, ns.cast.kind == "channel" and "channel" or "cast")
            elseif not g.enabled then
                gr, gg, gb = ns.CastColour(D, "cast")
            end
            gc:SetTexture(MEDIA .. "ring_classic"); gc:SetSize(gd * sc / ns.RING_FRACTION, gd * sc / ns.RING_FRACTION)
            gc:SetVertexColor(gr, gg, gb, 0.95); gc:Show()
        else
            gc:Hide()
        end
        if swOn then
            local mr, mg, mb = ns.SwingColour(s, "m_")
            sw:SetTexture(MEDIA .. "ring_classic"); sw:SetSize(sd * sc / ns.RING_FRACTION, sd * sc / ns.RING_FRACTION)
            sw:SetVertexColor(mr, mg, mb, 0.95); sw:Show()
        else
            sw:Hide()
        end
    end)
    return b
end

------------------------------------------------------------------------
-- Import a look: try someone's look on your cursor before keeping it
------------------------------------------------------------------------
local importFrame
local function BuildImport()
    local f = CreateFrame("Frame", nil, UIParent)
    f:EnableMouse(true)
    Fill(f, C.bg):SetAllPoints()

    local title = Text(f, 14, C.text, "LEFT")
    title:SetPoint("TOPLEFT", 20, -16)
    title:SetText("Import a look")
    local steps = Text(f, 12, C.dim, "LEFT")
    steps:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    steps:SetWidth(W - 150)
    steps:SetText("Paste a look code below with |cffffffffCtrl+V|r. It goes straight onto your cursor "
        .. "so you can see it, and nothing is kept until you choose.")
    local badge = MiniBadge(f, 64)
    badge:SetPoint("TOPRIGHT", -24, -14)
    badge:EnableMouse(false)

    local box = CreateFrame("Frame", nil, f)
    box:SetPoint("TOPLEFT", steps, "BOTTOMLEFT", 0, -14)
    box:SetPoint("RIGHT", -20, 0)
    box:SetHeight(96)
    Fill(box, { 0.02, 0.02, 0.03, 1 }):SetAllPoints()
    Border(box)
    local eb = CreateFrame("EditBox", nil, box)
    eb:SetPoint("TOPLEFT", 10, -10)
    eb:SetPoint("BOTTOMRIGHT", -10, 10)
    eb:SetMultiLine(true)
    eb:SetAutoFocus(false)
    eb:SetFont(FONT, 11, "")
    eb:SetTextColor(0.80, 0.84, 0.95)
    eb:SetScript("OnEscapePressed", function() f:Hide() end)
    f.eb = eb

    local status = Text(f, 12, C.dim, "LEFT")
    status:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -12)
    status:SetWidth(W - 60)
    f.status = status

    local use, save, cancel
    local look, lookName, before
    local function Buttons(on)
        for _, b in ipairs({ use, save }) do
            b:SetEnabled(on); b:SetAlpha(on and 1 or 0.4)
        end
    end
    -- put back whatever was there before the preview
    local function Restore()
        if not before then return end
        ns.ApplyLook(before.look)
        if before.sword then ns.SetSword(true) end
        before = nil
        Refresh()
    end
    f.Restore = Restore

    local function Try(text)
        local got, name, skipped = ns.DecodeLook(text)
        if not got then
            Restore()
            look = nil
            status:SetText(text:match("%S") and ("|cffff8080" .. name .. "|r") or "")
            Buttons(false)
            return
        end
        if not before then
            before = { look = ns.CurrentLook(), sword = ns.db.sword.enabled, change = ns.BeginChange() }
        end
        look, lookName = got, name
        ns.ApplyLook(got)
        Refresh()
        local extra = (skipped and skipped > 0)
            and (" " .. skipped .. (skipped == 1 and " setting" or " settings") .. " Lumen didn't recognise were left out.") or ""
        status:SetText("|cffffffff" .. name .. "|r is on your cursor now. Keep it on this profile, or save it as a new one."
            .. extra)
        Buttons(true)
    end
    eb:SetScript("OnTextChanged", function(self, userInput) if userInput then Try(self:GetText() or "") end end)
    f.Try = Try

    cancel = FlatButton(f, "Cancel", 110, 26, function() f:Hide() end)
    cancel:SetPoint("BOTTOMRIGHT", -20, 18)
    save = FlatButton(f, "Save as new profile", 160, 26, function()
        if not look then return end
        local keep = look
        Restore()                                   -- this profile stays as it was
        local name, i = lookName, 2
        while LumenDB.profiles[name] do name = lookName .. " (" .. i .. ")"; i = i + 1 end
        local ok, why = ns.NewProfile(name, true)
        if not ok then status:SetText("|cffff8080" .. tostring(why) .. "|r") return end
        ns.ApplyLook(keep)
        look = nil
        f:Hide()
        Refresh()
        ns.Print("saved |cffffffff" .. lookName .. "|r as a new profile, |cffffffff" .. name .. "|r, and switched to it")
    end)
    save:SetPoint("RIGHT", cancel, "LEFT", -8, 0)
    use = FlatButton(f, "Use it", 110, 26, function()
        if not look then return end
        if before then ns.EndChange(before.change) end
        before, look, rolled = nil, nil, nil        -- keep it: nothing to put back
        f:Hide()
        Refresh()
        ns.Print("look applied: |cffffffff" .. lookName .. "|r")
    end)
    use:SetPoint("RIGHT", save, "LEFT", -8, 0)
    Buttons(false)

    f:SetScript("OnHide", function() eb:ClearFocus(); Restore() end)
    f:Hide()
    importFrame = f
end

function ns.ShowImport()
    if not (ns.db and ns.DecodeLook) then return end
    if not importFrame then BuildImport() end
    local root = ActiveRoot()
    Cover(importFrame, root, root == UIParent and 0 or 6)
    if root == UIParent then importFrame:SetSize(W, 330); importFrame:ClearAllPoints(); importFrame:SetPoint("CENTER") end
    importFrame.eb:SetText("")
    importFrame.status:SetText("")
    importFrame:Show()
    importFrame.eb:SetFocus()
end
ns.importFrame = function() return importFrame end

------------------------------------------------------------------------
-- Sword cursor test panel (/lumen cursortest)
------------------------------------------------------------------------
local testFrame
local CURSOR_SIZES = { ["-1"] = "auto", ["0"] = "32 x 32", ["1"] = "48 x 48", ["2"] = "64 x 64" }
local function CursorSizeSetting()
    local get = (C_CVar and C_CVar.GetCVar) or GetCVar
    local ok, v = pcall(get, "cursorSizePreferred")
    return ok and v and (CURSOR_SIZES[tostring(v)] or tostring(v)) or "unknown"
end

local function BuildCursorTest()
    built = true
    local f = CreateFrame("Frame", "LumenCursorTest", UIParent)
    f:SetSize(340, 590)
    f:SetPoint("RIGHT", UIParent, "RIGHT", -60, 0)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()
    table.insert(UISpecialFrames, "LumenCursorTest")
    Fill(f, C.bg):SetAllPoints()
    Border(f, { 1, 1, 1, 0.09 })

    local title = Text(f, 17, C.text)
    title:SetPoint("TOPLEFT", 20, -16)
    title:SetText("Sword cursor")
    local chip = Text(f, 10, C.accent)
    chip:SetPoint("LEFT", title, "RIGHT", 10, 0)
    chip:SetText("TEST")
    local sub = Text(f, 11, C.dim, "LEFT")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    sub:SetWidth(300)
    sub:SetText("Nudge the sword until its grip sits in your cursor's fist.")

    local close = CreateFrame("Button", nil, f)
    close:SetSize(24, 24)
    close:SetPoint("TOPRIGHT", -8, -10)
    local cx = Text(close, 16, C.dim); cx:SetPoint("CENTER", 0, 1); cx:SetText("x")
    close:SetScript("OnEnter", function() cx:SetTextColor(1, 1, 1) end)
    close:SetScript("OnLeave", function() cx:SetTextColor(unpack(C.dim)) end)
    close:SetScript("OnClick", function() f:Hide() end)

    local page = CreateFrame("Frame", nil, f)
    page:SetPoint("TOPLEFT", 0, -64)
    page:SetPoint("BOTTOMRIGHT", 0, 0)
    local col = { page = page, x = 20, y = -6, w = 300 }
    local sw = function() return db().sword end
    local px = function(v) return v .. " px" end

    Toggle(col, "Did someone say....?", function() return sw().enabled end, function(v) ns.SetSword(v) end,
        "Swaps your rings, trails and extras for the sword. Switch it off to get them back.")
    local back = FlatButton(page, "Blade back", 142, 24, function() sw().angle = 225; ns.SetSword(true); Changed() end)
    back:SetPoint("TOPLEFT", page, "TOPLEFT", col.x, col.y)
    Tooltip(back, "Blade back", "Blade laid back along the wrist. The pointing finger stays clear.")
    local fwd = FlatButton(page, "Blade forward", 142, 24, function() sw().angle = 45; ns.SetSword(true); Changed() end)
    fwd:SetPoint("LEFT", back, "RIGHT", 16, 0)
    Tooltip(fwd, "Blade forward", "Blade points past the fingertip. The click point is still the fingertip, not the blade tip.")
    col.y = col.y - 36

    Slider(col, "Right", -40, 80, 1, function() return sw().right end, function(v) sw().right = v end, px,
        "How far right of the click point the grip sits.")
    Slider(col, "Down", -40, 80, 1, function() return sw().down end, function(v) sw().down = v end, px,
        "How far below the click point the grip sits.")
    Slider(col, "Length", 24, 160, 2, function() return sw().length end, function(v) sw().length = v end, px)
    Slider(col, "Angle", 0, 355, 5, function() return sw().angle end, function(v) sw().angle = v end,
        function(v) return v .. "°" end, "0° points the blade straight up. Blade back is 225°, blade forward is 45°.")
    Toggle(col, "Hide over units and objects", function() return sw().hideOnTargets end, function(v) sw().hideOnTargets = v end,
        "Hides the sword while the game shows its attack, loot or talk cursor.")
    Toggle(col, "Lightning ball", function() return sw().ball end, function(v) sw().ball = v end,
        "A crackling ball of lightning in the hole of the blade.")
    Toggle(col, "Lightning trail", function() return sw().trail end, function(v) sw().trail = v end,
        "A jagged bolt that follows the ball as you move.")
    ColorRow(col, sw)

    local info = Note(col, "", 48)
    table.insert(refreshers, function()
        info:SetText("Your cursor size setting: |cffffffff" .. CursorSizeSetting() .. "|r. The fist moves if this changes. "
            .. "|cffffffff/console cursorSizePreferred 0|r forces 32 x 32.")
    end)
    local printBtn = FlatButton(page, "Print values to chat", 180, 26, function()
        local e = sw()
        ns.Print(("sword: right %d, down %d, length %d, angle %d, cursor size %s"):format(
            e.right, e.down, e.length, e.angle, CursorSizeSetting()))
    end)
    printBtn:SetPoint("TOPLEFT", page, "TOPLEFT", col.x, col.y)

    f:SetScript("OnShow", function() Refresh() end)
    testFrame = f
end

function ns.ToggleCursorTest()
    if not ns.db then return end
    if not testFrame then BuildCursorTest() end
    testFrame:SetShown(not testFrame:IsShown())
end

------------------------------------------------------------------------
-- Centre-screen notice (used for one-time "what's changed" messages)
------------------------------------------------------------------------
local notice
function ns.ShowNotice(title, body, actionLabel, onAction, onClose, action2Label, onAction2, closeLabel)
    local f = notice
    if not f then
        f = CreateFrame("Frame", "LumenNotice", UIParent)
        f:SetSize(400, 172)
        f:SetPoint("CENTER", 0, 120)
        f:SetFrameStrata("DIALOG")
        f:SetFrameLevel(50)
        f:SetToplevel(true)
        f:EnableMouse(true)
        f:SetMovable(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        table.insert(UISpecialFrames, "LumenNotice")
        Fill(f, C.bg):SetAllPoints()
        Border(f, { C.accent[1], C.accent[2], C.accent[3], 0.5 })

        local glow = f:CreateTexture(nil, "ARTWORK")
        glow:SetTexture(MEDIA .. "ring_halo"); glow:SetBlendMode("ADD")
        glow:SetSize(44, 44); glow:SetPoint("TOPLEFT", 12, -10)
        glow:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.6)
        local logo = f:CreateTexture(nil, "OVERLAY")
        logo:SetTexture(MEDIA .. "ring_soft")
        logo:SetSize(44, 44); logo:SetPoint("CENTER", glow)
        logo:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 1)

        f.title = Text(f, 16, C.text, "LEFT")
        f.title:SetPoint("TOPLEFT", 60, -18)
        local brand = Text(f, 10, C.accent, "LEFT")
        brand:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -3)
        brand:SetText("LUMEN")
        f.body = Text(f, 12, C.dim, "LEFT")
        f.body:SetPoint("TOPLEFT", 20, -70)
        f.body:SetWidth(360)

        f.ok = FlatButton(f, "Got it", 110, 26, function() f:Hide() end)
        f.ok:SetPoint("BOTTOMRIGHT", -18, 16)
        f.act = FlatButton(f, "", 110, 26, function()
            local fn = f.onAction
            f:Hide()
            if fn then fn() end
        end)
        f.act:SetPoint("RIGHT", f.ok, "LEFT", -8, 0)
        f.act2 = FlatButton(f, "", 110, 26, function()
            local fn = f.onAction2
            f:Hide()
            if fn then fn() end
        end)
        f.act2:SetPoint("RIGHT", f.act, "LEFT", -8, 0)

        f:SetScript("OnHide", function(self)
            local fn = self.onClose
            self.onClose = nil
            if fn then fn() end
        end)
        f:SetScript("OnUpdate", function(self, elapsed)
            if self.fade and self.fade < 1 then
                self.fade = min(1, self.fade + elapsed * 5)
                self:SetAlpha(self.fade)
            end
        end)
        f:Hide()
        notice = f
    end
    f.title:SetText(title)
    f.body:SetText(body)
    f.onAction, f.onClose, f.onAction2 = onAction, onClose, onAction2
    if actionLabel then f.act.label:SetText(actionLabel); f.act:Show() else f.act:Hide() end
    if action2Label then f.act2.label:SetText(action2Label); f.act2:Show() else f.act2:Hide() end
    f.ok.label:SetText(closeLabel or "Got it")
    f.fade = 0
    f:SetAlpha(0)
    f:Show()
    if PlaySound and SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPEN then PlaySound(SOUNDKIT.IG_MAINMENU_OPEN) end
end

------------------------------------------------------------------------
-- for Editor.lua
------------------------------------------------------------------------
ns.UI = {
    C = C, FONT = FONT, PALETTE = PALETTE, GREY = GREY,
    refreshers = refreshers, tints = tints,
    Built = function() built = true end,
    Refreshing = function() return refreshing end,
    Refresh = Refresh, Changed = Changed, Sound = Sound, FitAll = FitAll,
    Text = Text, OneLine = OneLine, Fill = Fill, Border = Border, Gradient = Gradient,
    Tooltip = Tooltip, FlatButton = FlatButton, TexScale = TexScale,
    ShowNewProfile = ShowNewProfile, RolledName = RolledName,
}
