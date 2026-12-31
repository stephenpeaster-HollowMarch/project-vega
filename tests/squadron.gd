extends SceneTree
# The hornet squadron: taps shoot them down, a missed one costs soldiers and
# never a life, and nothing of it happens while it is switched off.
const Battle:=preload("res://src/battle.gd")
const Squadron:=preload("res://src/squadron.gd")
const DT:=1.0/60
func fight(level:int,on:=true)->Battle:
 var b:=Battle.new(0,true)
 for flag in ["fair","late_gates"]: b.set(flag,true)
 b.set_level(level)
 b.set_fierce(true)
 b.hazards=true
 b.opening=Battle.Opening.NONE
 b.squadrons=on
 b.recruits=100
 b.advance_stage()
 b.powers.offers.clear()
 b.stage_from=b.time
 b.boss_at=b.time+90
 return b
# taps: how many of each flight she shoots down
func run(level:int,taps:int,on:=true)->Array:
 var b:=fight(level,on)
 var flown:=0
 var fell:=0
 var gone:=0
 var was:=0
 for n in int(88/DT):
  b.health=5
  b.wounds=0
  b.recruits=100
  var s=b.squadron
  for i in s.size():
   if i<taps and s.is_open(i,b.time) and b.time>s.opens(i)+.4:
    b.mark(Squadron.TAP+i)
    b.mark(Squadron.TAP+i) # a second tap does no harm
  var had:int=s.lost
  b.tick(DT)
  assert(b.health==5 or b.wounds>0 or not s.on(b.time))
  if s.flights>was: was=s.flights; flown+=1
  if s.lost>had: gone+=s.lost-had
  if s.on(b.time):
   assert(b.boss<=0 and not b.aiming())
   fell=maxi(fell,s.shot.filter(func(t): return t>=0).size())
 return [flown,fell,gone]
func _init():
 for level in 3:
  var many:int=Squadron.MANY[level]
  var none:=run(level,0)
  var some:=run(level,many-1)
  var every:=run(level,many)
  print(["easy","medium","hard"][level],": flights ",none[0],", lost without a tap ",none[2],", one missed ",some[2],", none missed ",every[2])
  assert(none[0]==Squadron.TIMES and every[0]==Squadron.TIMES)
  assert(every[1]==many and every[2]==0 and some[2]>0 and none[2]>=some[2]*(many-1))
 assert(run(1,0,false)==[0,0,0])
 # Not in the first level, and a tap at nothing is nothing.
 var b:=fight(1)
 b.stage=0
 for n in 60*40: b.health=5; b.tick(DT); assert(b.squadron.size()==0)
 b.mark(Squadron.TAP+3)
 # The same run twice is the same.
 assert(run(2,2)==run(2,2))
 print("squadron ok")
 quit()
