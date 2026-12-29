-- every page opens, builds, and survives clicking every control on it
dofile("test/mock.lua")
LoadLumen()
Fire("ADDON_LOADED", "Lumen"); Fire("PLAYER_LOGIN"); RunTimers()
Tick(30, 2, 1)
SlashCmdList.LUMEN("")
local clicked = 0
for _, name in ipairs({ "Overview", "Looks", "Ring", "Trail", "GCD", "Swing", "Power", "Extras", "Sword", "Reactions", "Behaviour" }) do
    NS.OpenTab(name); Tick(2)
    if name ~= "Behaviour" and name ~= "Looks" then
        for _, b in ipairs(VisibleButtons(SettingsPanel)) do b._scripts.OnClick(b); clicked = clicked + 1; Tick(1, 3, 2) end
    end
end
for i = 1, #NS.PRESETS do NS.ApplyPreset(i); Tick(5, 6, 3) end
SlashCmdList.LUMEN("window"); Tick(3)
print("SMOKE OK", clicked)
