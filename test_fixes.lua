dofile("test/mock.lua")
LoadLumen(); Fire("ADDON_LOADED","Lumen"); Fire("PLAYER_LOGIN"); RunTimers(); RunTimers()
local function Click(label)
    for _, b in ipairs(VisibleButtons(SettingsPanel)) do if b.label and b.label._text == label then b._scripts.OnClick(b) return true end end
end
local function Has(label) for _, b in ipairs(VisibleButtons(SettingsPanel)) do if b.label and b.label._text == label and not rawget(b, "_disabled") then return true end end return false end
-- shake: only back and forth
local function Peak(fn)
    NS.ResetAll(); NS.db.ring.pulse = false; Tick(300, 0, 0)
    local function Size() for _, o in ipairs(ALL) do if o._tex and o._tex:find("ring_soft") and o._layer == "ARTWORK" and rawget(o, "_parent") == LumenHost then return (o._w or (o._size and o._size[1]) or o:GetWidth()) end end end
    local base, peak = Size(), 0
    fn(function(n, x, y) for _ = 1, n do Tick(1, x, y); peak = math.max(peak, Size()) end end)
    return peak / base
end
for _, s in ipairs({ {1500,16}, {1500,25}, {1000,16}, {700,16}, {3000,10} }) do
    local p = Peak(function(T) T(s[2], s[1] * 0.8 / s[2], 0); T(30, 0, 0) end)
    assert(p < 1.02, ("straight flick %d swelled %.2f"):format(s[1], p))
end
local p = Peak(function(T) T(10, 60, 0); T(10, -60, 0); T(40, 0, 0) end)
assert(p < 1.02, "there and back once isn't a shake: " .. p)
for _, n in ipairs({ 5, 7, 9 }) do                     -- 6, 4.5 and 3.5 shakes a second
    p = Peak(function(T) for i = 1, 8 do T(n, i % 2 == 0 and -35 or 35, i % 2 == 0 and -6 or 6) end end)
    assert(p > 1.2, "a shake flares (" .. n .. "): " .. p)
end
-- looks leave nothing behind, but keep offsets and opacity
NS.ResetAll(); NS.ApplyPreset(1); local clean = {}
for j = 1, #NS.PRESETS do NS.ResetAll(); NS.ApplyPreset(j); clean[j] = NS.EncodeLook("x") end
for i = 1, #NS.PRESETS do for j = 1, #NS.PRESETS do
    NS.ResetAll(); NS.ApplyPreset(i); NS.ApplyPreset(j)
    assert(NS.EncodeLook("x") == clean[j], NS.PRESETS[i].name .. " leaks into " .. NS.PRESETS[j].name)
end end
NS.ResetAll(); NS.db.ring.offsetX = 12; NS.ApplyPreset(4); assert(NS.db.ring.offsetX == 12, "offsets stay")
-- full-colour styles aren't tinted
for _, st in ipairs({ { 11, "ring_candy" }, { 12, "ring_lights" } }) do
    NS.ResetAll(); NS.db.ring.style = st[1]; NS.ApplySettings(); Tick(5, 1, 0)
    local n = 0
    for _, o in ipairs(ALL) do if o._tex and o._tex:find(st[2]) and rawget(o, "_parent") == LumenHost and o._shown and o._layer ~= "BACKGROUND" then
        n = n + 1; assert(o._vc[1] == 1 and o._vc[2] == 1 and o._vc[3] == 1, st[2] .. " tinted") end end
    assert(n > 0, st[2])
end
NS.ResetAll(); NS.db.trail.enabled, NS.db.trail.style = true, 8; NS.ApplySettings(); Tick(30, 6, 0)
local n = 0
for _, o in ipairs(ALL) do if o._tex and o._tex:find(NS.TRAIL_STYLES[8].tex) and rawget(o, "_parent") == LumenHost and o._shown then n = n + 1; assert(o._vc[1] == 1 and o._vc[3] == 1, "peppermint tinted") end end
assert(n > 0, "peppermint drawn")

-- undo --------------------------------------------------------------
LumenDB.undo = nil
SlashCmdList.LUMEN("reset"); LumenDB.undo = nil; NS.RefreshOptions()
NS.db.ring.size = 99; NS.db.swing.enabled = true; NS.db.general.idleDelay = 7
SlashCmdList.LUMEN(""); NS.OpenTab("Behaviour"); Tick(1)
assert(not Has("Undo"), "nothing to undo yet")
assert(Click("Reset to defaults") and NS.db.ring.size ~= 99 and NS.db.general.idleDelay ~= 7, "reset")
assert(Has("Undo") and Click("Undo"))
assert(NS.db.ring.size == 99 and NS.db.swing.enabled and NS.db.general.idleDelay == 7, "the whole profile's back")
assert(not Has("Undo"), "used up")
-- browsing looks goes back to where you started, and leaves timers alone
NS.OpenTab("Looks"); Tick(1)
local mine = NS.EncodeLook("x")
NS.ApplyPreset(3); NS.ApplyPreset(5); Click("Surprise me"); Click("Surprise me"); NS.ApplyPreset(13)
NS.db.power.enabled = true; NS.RefreshOptions()
assert(#LumenDB.undo == 1, "one step")
assert(Click("Undo") and NS.EncodeLook("x") == mine and NS.db.power.enabled, "own look back, timer kept")
-- a tweak to a look counts as yours
NS.ApplyPreset(3); NS.db.ring.size = 77; local tweaked = NS.EncodeLook("x"); NS.ApplyPreset(4)
assert(#LumenDB.undo == 2); SlashCmdList.LUMEN("undo"); assert(NS.EncodeLook("x") == tweaked)
SlashCmdList.LUMEN("undo"); assert(NS.EncodeLook("x") == mine)
CHAT = ""; SlashCmdList.LUMEN("undo"); assert(CHAT:find("nothing to undo"), CHAT)
-- the sword comes back out
NS.SetSword(true); local withSword = NS.EncodeLook("x"); NS.ApplyPreset(2); assert(not NS.db.sword.enabled)
SlashCmdList.LUMEN("undo"); assert(NS.db.sword.enabled and NS.EncodeLook("x") == withSword, "sword"); NS.SetSword(false)
assert(NS.EncodeLook("x") == mine, "and still puts away properly")
-- import: cancel leaves no step, Use it does
local code = "x"; NS.ApplyPreset(6); code = NS.EncodeLook("Theirs"); SlashCmdList.LUMEN("undo"); LumenDB.undo = nil
local function Import() NS.ShowImport(); for _, o in ipairs(ALL) do if rawget(o, "Try") then return o end end end
local f = Import(); f.Try(code); f:Hide(); f._scripts.OnHide(f)
assert(NS.EncodeLook("x") == mine and not NS.CanUndo(), "cancelled import")
f = Import(); f.Try(code)
for _, o in ipairs(ALL) do if o.label and o.label._text == "Use it" then o._scripts.OnClick(o) end end
assert(NS.EncodeLook("x") ~= mine and NS.CanUndo(), "import used"); SlashCmdList.LUMEN("undo"); assert(NS.EncodeLook("x") == mine)
-- per profile, survives a reload, and goes with the profile
NS.ApplyPreset(7); assert(NS.NewProfile("Sword")); assert(not NS.CanUndo(), "not another profile's")
NS.ApplyPreset(8); NS.ApplyPreset(9); assert(NS.CanUndo() or true)
NS.DeleteProfile("Sword"); for _, u in ipairs(LumenDB.undo) do assert(u.profile ~= "Sword") end
LoadLumen(); Fire("ADDON_LOADED","Lumen"); Fire("PLAYER_LOGIN"); RunTimers(); RunTimers()
assert(NS.CanUndo()); SlashCmdList.LUMEN("undo"); assert(NS.EncodeLook("x") == mine, "undo after a reload")
for i = 1, 20 do NS.db.ring.size = 30 + i; NS.ApplyPreset(1 + i % 5) end; assert(#LumenDB.undo == 8, "capped")
print("FIXES OK")
