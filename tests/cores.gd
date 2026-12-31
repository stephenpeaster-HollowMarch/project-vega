extends SceneTree

# Weapon cores: a fallen big robot leaves one, she has to run over it, each
# arm fells raiders its own way and ends by itself, and no boss dies of one.
const Battle:=preload("res://src/battle.gd")
func fresh(hero:=0,on:=true):
 var b=Battle.new(hero,true)
 b.set_level(1)
 b.opening=Battle.Opening.NONE
 b.drops=on
 b.recruits=80
 b.advance_stage()
 b.powers.offers.clear()
 b.stage_from=b.time
 b.boss_at=b.time+200
 b.stand_x=270
 for i in 60*6: step(b)
 return b
func step(b):
 b.health=5
 b.wounds=0
 b.recruits=80
 b.tick(1.0/60)
func _init():
 # Three kinds, one after the other, thrown by the robot that fell.
 var b=fresh()
 for want in 3:
  b.cores.clear()
  var foe=b.Foes.Foe.new()
  foe.x=250; foe.y=240; foe.hp=1; foe.kind=0
  b.foes.active.append(foe)
  b.strike_foe(foe,5)
  assert(b.cores.lying and b.cores.kind==want)
  # Not while it is still in the air, and not from far away.
  b.stand_x=b.cores.at.x
  b.stand_y=b.cores.at.y
  for i in 30: step(b)
  assert(b.cores.arm<0)
  for i in 40: step(b)
  assert(b.cores.arm==want and not b.cores.lying)
  var before:int=b.kills
  b.stand_x=270
  for i in 60*9: step(b)
  var ends:int=b.kills-before
  assert(b.cores.arm==want)
  for i in 70: step(b)
  assert(b.cores.arm<0,"it must run out")
  var plain:=b.kills as int
  for i in 60*9: step(b)
  print("arm ",want," kills ",ends," without ",b.kills-plain)
  for i in range(b.head+1,b.threats.size()): assert(b.threats[i]<=b.threats[i-1]+.01)
 # Left alone it goes away.
 b.cores.clear()
 b.cores.drop(b,0,270,230)
 b.stand_x=90 if b.cores.at.x>270 else 450
 for i in 60*11: step(b)
 assert(not b.cores.lying and b.cores.arm<0)
 # A boss is scorched, never felled.
 for want in 3:
  var c=fresh()
  c.boss_at=c.time
  while c.boss<=0: step(c)
  for i in 200: step(c)
  c.boss=40
  c.cores.kind=want
  c.cores.take(c)
  for i in 120:
   c.time+=1.0/60
   c.cores.tick(c,1.0/60)
  assert(c.stage==1 and c.boss>=1)
 # The third wave has its own killers now, and only with the new rules.
 for on in [true,false]:
  var c=Battle.new(0,true)
  c.set_level(1)
  c.opening=Battle.Opening.NONE
  c.drops=on
  c.recruits=80
  c.advance_stage()
  c.advance_stage()
  c.powers.offers.clear()
  var kinds:={}
  while c.time<c.boss_at-4 and c.result=="":
   step(c)
   for foe in c.foes.active: kinds[foe.kind]=true
  assert(kinds.size()==(2 if on else 0),str(kinds))
 # The same run, the same cores.
 var ends:=[]
 for n in 2:
  var c=fresh(1)
  c.cores.drop(c,2,270,230)
  c.stand_x=c.cores.at.x
  for i in 60*8: step(c)
  ends.append("%d %s %.3f"%[c.kills,c.cores.snapshot(),c.time])
 assert(ends[0]==ends[1])
 # Straight ahead of her it jumps into her hands, however far back she stands
 # (Stephen, December 30: never a power-up over her). Not in older recordings.
 for on in [true,false]:
  for off in [0.0,80.0]:
   var c=fresh(1)
   c.grabs=on
   c.stand_y=640
   c.cores.drop(c,1,270,230)
   c.stand_y=790
   c.stand_x=c.cores.at.x+off
   for i in 75: step(c)
   assert((c.cores.arm==1)==(on and off==0.0),"%s %s"%[on,off])
 print("Cores passed: three arms, thrown, taken, running out, bosses and the third wave.")
 quit()
