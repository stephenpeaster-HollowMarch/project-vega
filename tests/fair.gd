extends SceneTree

# He cannot be hurt between "This isn't over" and his first blow, by nothing at
# all, and afterwards he can. Overdrive takes runners down by itself.
const Battle:=preload("res://src/battle.gd")
func step(b):
 b.health=5
 b.wounds=0
 b.recruits=100
 b.tick(1.0/60)
func _init():
 for on in [true,false]:
  var b=Battle.new(0,true)
  b.set_level(1)
  b.opening=Battle.Opening.NONE
  b.second_wind=true
  b.guns=true
  b.fair=on
  b.boss_at=b.time+.02
  b.go_soon=true
  var guard:=0
  while not b.swords() and guard<1500:
   step(b)
   guard+=1
  assert(b.swords())
  var full:float=b.boss
  var waited:=0
  while not b.special_on and waited<1200:
   if waited==60:
    # Everything that hurts a boss, at once.
    b.powers.strikes=1
    b.orbital()
    b.cores.drop(b,0,250,300)
    b.cores.take(b)
   step(b)
   waited+=1
  assert(b.special_on and waited>120)
  if on: assert(b.boss==full and not b.armored(),"he was hurt before his first blow")
  else: assert(b.boss<full)
  for i in 600: step(b)
  assert(b.boss<full)
 # Runners during overdrive.
 for on in [true,false]:
  var b=Battle.new(0,true)
  b.opening=Battle.Opening.NONE
  b.fair=on
  for i in 60: step(b)
  b.foes.active.clear()
  b.foes.enlist(b.Foes.Kind.RUNNER,b.time,100000,330.0,0)
  b.boost=4.0
  b.foes.active[0].y=200
  for i in 12: step(b)
  assert(b.foes.active.is_empty()==on)
 # And with a weapon core, but the tough ones at the back stay.
 for on in [true,false]:
  var b=Battle.new(0,true)
  b.opening=Battle.Opening.NONE
  b.drops=true
  b.bites=on
  for i in 60: step(b)
  b.foes.active.clear()
  b.cores.drop(b,2,250,300)
  b.cores.take(b)
  b.cores.next=b.time+99
  b.foes.enlist(b.Foes.Kind.RUNNER,b.time,100000,330.0,0)
  b.foes.enlist(b.Foes.Kind.WALKER,b.time,100000,200.0,0)
  for foe in b.foes.active: if foe.kind==b.Foes.Kind.RUNNER: foe.y=200
  for i in 12: step(b)
  assert(b.foes.active.size()==(1 if on else 2))
 # Health: a runner in another lane and a shell she dodged cost none, even
 # without a squad. A runner in her own lane does.
 for case in [["other",false],["own",true],["shell",false]]:
  var b=Battle.new(0,true)
  b.set_fierce(true)
  b.opening=Battle.Opening.NONE
  b.payout=true
  b.lane=1
  for i in 60: b.tick(1.0/60)
  b.recruits=0
  b.health=5
  b.volley=INF
  b.foes.active.clear()
  b.threats.clear()
  b.head=0
  if case[0]=="shell":
   var shell=b.foes.Shell.new()
   shell.x=74.0
   shell.y=b.stand_y
   shell.from=Vector2(270,200)
   shell.fired=b.time
   shell.lands=b.time+.05
   b.foes.shells.append(shell)
  else:
   b.foes.enlist(b.Foes.Kind.RUNNER,b.time,100000,270.0,1 if case[0]=="own" else 0)
   b.foes.active[0].y=b.Foes.BURST_Y-1
  for i in 12:
   b.threats.clear()
   b.head=0
   b.volley=INF
   b.tick(1.0/60)
  assert((b.health<5)==case[1],str(case)+" "+str(b.health))
 print("Passed fair boss and overdrive runner checks.")
 quit()
