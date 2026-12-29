import os,sys; os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); sys.path.insert(0,'test')
from render import *
rt=runtime('enUS'); rt.execute(r'''
SETBOX = function() canvasBox._w,canvasBox._h=680,608; canvasBox._pts={TOPLEFT={"TOPLEFT",SettingsPanel,"TOPLEFT",0,0}} SettingsPanel._w,SettingsPanel._h=680,608 end SETBOX()
local sc=SettingsPanel.SelectCategory; function SettingsPanel:SelectCategory(c) sc(self,c); c.frame._pts={}; c.frame:SetAllPoints(canvasBox); c.frame:SetSize(680,608) end
function Page() for _,c in pairs(SETTINGS.cats) do if c.frame:IsVisible() then return c.frame.page end end end
function Press(b) assert(b:IsVisible() and not rawget(b,"_disabled"), "not clickable"); b._scripts.OnClick(b) end
function Btn(t) for _,b in ipairs(ALL) do if b._kind=="Button" and b.label and b.label._text==t and b:IsVisible() then return b end end end
-- 1. the message: people updating see it once, new players never do
NS.freshInstall=false; LumenDB.notices.editor=nil
SlashCmdList.LUMEN(""); local p=Page(); assert(p.welcome and p.welcome:IsShown(), "message")
SlashCmdList.LUMEN(""); assert(not p.welcome:IsShown(), "closing it is a no"); SlashCmdList.LUMEN(""); assert(not p.welcome:IsShown(), "only once")
-- 2. clicking the picture picks the part
NS.ResetAll(); for _,k in ipairs{"gcd","swing","power"} do NS.db[k].enabled=true end; NS.RefreshOptions(); Tick(2)
local st=p.stage
function At(dx,dy) local x,y=st:GetCenter(); CURSOR_X,CURSOR_Y=x+dx,y+dy end
local function Click(dx,dy) At(dx,dy); st._scripts.OnMouseDown(st); st._scripts.OnMouseUp(st); Tick(1) return NS.EditingPart() end
local R=st.radii
assert(Click(-R.gcd,0)=="gcd"); assert(Click(R.swing,0)=="swing", NS.EditingPart()); assert(Click(0,-R.power)=="power"); assert(Click(-R.ring,0)=="ring")
assert(Click(R.power*0.78+20,-R.power*0.6-16)=="trail", NS.EditingPart())
-- 3. a click doesn't nudge the ring; dragging moves it; it clamps; Reset puts it back
Click(-R.ring,0); assert(NS.db.ring.offsetX==0 and NS.db.ring.offsetY==0,"no nudge")
At(-R.ring,0); st._scripts.OnMouseDown(st); CURSOR_X=CURSOR_X+30; CURSOR_Y=CURSOR_Y-15; Tick(1); st._scripts.OnMouseUp(st)
assert(NS.db.ring.offsetX==math.floor(30/st.scaleNow+.5) and NS.db.ring.offsetY==math.floor(15/st.scaleNow+.5), NS.db.ring.offsetX..","..NS.db.ring.offsetY)
CURSOR_X=CURSOR_X+100; Tick(2); local was=NS.db.ring.offsetX; Tick(2); assert(NS.db.ring.offsetX==was,"let go")
At(NS.db.ring.offsetX*st.scaleNow-R.ring,-NS.db.ring.offsetY*st.scaleNow); st._scripts.OnMouseDown(st); CURSOR_X=CURSOR_X+900; Tick(1); st._scripts.OnMouseUp(st); assert(NS.db.ring.offsetX==60,"clamped")
Press(Btn("Reset")); assert(NS.db.ring.offsetX==0 and NS.db.ring.offsetY==0 and not Btn("Reset"))
Press(Btn("+")); assert(NS.db.ring.offsetX==1); Press(Btn("-")); assert(NS.db.ring.offsetX==0)
-- 4. a part that's off: ghosted, one press to turn it on
CURSOR_X,CURSOR_Y=1,1
NS.OpenTab("Sonar"); Tick(1); assert(not NS.db.sonar.enabled); Press(Btn("Turn on")); assert(NS.db.sonar.enabled and not Btn("Turn on"))
NS.OpenTab("Sword"); Tick(2); local n=0; for k in pairs(p.stage.lit) do n=n+1; assert(k=="sword",k) end assert(n==1 and not NS.db.sword.enabled,"the sword previews alone")
local ghost=n; Press(p.chips.sword.pill); Tick(2); for k in pairs(p.stage.lit) do assert(k=="sword","on: "..k) end
assert(NS.db.sword.enabled and not NS.db.ring.enabled and NS.EditingPart()=="sword"); Press(p.chips.sword.pill); assert(NS.db.ring.enabled and not NS.db.sword.enabled,"sword away")
-- 4b. what the picture plays matches the switches
local swL,swR,E={}, {}, NS.db.swing
local function Halves() local l,r; for _,t in ipairs(ALL) do if t._kind=="Texture" and t:IsVisible() and rawget(t,"_tc") and t._tc[1]==0 and t._tc[2]==.5 and t._blend~="ADD" and rawget(t,"_parent")==st.art then l=t elseif t._kind=="Texture" and t:IsVisible() and rawget(t,"_tc") and t._tc[1]==.5 and t._blend~="ADD" and rawget(t,"_parent")==st.art then r=t end end return l,r end
local function Caps(n) local c={}; for i=1,n do Tick(5); c[st.caption or "-"]=true end return c end
for _,k in ipairs{"gcd","power"} do NS.db[k].enabled=false end NS.db.swing.enabled=true
NS.OpenTab("Swing"); local c=Caps(150); assert(c.Melee and c.Ranged and not c["Nothing chosen"],"takes turns")
E.ranged=false; NS.RefreshOptions(); c=Caps(150); assert(c.Melee and not c.Ranged); local l,r=Halves(); assert(l and r and l._vc[2]~=r._vc[2],"two hands")
E.melee,E.ranged=false,true; NS.RefreshOptions(); c=Caps(150); assert(c.Ranged and not c.Melee); l,r=Halves(); assert(l._vc[2]==r._vc[2] and l._h==r._h,"both halves together")
E.ranged=false; NS.RefreshOptions(); c=Caps(150); assert(c["Nothing chosen"] and not c.Melee); l,r=Halves(); assert(not l and not r,"nothing"); NS.PreviewSwing()
NS.OpenTab("Ring"); Tick(2); assert(not st.radii.swing,"and nothing at rest"); E.melee,E.ranged=true,true
NS.db.gcd.enabled=true; NS.db.cast.enabled=false; NS.OpenTab("GCD"); c=Caps(200); assert(c.GCD and not c.Casts); NS.db.cast.enabled=true; c=Caps(260); assert(c.GCD and c.Casts and c.Channels and c.Interrupted)
NS.db.gcd.enabled=false; c=Caps(260); assert(not c.GCD and c.Casts); NS.db.cast.enabled=false; NS.OpenTab("Ring"); Tick(1); assert(not st.caption)
-- 5. zero on a slider is off, and the switches behind them still work
NS.OpenTab("Ring"); Tick(1)
local function Sl(l) for _,o in ipairs(ALL) do if o.label and rawget(o,"slider") and o.label._text==l and o:IsVisible() then return o.slider end end end
Sl("Halo"):SetValue(0); assert(NS.db.ring.halo==false and NS.db.ring.haloAlpha==0.5); Sl("Halo"):SetValue(.3); assert(NS.db.ring.halo and math.abs(NS.db.ring.haloAlpha-.3)<.001)
Sl("Breathe"):SetValue(0); assert(NS.db.ring.pulse==false)
NS.OpenTab("Behaviour"); Tick(1); local f=Sl("Fade out when idle"); assert(f:GetValue()==0); f:SetValue(5); assert(NS.db.general.fadeIdle and NS.db.general.idleDelay==3); f:SetValue(0); assert(not NS.db.general.fadeIdle)
NS.db.general.fadeIdle,NS.db.general.idleDelay=true,7.5; NS.RefreshOptions(); assert(f:GetValue()==14 and NS.db.general.idleDelay==7.5,"saved delay shown, not changed")
-- 6. just opening every page changes nothing
NS.ResetAll(); NS.db.ring.haloAlpha,NS.db.ring.alpha,NS.db.trail.life,NS.db.ring.pulseSpeed,NS.db.ring.size=.333,.777,.4321,.05,55; local before=NS.ExportSettings()
for _,n in ipairs{"Ring","Trail","GCD","Swing","Power","Sonar","Fireworks","Sword","Looks","Reactions","Behaviour"} do NS.OpenTab(n); Tick(3) end
assert(NS.ExportSettings()==before,"opening pages must not change settings"); NS.ResetAll()
-- 7. the colour picker: picks live, cancel puts it back
local info; function ColorPickerFrame:SetupColorPickerAndShow(i) info=i end; function ColorPickerFrame:GetColorRGB() return .1,.2,.3 end
NS.OpenTab("Ring"); Tick(1); local plus; for _,o in ipairs(ALL) do if o._kind=="FontString" and o._text=="+" and o:IsVisible() and not o._parent.label then plus=o._parent end end
Press(plus); info.swatchFunc(); assert(NS.db.ring.r==.1 and NS.db.ring.b==.3); info.cancelFunc(); assert(NS.db.ring.r==.55,"cancel")
-- 8. looks: the one you're wearing is marked, until you change it
NS.OpenTab("Looks"); local lp=Page(); NS.db.ring.size=50; local mine=NS.EncodeLook("x"); Press(lp.cards[5].b); assert(lp.cards[5].b.on); NS.db.ring.size=99; NS.RefreshOptions(); assert(not lp.cards[5].b.on); Press(lp.undo); assert(NS.EncodeLook("x")==mine)
-- 9. the tour: Next, doing the thing, Skip, closing, and the button
Press(Btn("Fine-tune")); p=Page(); assert(p.stage and p.parts)
NS.db.gcd.enabled=true; NS.StartTour(); assert(NS.TourStep()==1); Tick(1); Click(-R.ring,0); assert(NS.TourStep()==2,"clicking the picture moves on")
CURSOR_X,CURSOR_Y=1,1; Press(p.chips.trail.chip); assert(NS.TourStep()==3); Press(Btn("Next")); assert(NS.TourStep()==4 and not Btn("Skip")); Press(Btn("Done")); assert(not NS.TourStep() and not p.tour:IsShown())
SlashCmdList.LUMEN("tour"); assert(NS.TourStep()==1); Press(Btn("Skip")); assert(not NS.TourStep())
SlashCmdList.LUMEN("tour"); SlashCmdList.LUMEN(""); assert(not NS.TourStep(),"closing ends it"); SlashCmdList.LUMEN(""); assert(not Page().tour:IsShown())
NS.OpenTab("Behaviour"); Press(Btn("Show me around")); assert(NS.TourStep()==1 and Page().stage); for i=1,3 do NS.TourNext() end Press(p.other); assert(not NS.TourStep(),"going to Looks ends it")
-- 10. in combat: Lumen's own window
SlashCmdList.LUMEN(""); IN_COMBAT=true; SlashCmdList.LUMEN("gcd"); assert(LumenOptions:IsVisible() and NS.EditingPart()=="gcd" and LumenOptions.tab==1); NS.OpenTab("Looks"); assert(LumenOptions.tab==2); LumenOptions:Hide(); IN_COMBAT=false
-- 11. profiles from the bar
assert(NS.NewProfile("Sword")); NS.OpenTab("Ring"); Tick(1); assert(NS.CurrentProfile()=="Sword")
local pb; for _,o in ipairs(ALL) do if rawget(o,"menu") and o:IsVisible() then pb=o end end; assert(pb.label._text=="Sword"); Press(pb); local row; for _,o in ipairs(ALL) do if rawget(o,"name")=="Default" and o:IsVisible() then row=o end end Press(row); assert(NS.CurrentProfile()=="Default" and pb.label._text=="Default")
''')
print('EDITOR OK')
# new player: never sees the message, even next session
rt=runtime('enUS'); rt.execute('''assert(NS.freshInstall); LoadLumen(); Fire("ADDON_LOADED","Lumen"); Fire("PLAYER_LOGIN"); RunTimers(); assert(not NS.freshInstall)
SlashCmdList.LUMEN("window"); assert(not LumenOptions.pages[1].welcome, "new player")''')
# clients without the newer pieces: old options panel, no clipping, no rotation, old colour picker
rt=runtime('enUS'); rt.execute(r'''
Settings=nil; local panels={}; function InterfaceOptions_AddCategory(p) p:Hide(); p:SetParent(UIParent); p:SetSize(620,560); panels[#panels+1]=p end
InterfaceOptionsFrame=CreateFrame("Frame"); InterfaceOptionsFrame._shown=false
function InterfaceOptionsFrame_OpenToCategory(p) for _,q in ipairs(panels) do q:Hide() end p:Show() end
MockMethods.SetClipsChildren=false; MockMethods.SetRotation=false; MockMethods.GetStringHeight=function() return 12 end
ColorPickerFrame.SetColorRGB=function(s,r,g,b) s.c={r,g,b} end; ColorPickerFrame.GetColorRGB=function(s) return unpack(s.c) end; ColorPickerFrame.SetupColorPickerAndShow=false
LoadLumen(); Fire("ADDON_LOADED","Lumen"); Fire("PLAYER_LOGIN"); RunTimers()
LumenDB.notices.editor=true
for _,n in ipairs{"Ring","Trail","GCD","Swing","Power","Sonar","Fireworks","Sword","Looks","Reactions","Behaviour"} do NS.OpenTab(n); Tick(5) end
assert(#panels==4 and NS.SettingsMode()=="Interface Options (older panel)")
NS.OpenTab("Ring"); for _,o in ipairs({unpack(ALL)}) do if o._kind=="FontString" and o._text=="+" and o:IsVisible() and not o._parent.label then o._parent._scripts.OnClick(o._parent); ColorPickerFrame:SetColorRGB(.2,.3,.4); ColorPickerFrame.func(); assert(NS.db.ring.r==.2) break end end
''')
print('OLD CLIENTS OK')
