-- Minimal WoW API mock for Lumen. Load with: dofile("test/mock.lua"); then LoadLumen()
ALL = {}
local function noop() end
MockMethods = {}
local function newObj(kind, parent)
    local o = { _kind = kind, _scripts = {}, _shown = true, _w = 0, _h = 0, _val = 0, _min = 0, _max = 1,
                _parent = parent, _level = 1, _strata = "MEDIUM", _events = {} }
    table.insert(ALL, o)
    return setmetatable(o, { __index = function(t, k)
        local f = MockMethods[k]
        if f then return f end
        if type(k) == "string" and k:match("^%u") then return noop end   -- unknown API methods do nothing
        return nil
    end })
end
local M = MockMethods
M.SetScript = function(s, n, f) s._scripts[n] = f end
M.GetScript = function(s, n) return s._scripts[n] end
M.HookScript = function(s, n, f)
    local old = s._scripts[n]
    s._scripts[n] = function(...) if old then old(...) end f(...) end
end
M.CreateTexture = function(s, name, layer) local t = newObj("Texture", s); t._layer = layer; if name then _G[name] = t; t._name = name end return t end
M.CreateFontString = function(s) return newObj("FontString", s) end
M.CreateLine = function(s) return newObj("Line", s) end
M.Show = function(s)
    local was = s._shown; s._shown = true
    if not was and s._scripts.OnShow and s:IsVisible() then s._scripts.OnShow(s) end
end
M.Hide = function(s)
    local was = s._shown; s._shown = false
    if was and s._scripts.OnHide then s._scripts.OnHide(s) end
end
M.SetShown = function(s, v) if v then s:Show() else s:Hide() end end
M.IsShown = function(s) return s._shown end
M.IsVisible = function(s)
    local o = s
    while o do
        if not o._shown then return false end
        o = rawget(o, "_parent")
    end
    return true
end
M.SetParent = function(s, p) s._parent = p end
M.GetObjectType = function(s) return s._kind end
M.GetName = function(s) return rawget(s, "_name") end
M.SetAlpha = function(s, a) s._alpha = a end
M.GetAlpha = function(s) return rawget(s, "_alpha") or 1 end
M.GetTexture = function(s) return rawget(s, "_tex") end
M.GetParent = function(s) return rawget(s, "_parent") end
M.SetSize = function(s, w, h) s._w, s._h = w, h; if s._scripts.OnSizeChanged then s._scripts.OnSizeChanged(s, w, h) end end
M.SetWidth = function(s, w) s._w = w end
M.SetHeight = function(s, h) s._h = h end
M.GetWidth = function(s) return s._w end
M.GetHeight = function(s) return s._h end
M.GetStringWidth = function() return 40 end
M.SetFrameLevel = function(s, l) s._level = l end
M.GetFrameLevel = function(s) return s._level end
M.SetFrameStrata = function(s, st) s._strata = st end
M.GetFrameStrata = function(s) return s._strata end
M.GetEffectiveScale = function() return 0.8 end
M.SetText = function(s, t) s._text = t end
M.GetText = function(s) return s._text end
M.SetMinMaxValues = function(s, a, b) s._min, s._max = a, b end
M.SetValue = function(s, v)
    if type(v) == "table" and BAR_TAKES_LOCKED then s._val = v; return end
    if s._kind == "StatusBar" then s._val = math.max(s._min, math.min(s._max, v)); return end
    if v < s._min - 1e-9 or v > s._max + 1e-9 then error("SetValue out of range " .. tostring(v)) end
    s._val = v; if s._scripts.OnValueChanged then s._scripts.OnValueChanged(s, v, true) end
end
M.GetValue = function(s) return s._val end
M.SetPoint = function(s, ...)
    local n = select("#", ...)
    for i = 1, n do if select(i, ...) == nil and i < n then error("nil anchor arg", 2) end end
end
M.SetVertexColor = function(s, r, g, b, a)
    for _, v in ipairs({ r, g, b }) do if type(v) ~= "number" or v ~= v then error("bad color " .. tostring(v), 2) end end
    if a ~= nil and (type(a) ~= "number" or a ~= a) then error("bad alpha", 2) end
    s._vc = { r, g, b, a }
end
M.SetTexture = function(s, p) if type(p) ~= "string" then error("bad texture path", 2) end s._tex = p end
M.SetBlendMode = function(s, m) s._blend = m end
M.SetFont = function(s, f, size) if type(size) ~= "number" then error("bad font size", 2) end end
M.RegisterEvent = function(s, e) s._events[e] = true end
M.RegisterUnitEvent = function(s, e) s._events[e] = true; return true end
M.UnregisterEvent = function(s, e) s._events[e] = nil end
M.UnregisterAllEvents = function(s) s._events = {} end
M.IsEventRegistered = function(s, e) return s._events[e] == true end
M.IsMouseOver = function() return false end
M.SetEnabled = function(s, v) s._disabled = not v end
M.SetChecked = nil

function CreateFrame(kind, name, parent)
    local f = newObj(kind, parent)
    if name then _G[name] = f; f._name = name end
    return f
end
UIParent = CreateFrame("Frame", "UIParent")
WorldFrame = CreateFrame("Frame", "WorldFrame")
UIParent._w, UIParent._h = 1920, 1080
GameTooltip = CreateFrame("GameTooltip")
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) CHAT = (CHAT or "") .. m .. "\n" end }
CURSOR_X, CURSOR_Y, NOW = 500, 400, 0
function GetCursorPosition() return CURSOR_X, CURSOR_Y end
function GetTime() return NOW end
MOUSELOOK = false
LEFT_DOWN = false
function IsMouseButtonDown(b) return b == "LeftButton" and LEFT_DOWN end
FOCUS = "world"
function GetMouseFoci() if FOCUS == "world" then return { WorldFrame } end return { FOCUS } end
function IsMouselooking() return MOUSELOOK end
IN_COMBAT = false
function InCombatLockdown() return IN_COMBAT end
function UnitName() return "Tester" end
function UnitGUID() return "Player-1" end
function UnitExists() return false end
function UnitAttackSpeed() return 1.8, nil end
function UnitRangedDamage() return 1.82 end
function IsCurrentSpell() return false end
function UnitClass() return "Hunter", "HUNTER", 3 end
RAID_CLASS_COLORS = { HUNTER = { r = 0.67, g = 0.83, b = 0.45 } }
C_CVar = { GetCVar = function() return "0" end }
function GetRealmName() return "Forever" end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a } end
UISpecialFrames = {}
TIMERS = {}
C_Timer = { After = function(d, fn) table.insert(TIMERS, fn) end }
function RunTimers() local t = TIMERS; TIMERS = {}; for _, fn in ipairs(t) do fn() end end
SlashCmdList = {}
GAME_ERRORS = {}
ERRH = function(msg) table.insert(GAME_ERRORS, msg) end
function geterrorhandler() return ERRH end
function seterrorhandler(f) ERRH = f end
function debugstack() return DEBUGSTACK or "" end
function GetPhysicalScreenSize() return 3440, 1440 end
GAME_LOCALE = "enUS"
function GetLocale() return GAME_LOCALE end
SOUNDKIT = {}
PlaySound = noop
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
C_AddOns = { GetAddOnMetadata = function() return "1.0.0" end }
C_Spell = {
    GetSpellCooldown = function() return { startTime = 0, duration = 0, isOnGCD = false } end,
    GetSpellName = function(id) return ({ [116] = "Frostbolt", [75] = "Auto Shot" })[id] end,
}

-- The game's settings panel (Options > AddOns)
SettingsPanel = CreateFrame("Frame", "SettingsPanel", UIParent)
SettingsPanel._shown = false
SettingsPanel._w, SettingsPanel._h = 920, 724
SettingsPanel._strata = "HIGH"
local canvasHolder = CreateFrame("Frame", nil, SettingsPanel)
canvasHolder._w, canvasHolder._h = 640, 560
SETTINGS = { cats = {}, addon = {}, opened = nil }
local nextID = 100
local function NewCat(frame, name, parent)
    nextID = nextID + 1
    local c = { ID = nextID, name = name, frame = frame, parent = parent }
    function c:GetID() return self.ID end
    SETTINGS.cats[nextID] = c
    frame:SetParent(canvasHolder)
    return c
end
function SettingsPanel:SelectCategory(cat)
    for _, c in pairs(SETTINGS.cats) do if c ~= cat and c.frame._shown then c.frame:Hide() end end
    cat.frame:SetSize(640, 560)
    cat.frame:Show()
    SETTINGS.opened = cat
end
Settings = {
    RegisterCanvasLayoutCategory = function(frame, name) return NewCat(frame, name) end,
    RegisterCanvasLayoutSubcategory = function(parent, frame, name) return NewCat(frame, name, parent) end,
    RegisterAddOnCategory = function(cat) table.insert(SETTINGS.addon, cat) end,
    OpenToCategory = function(id)
        local cat = SETTINGS.cats[id]
        if not cat then error("unknown category " .. tostring(id)) end
        SettingsPanel:Show()
        SettingsPanel:SelectCategory(cat)
    end,
}
function HideUIPanel(f) f:Hide() end

local FILES = { "Settings.lua", "Locale.lua", "Locale_deDE.lua", "Locale_esES.lua", "Locale_frFR.lua", "Core.lua", "Classes.lua", "Reactions.lua", "GCD.lua", "Cast.lua", "GCDTest.lua", "PowerTest.lua", "Swing.lua", "Power.lua",
                "Fireworks.lua", "Report.lua", "Share.lua", "Options.lua", "Editor.lua" }
function LoadLumen(dir)
    dir = dir or "Lumen/"
    NS = {}
    for _, file in ipairs(FILES) do assert(loadfile(dir .. file))("Lumen", NS) end
end
function Fire(event, ...)
    for _, o in ipairs(ALL) do
        if o._scripts.OnEvent and (o._events[event] or event == "ADDON_LOADED") then o._scripts.OnEvent(o, event, ...) end
    end
end
function Tick(n, dx, dy)
    for _ = 1, n do
        NOW = NOW + 0.016; CURSOR_X = CURSOR_X + (dx or 0); CURSOR_Y = CURSOR_Y + (dy or 0)
        LumenHost._scripts.OnUpdate(LumenHost, 0.016)
        for _, o in ipairs(ALL) do
            if o ~= LumenHost and o._scripts.OnUpdate and o:IsVisible() then o._scripts.OnUpdate(o, 0.016) end
        end
    end
end
function Find(kind, text)
    for _, o in ipairs(ALL) do
        if o._kind == "FontString" and rawget(o, "_text") == text and (kind == nil or (o._parent and o._parent:IsVisible())) then return o end
    end
end
function VisibleButtons(root)
    local out = {}
    for _, o in ipairs(ALL) do
        if o._kind == "Button" and o._scripts.OnClick and o:IsVisible() then
            local p = o
            while p and p ~= root do p = rawget(p, "_parent") end
            if p == root then out[#out + 1] = o end
        end
    end
    return out
end
