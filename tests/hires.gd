extends SceneTree
# The barracks: two join for coins, the purse shrinks, one gate follows, and
# packs bring more of what she bought. Off, everything is as before.
const Battle:=preload("res://src/battle.gd")
const DT:=1.0/60
func fresh(on:bool,coins:int):
 var b=Battle.new(0,true)
 for flag in ["swift","second_wind","guns","fair","bites","drops","rally","warded","elites","showy","shop","payout"]: b.set(flag,true)
 b.fierce=true
 b.hazards=true
 b.set_level(1)
 b.opening=Battle.Opening.NONE
 b.set_assault(true)
 b.set_fierce(true)
 b.hires=on
 b.recruits=70
 b.time=100
 b.kills=2000
 b.advance_stage()
 b.coins=coins
 return b
func until(b,at:float):
 while b.time-b.cleared_at<at: b.health=5; b.tick(DT)
func _init():
 var off=fresh(false,300)
 assert(off.rows()==2 and not off.barracks.open(off))
 var b=fresh(true,200)
 assert(b.rows()==1 and not b.barracks.open(b))
 until(b,b.rest_before()+1.0)
 var s=b.barracks
 assert(s.open(b) and s.pays(b,0) and s.pays(b,1))
 var men:int=b.recruits
 b.mark(s.TAP)
 assert(b.heavies.count[0]==2 and b.recruits==men+2 and b.coins==200-85 and s.bought[0]==1)
 b.mark(s.TAP) # the next pair is dearer
 assert(b.heavies.count[0]==2 and s.refused_at==b.time)
 b.mark(s.TAP+1)
 assert(b.heavies.count[1]==2 and b.coins==50)
 # Nothing left to pay: it closes by itself, and the wave waits for the gate.
 var n:=0
 while s.open(b): b.tick(DT); n+=1
 assert(n*DT<3.0 and b.stage_from>b.time+5)
 assert(not b.powers.offers.is_empty() and b.gate_no==0)
 for i in 3: if b.can_pay(i): b.lane=i
 until(b,b.rest()+Battle.GATE_AT+.05)
 assert(b.powers.offers.is_empty() and b.alive()==0)
 # GO ends it at once, and without coins it only shows for a moment.
 var c=fresh(true,200)
 until(c,c.rest_before()+1.0)
 c.mark(s.TAP+2)
 assert(not c.barracks.open(c) and c.coins==200 and c.heavies.total()==0)
 var d=fresh(true,10)
 until(d,d.rest_before()+.1)
 n=0
 while d.barracks.open(d): d.tick(DT); n+=1
 assert(absf(n*DT-s.POOR)<.3)
 # Packs with a passenger, only of the kind she bought.
 var packs:=0
 var with:=0
 while b.time<b.stage_from+40:
  b.health=5
  b.tick(DT)
  for item in b.belt.tracks[0]:
   if item.y<150 and item.hp>0:
    packs+=1
    if item.special>=0: with+=1
 assert(with>0 and with<packs/2,"%d of %d"%[with,packs])
 for item in b.belt.tracks[2]: assert(item.special<0)
 # The liquid in the round buttons can always be drawn.
 var view=load("res://src/barracks_view.gd")
 for f in range(1,99):
  for t in 40:
   for r in [31.6,34.0,36.4]:
    var p:PackedVector2Array=view.liquid(Vector2(494,816),r,f/100.0,t*.083)
    assert(not Geometry2D.triangulate_polygon(p).is_empty(),"button at %d percent"%f)
 print("hires ok, packs with one: ",snappedf(100.0*with/packs,1)," percent")
 quit()
