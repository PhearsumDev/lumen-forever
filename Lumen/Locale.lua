-- Lumen - Locale.lua
-- Translations. Lumen is written in English, and every piece of text is
-- translated as it's shown: the English is the key, and anything without a
-- translation simply stays in English. Locale_deDE.lua, Locale_esES.lua and
-- Locale_frFR.lua fill in the tables.
--
-- The language follows the game client unless it's chosen in Lumen's header
-- (LumenDB.language). The bug report, settings export and look codes always
-- stay in English.
local ADDON, ns = ...

ns.LANGUAGES = {                       -- in the order the menu lists them
    { code = "auto", name = "Game language" },
    { code = "enUS", name = "English" },
    { code = "deDE", name = "Deutsch" },
    { code = "esES", name = "Espa\195\177ol" },
    { code = "frFR", name = "Fran\195\167ais" },
}
local SHORT = { enUS = "EN", deDE = "DE", esES = "ES", frFR = "FR" }

local T, P = {}, {}                    -- exact strings, and patterns for text with names or numbers in it
ns.TRANSLATIONS, ns.TRANSLATION_PATTERNS = T, P
for _, code in ipairs({ "deDE", "esES", "frFR" }) do T[code], P[code] = {}, {} end

local current = "enUS"

function ns.GameLanguage()
    local l = type(GetLocale) == "function" and GetLocale() or "enUS"
    if l == "esMX" then l = "esES" end
    return T[l] and l or "enUS"
end

-- choice: "auto" (follow the game), or a language code
function ns.SetLanguage(choice)
    if choice == "auto" or not choice then current = ns.GameLanguage()
    elseif choice == "enUS" or T[choice] then current = choice
    else current = ns.GameLanguage() end
    ns.languageChoice = choice or "auto"
end
function ns.Language() return current end
function ns.LanguageShort() return SHORT[current] or "EN" end

-- Capitals that also work for accented letters (string.upper only does A-Z).
local ACCENTS = {
    ["\195\164"] = "\195\132", ["\195\182"] = "\195\150", ["\195\188"] = "\195\156",          -- ä ö ü
    ["\195\169"] = "\195\137", ["\195\168"] = "\195\136", ["\195\170"] = "\195\138",          -- é è ê
    ["\195\171"] = "\195\139", ["\195\160"] = "\195\128", ["\195\162"] = "\195\130",          -- ë à â
    ["\195\167"] = "\195\135", ["\195\177"] = "\195\145", ["\195\161"] = "\195\129",          -- ç ñ á
    ["\195\173"] = "\195\141", ["\195\179"] = "\195\147", ["\195\186"] = "\195\154",          -- í ó ú
    ["\195\174"] = "\195\142", ["\195\180"] = "\195\148", ["\195\187"] = "\195\155",          -- î ô û
    ["\195\175"] = "\195\143", ["\195\185"] = "\195\153", ["\197\147"] = "\197\146",          -- ï ù œ
}
function ns.Upper(s)
    s = s:upper()
    return (s:gsub("[\195\197][\128-\191]", ACCENTS))
end

local function Lookup(t, s)
    local hit = t[s]
    if hit then return hit end
    -- text that's lightly dressed: surrounding spaces kept
    local lead, core, trail = s:match("^(%s*)(.-)(%s*)$")
    if core ~= s and t[core] then return lead .. t[core] .. trail end
end

local function Translate(s, depth)
    if current == "enUS" or type(s) ~= "string" or s == "" then return s end
    local t = T[current]
    local hit = Lookup(t, s)
    if hit then return hit end
    -- names and numbers inside the text
    for _, p in ipairs(P[current]) do
        if s:find(p[1]) then
            local out = s:gsub(p[1], p[2])
            return out
        end
    end
    -- summaries built from parts: "Soft Glow · 46 px", "Sonar · off"
    if (depth or 0) < 1 and s:find("\194\183") then
        return (s:gsub("[^\194\183]+", function(part) return Translate(part, 1) end))
    end
    return s
end
ns.Translate = function(s) return Translate(s, 0) end

-- for patterns: translate a captured name or list ("trail, GCD ring")
function ns.TranslateList(s)
    return (s:gsub("[^,]+", function(part) return Translate(part, 1) end))
end
