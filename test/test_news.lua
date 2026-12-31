-- the one-time message about the Reactions page
dofile("test/mock.lua")
local TODAY = { year = 2026, month = 11, day = 20, hour = 1, min = 1, sec = 1 }
function date() return TODAY end
local function LogIn() TIMERS = {}; LoadLumen(); Fire("ADDON_LOADED", "Lumen"); Fire("PLAYER_LOGIN"); RunTimers(); RunTimers() end
local TITLE = "Your ring can react now"
local function Up() return LumenNotice and LumenNotice:IsShown() and LumenNotice.title._text == TITLE end
local function Press(b) assert(b:IsVisible()); b._scripts.OnClick(b) end
local function Fresh(t) LumenNotice = nil; LumenDB = t; LumenCharDB = nil end
local function Old() Fresh({ profiles = { Default = { ring = { size = 50 } } }, notices = { editor = true, founders = true } }) end

-- new players never see it, not even next time
Fresh(nil); LogIn(); assert(not Up() and LumenDB.notices.reactions); LogIn(); assert(not Up(), "new player, second login")
-- people updating see it once; Close is remembered and changes nothing
Old(); LogIn(); assert(Up(), "shown after updating"); assert(LumenNotice.act.label._text == "Show me" and LumenNotice.ok.label._text == "Close" and not LumenNotice.act2:IsShown())
assert(not LumenDB.notices.reactions, "logging out with it open doesn't count")
local before = NS.ExportSettings(); Press(LumenNotice.ok); assert(not Up() and LumenDB.notices.reactions and NS.ExportSettings() == before)
assert(not SettingsPanel:IsShown()); LogIn(); assert(not Up(), "only once")
-- Show me goes to the page, and is remembered too
Old(); LogIn(); Press(LumenNotice.act); assert(LumenDB.notices.reactions and not Up())
assert(SettingsPanel:IsShown() and SETTINGS.opened.name == "Reactions", "opens the Reactions page"); SettingsPanel:Hide()
-- in combat it waits; pressing Show me in combat opens Lumen's own window instead
Old(); IN_COMBAT = true; LogIn(); assert(not Up(), "not mid-fight"); IN_COMBAT = false; Fire("PLAYER_REGEN_ENABLED"); RunTimers(); assert(Up(), "after the fight")
IN_COMBAT = true; Press(LumenNotice.act); assert(LumenOptions:IsVisible() and LumenOptions.tab == LumenOptions.tabIndex.Reactions); IN_COMBAT = false; LumenOptions:Hide()
-- already using it, on any profile: nothing to announce
Old(); LumenDB.profiles.Raid = { keys = { enabled = true } }; LogIn(); assert(not Up() and LumenDB.notices.reactions)
-- the Winter Veil offer comes first, and this waits for the next login
TODAY = { year = 2026, month = 12, day = 20, hour = 1, min = 1, sec = 1 }
Old(); LogIn(); assert(LumenNotice:IsShown() and LumenNotice.title._text == "Happy Winter Veil!"); LumenNotice:Hide(); assert(not LumenDB.notices.reactions)
LogIn(); assert(Up(), "next login"); Press(LumenNotice.ok)
-- and so does the question about your look when Winter Veil ends
Old(); LogIn(); Press(LumenNotice.act); NS.db.ring.size = 61
TODAY = { year = 2027, month = 1, day = 5, hour = 1, min = 1, sec = 1 }
LogIn(); assert(LumenNotice.title._text == "Winter Veil's over", LumenNotice.title._text); Press(LumenNotice.act); LogIn(); assert(Up())
Press(LumenNotice.ok); SlashCmdList.LUMEN("news"); assert(Up(), "/lumen news")
print("NEWS OK")
