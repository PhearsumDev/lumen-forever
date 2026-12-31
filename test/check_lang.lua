-- show every page in one language and list anything that still looks English
LANG = LANG or "deDE"
SHOWN = {}
dofile("test/mock.lua")
GAME_LOCALE = LANG
MockMethods.SetText = function(s, t) s._text = t; if type(t) == "string" then SHOWN[t] = true end end
local tips = {}
GameTooltip.SetText = function(_, t) tips[#tips + 1] = t end
GameTooltip.AddLine = function(_, t) tips[#tips + 1] = t end
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) tips[#tips + 1] = m end }
LoadLumen(); Fire("ADDON_LOADED", "Lumen"); Fire("PLAYER_LOGIN"); RunTimers(); RunTimers()
assert(NS.Language() == LANG, "follows the game language: " .. NS.Language())
SlashCmdList.LUMEN("")
for _, name in ipairs({ "Overview", "Looks", "Ring", "Trail", "GCD", "Swing", "Power", "Extras", "Sword", "Reactions", "Behaviour" }) do NS.OpenTab(name); Tick(2) end
SlashCmdList.LUMEN("window"); Tick(2)
for _, o in ipairs(ALL) do local f = o._scripts and o._scripts.OnEnter; if f then pcall(f, o) end end
for _, cmd in ipairs({ "help", "thanks", "news", "winter", "share", "import", "toggle", "toggle", "surprise" }) do pcall(SlashCmdList.LUMEN, cmd); Tick(1) end
NS.ShowExport()
for _, t in ipairs(tips) do SHOWN[t] = true end
local EN = { " the ", " your ", " and ", " with ", " to ", "Press ", " is ", " off", "Show ", "Hide ", " ring", " trail" }
local odd = {}
for s in pairs(SHOWN) do
    if not s:find("^LumenSettings") and not s:find("^%-%- Lumen") and not s:find("^!LUMEN") then
        for _, w in ipairs(EN) do
            if s:find(w, 1, true) then odd[#odd + 1] = s; break end
        end
    end
end
table.sort(odd)
for _, s in ipairs(odd) do print("  EN? " .. s:gsub("\n", " / ")) end
UNTRANSLATED = #odd
print(LANG, #odd, "possibly untranslated")
