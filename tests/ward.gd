extends SceneTree
const Battle=preload("res://src/battle.gd")
const DT:=1.0/60
# The Dreadnought's shield: nothing gets through it, the spots on his body light
# up in slow motion, all of them tapped break it, a late tap costs soldiers only.
func fight(level:int)->Battle:
 var b:=Battle.new(0,true)
 for flag in ["swift","second_wind","guns","fair","bites","drops","rally","warded"]: b.set(flag,true)
 b.fierce=true
 b.stages=3
 b.hazards=true
 b.set_level(level)
 b.opening=Battle.Opening.NONE
 b.set_assault(true)
 b.set_fierce(true)
 b.time=b.boss_at-.05
 b.belt.advance(b.time,120)
 b.go_soon=true
 keep(b)
 return b
func keep(b):
 b.recruits=120
 b.health=5
 b.lane=1
 b.stand_x=270
# On easy a finished round gives a life back, on the others never.
func mended(b):
 var c:=fight(0)
 while not c.aiming(): keep(c); c.tick(DT)
 c.health=2
 while c.aiming():
  if c.open_spot()>=0: c.mark(Battle.PLACES+c.open_spot())
  c.tick(DT)
 assert(c.health==3 and c.bout_round==1,"no life back")
func _init():
 for level in 3:
  var b:=fight(level)
  var guard:=0
  while not b.is_down() and guard<900: keep(b); b.tick(DT); guard+=1
  assert(b.is_down())
  var fired:=0
  var early:=0
  var shots:int=b.shot_number
  while b.is_down():
   keep(b)
   var before:int=b.shot_number
   b.tick(DT)
   if b.shot_number>before:
    if b.down_for()<Battle.RISES_AT-.1: early+=1
    else: fired+=1
   assert(b.boss==1 or b.swords(),"hurt while he gets up")
  assert(early==0 and fired>15,"they fire while he rises: %d %d"%[early,fired])
  assert(b.warding() and b.ward==Battle.Ward.UP)
  # Nothing gets through. The first try comes after his first blow.
  var full:float=b.boss
  guard=0
  var swung:=false
  while not b.aiming() and guard<3600:
   keep(b)
   var held:bool=b.warding()
   var had:float=b.boss
   b.tick(DT)
   if held and b.warding(): assert(b.boss==had,"a hit through the shield")
   swung=swung or b.special_on
   guard+=1
  assert(b.aiming() and swung,"no spots")
  print(level," first spots after ",snappedf(b.time-b.down_at-Battle.DOWN_TIME,.1)," s, health ",roundi(100*b.boss/full))
  # Too slow: soldiers, never a life, and what is cracked stays cracked.
  var open_for:=0
  while b.open_spot()<0: keep(b); b.tick(DT)
  assert(b.open_spot()==Battle.Spot.SHOULDER)
  b.mark(Battle.PLACES+Battle.Spot.CORE)
  assert(b.cracks==0,"the wrong spot")
  b.mark(Battle.PLACES+Battle.Spot.SHOULDER)
  assert(b.cracks==1)
  var clock:float=b.time
  var lost:=0
  b.recruits=120
  while b.aiming():
   b.tick(DT)
   lost+=b.casualties
   assert(b.wounds==0 and b.health==5)
   open_for+=1
   assert(open_for<600)
  assert(b.time-clock<.25*open_for*DT,"time did not slow down")
  assert(lost>0 and lost<30 and b.ward==Battle.Ward.UP and b.cracks==1,"late: %d"%lost)
  # The next try goes on where it stopped. Three rounds, each after another blow.
  var tapped:=0
  var seen:={0:true}
  guard=0
  while b.ward!=Battle.Ward.BROKEN and guard<9000:
   keep(b)
   if b.open_spot()>=0:
    b.mark(Battle.PLACES+b.open_spot())
    tapped+=1
   seen[b.bout_round]=true
   b.tick(DT)
   guard+=1
  var all:=0
  for list in Battle.SPOTS[level]: all+=list.size()
  if level==0: mended(b)
  assert(tapped==all-1 and seen.size()==3 and b.ward==Battle.Ward.BROKEN,"it did not break: %d of %d"%[tapped,all])
  var had:float=b.boss
  for i in 180: keep(b); b.tick(DT)
  assert(b.boss<had,"he cannot be hurt")
  # Broken once, broken for the rest of the fight (Stephen, December 30).
  b.one_ward=true
  for i in 2400:
   keep(b)
   b.boss=b.boss_max
   b.tick(DT)
   assert(b.ward==Battle.Ward.BROKEN and not b.warding(),"the shield came back")
  # Only old recordings on hard have a second one.
  b.one_ward=false
  guard=0
  while b.ward!=Battle.Ward.UP and guard<2400: keep(b); b.boss=b.boss_max; b.tick(DT); guard+=1
  if Battle.WARDS[level]==1: assert(b.ward==Battle.Ward.BROKEN)
  else:
   assert(b.ward==Battle.Ward.UP and b.wards==2 and b.cracks==0 and b.bout_round==0 and not b.warding())
   guard=0
   while not b.warding() and guard<600: keep(b); b.tick(DT); guard+=1
   assert(b.warding(),"the second one never stood")
 print("ward ok")
 quit()
