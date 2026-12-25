dofile("test/mock.lua")
LoadLumen(); Fire("ADDON_LOADED", "Lumen"); Fire("PLAYER_LOGIN"); RunTimers(); RunTimers()
assert(NS.Language() == "enUS", "English client: English")
SlashCmdList.LUMEN(""); NS.OpenTab("Ring"); Tick(2)
assert(Find(true, "Dark outline"), "English to start")
-- the header button opens the menu, and picking French switches everything on show
local btn
for _, o in ipairs(ALL) do if o._kind == "Button" and o.label and o.label._text == "EN" and o:IsVisible() then btn = o end end
assert(btn, "language button in the header")
btn._scripts.OnClick(btn)
local fr
for _, o in ipairs(ALL) do if o._kind == "Button" and o.label and o.label._text == "Français" and o:IsVisible() then fr = o end end
assert(fr, "menu lists French")
fr._scripts.OnClick(fr)
assert(NS.Language() == "frFR" and LumenDB.language == "frFR", "switched and saved")
assert(Find(true, "Contour sombre") and not Find(true, "Dark outline"), "page re-translated in place")
assert(btn.label._text == "FR", "button shows FR")
-- headings in capitals, with accents
NS.OpenTab("Behaviour"); Tick(1)
assert(NS.Upper("Visibilité") == "VISIBILITÉ" and Find(true, "Visibilité"), "accented capitals")
-- other pages built later come up in French too
NS.OpenTab("Power"); Tick(1)
assert(Find(true, "Inclure le mana"), "new pages in French")
-- back to the game's language (English here)
NS.ApplyLanguage("auto")
assert(NS.Language() == "enUS" and Find(true, "Include mana"), "back to English")
-- a German client starts in German; the choice is remembered across sessions
GAME_LOCALE = "deDE"; LumenDB.language = nil
LoadLumen(); Fire("ADDON_LOADED", "Lumen"); Fire("PLAYER_LOGIN"); RunTimers()
assert(NS.Language() == "deDE", "German client")
LumenDB.language = "esES"
LoadLumen(); Fire("ADDON_LOADED", "Lumen"); Fire("PLAYER_LOGIN"); RunTimers()
assert(NS.Language() == "esES", "chosen language remembered")
-- the bug report and look codes stay English
assert(NS.BuildReport():find("Lumen report", 1, true) and NS.BuildReport():find("Settings open in", 1, true), "report in English")
GAME_LOCALE = "enUS"
print("LANGUAGE OK")
