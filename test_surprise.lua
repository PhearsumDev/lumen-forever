dofile("test/mock.lua"); LoadLumen(); Fire("ADDON_LOADED","Lumen"); Fire("PLAYER_LOGIN"); RunTimers()
local D=NS.db; math.randomseed(3)
D.swing.enabled,D.power.enabled,D.gcd.enabled=true,true,true
D.swing.thickness,D.swing.alpha,D.power.pipShape,D.gcd.placement,D.ring.offsetX,D.ring.alpha,D.trail.followRing,D.trail.offsetY=3,.5,3,"inside",12,.6,false,9
D.swing.m_r,D.swing.m_g,D.swing.m_b=.11,.22,.33; D.cast.f_g=.5
local mine=NS.EncodeLook("x"); local long,seen=0,{}
for i=1,300 do
  NS.Surprise(); D=NS.db
  assert(D.swing.thickness==3 and D.swing.alpha==.5 and D.power.pipShape==3 and D.gcd.placement=="inside" and D.ring.offsetX==12 and D.ring.alpha==.6 and not D.trail.followRing and D.trail.offsetY==9,"yours stays")
  assert(D.swing.enabled and D.power.enabled and D.gcd.enabled and not D.cast.enabled and D.cast.f_g==.5)
  assert(D.power.b_auto and not D.power.c_auto and not D.swing.m_matchRing and D.gcd.matchRing,"arc by type")
  for t,want in pairs({[0]="blue",[1]="red",[3]="gold"}) do local r,g,b=NS.PowerArcColour(D.power,t); assert(want=="blue" and b>r and b>g or want=="red" and r>.8 and g<.5 or want=="gold" and r>.8 and g>.6 and b<.5, want) end
  local d=math.abs(D.swing.m_r-D.swing.o_r)+math.abs(D.swing.m_g-D.swing.o_g)+math.abs(D.swing.m_b-D.swing.o_b); assert(d>.3,"hands told apart "..d)
  seen[D.swing.m_r..","..D.swing.m_g]=1; local c=NS.EncodeLook("Midnight Marigold"); long=math.max(long,#c)
  local l=NS.DecodeLook(c); assert(math.abs((l.swing.m_r or NS.defaults.swing.m_r)-D.swing.m_r)<.01,"in codes")
end
local n=0; for _ in pairs(seen) do n=n+1 end; assert(n>100)
NS.Undo(); assert(NS.EncodeLook("x")==mine,"one undo, all mine")
-- a ready-made look after a roll puts your timer colours back, also after a reload
NS.Surprise(); NS.Surprise(); LoadLumen(); Fire("ADDON_LOADED","Lumen"); Fire("PLAYER_LOGIN"); RunTimers(); D=NS.db
NS.ApplyPreset(4); assert(D.swing.m_r==.11 and D.power.b_auto==true and not next(LumenDB.rolled),"timers back"); NS.Undo()
-- but not if you've since changed them yourself
NS.Surprise(); D=NS.db; D.swing.m_r=.9; NS.ApplyPreset(2); assert(D.swing.m_r==.9,"your change kept")
-- someone's own arc colour is left alone too, and an arc 1.20.2 rolled comes back
D.power.b_auto,D.power.b_r,D.power.b_g,D.power.b_b=false,.4,.5,.6; NS.Surprise(); assert(not D.power.b_auto and D.power.b_r==.4)
D.power.b_auto=true; LumenDB.rolled=nil; NS.Surprise(); local e=LumenDB.rolled.Default; D.power.b_auto,D.power.b_r=false,.77; e.roll["power.b_auto"],e.roll["power.b_r"]=false,.77
NS.Surprise(); assert(D.power.b_auto,"1.20.2's arc put right")
print("SURPRISE OK, longest code",long)
