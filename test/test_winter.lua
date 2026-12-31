dofile("test/mock.lua")
DATE = { year = 2026, month = 12, day = 20, hour = 12, min = 0, sec = 0 }
function date() return DATE end
function time() return 0 end
local function Login()
    LoadLumen(); Fire("ADDON_LOADED", "Lumen"); Fire("PLAYER_LOGIN"); RunTimers(); RunTimers()
    return NS.db
end
local DB = Login()
local Y = NS.WinterVeilYear
assert(Y({ year = 2026, month = 12, day = 15 }) == nil and Y({ year = 2026, month = 12, day = 16 }) == 2026)
assert(Y({ year = 2027, month = 1, day = 2 }) == 2026 and Y({ year = 2027, month = 1, day = 3 }) == nil, "dates")
assert(#NS.PRESETS == 23 and NS.PRESETS[13].name == "Candy Cane" and NS.PRESETS[14].name == "Fairy Lights", "looks")
local notice = LumenNotice
assert(notice and notice:IsShown() and notice.title._text == "Happy Winter Veil!", "greeting")
assert(notice.act.label._text == "Candy Cane" and notice.act2.label._text == "Fairy Lights" and notice.ok.label._text == "No thanks")
DB.ring.size, DB.ring.style = 70, 3
notice.act2._scripts.OnClick(notice.act2)
assert(DB.ring.style == 12 and DB.trail.style == 9 and DB.trail.rainbow, "wearing Fairy Lights")
Tick(3, 1, 0)
local tw = 0
for _, o in ipairs(ALL) do if o._tex and o._tex:find("ring_lights_") and o._shown and rawget(o, "_parent") == LumenHost then tw = tw + 1 end end
assert(tw == 2, "twinkle layers")
notice:Hide()
DB = Login()
assert(not LumenNotice:IsShown() and DB.ring.style == 12, "asked once a year")
DATE = { year = 2027, month = 1, day = 5 }
CHAT = ""
DB = Login()
assert(DB.ring.style == 3 and DB.ring.size == 70 and CHAT:find("Winter Veil's over"), "own look back")
DATE = { year = 2027, month = 12, day = 18 }
DB = Login()
LumenNotice.act._scripts.OnClick(LumenNotice.act)
assert(DB.ring.style == 11 and DB.trail.style == 10, "Candy Cane with snow")
DB.ring.size = 90
DATE = { year = 2028, month = 1, day = 10 }
DB = Login()
assert(DB.ring.style == 11 and DB.ring.size == 90, "an adjusted festive look isn't thrown away")
assert(LumenNotice:IsShown() and LumenNotice.title._text == "Winter Veil's over", "asks instead")
assert(LumenNotice.act.label._text == "Put mine back" and LumenNotice.ok.label._text == "Keep this one" and not LumenNotice.act2:IsShown())
LumenNotice.act._scripts.OnClick(LumenNotice.act)
assert(DB.ring.style == 3 and DB.ring.size == 70 and not next(LumenDB.seasonal.saved), "put back on request")
DB = Login(); assert(not LumenNotice:IsShown(), "asked once")

-- swapping between the two from the Looks page keeps your own look
DATE = { year = 2028, month = 12, day = 20 }
DB = Login(); LumenNotice.act._scripts.OnClick(LumenNotice.act)
NS.ApplyPreset(14); assert(DB.ring.style == 12)
DATE = { year = 2029, month = 1, day = 3 }
DB = Login(); assert(DB.ring.style == 3 and DB.ring.size == 70 and not LumenNotice:IsShown(), "own look back after swapping")

-- two profiles each get their own look back
DATE = { year = 2029, month = 12, day = 20 }
DB = Login(); LumenNotice.act._scripts.OnClick(LumenNotice.act)
assert(NS.NewProfile("Alt")); DB = NS.db
DB.ring.style, DB.ring.size = 5, 44; NS.ApplySettings()
NS.WearWinter("Fairy Lights"); assert(DB.ring.style == 12)
DATE = { year = 2030, month = 1, day = 3 }
DB = Login(); NS.SetProfile("Alt"); NS.EndWinterVeil(); DB = NS.db
assert(DB.ring.style == 5 and DB.ring.size == 44, "Alt's look back")
NS.SetProfile("Default"); NS.EndWinterVeil(); DB = NS.db
assert(DB.ring.style == 3 and DB.ring.size == 70, "Default's look back")

-- the player who's already wearing one from 1.19.0
DATE = { year = 2030, month = 12, day = 20 }
DB.ring.size = 61
local before = { look = NS.CurrentLook(), sword = false }
NS.ApplyPreset(13)
LumenDB.seasonal = { offered = 2030, before = before, profile = "Default", code = NS.EncodeLook("x") }
NS.ApplyPreset(14)
DATE = { year = 2031, month = 1, day = 3 }
DB = Login(); assert(DB.ring.style == 3 and DB.ring.size == 61, "1.19.0's saved look carried over")

-- moved on to another look during the event: leave it
DATE = { year = 2031, month = 12, day = 20 }
DB = Login(); LumenNotice.act._scripts.OnClick(LumenNotice.act); NS.ApplyPreset(2)
local mine = NS.EncodeLook("x")
DATE = { year = 2032, month = 1, day = 3 }
DB = Login(); assert(NS.EncodeLook("x") == mine and not LumenNotice:IsShown() and not next(LumenDB.seasonal.saved), "moved on")
SlashCmdList.LUMEN("winter")
assert(LumenNotice:IsShown(), "/lumen winter")
LumenNotice:Hide()
NS.ApplyPreset(13)
local look = NS.DecodeLook(NS.EncodeLook("x"))
assert(look.ring.style == 11 and look.trail.style == 10, "in codes")
print("WINTER OK")
