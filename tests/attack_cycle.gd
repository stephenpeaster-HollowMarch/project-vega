extends SceneTree
const Battle=preload("res://src/battle.gd")
const Cycle=preload("res://src/attack_cycle.gd")

func simulate(seed_value:int,dodge:bool,recording:Array=[])->Array:
 var cycle=Cycle.new(seed_value)
 var b=Battle.new(0,true)
 b.boss=100
 b.boss_max=1000
 b.stand_x=270
 var hits:=[]
 var inputs:=[]
 var trace:=[]
 for tick in 800:
  if recording:
   b.stand_x=recording[tick].x
   b.stand_y=recording[tick].y
  elif cycle.phase==Cycle.Phase.WARNING:
   var goal:=Vector2(270,731)
   match cycle.kind:
    "stomp": goal.y=628 if dodge else 731
    "missiles": goal.x=cycle.gap_x if dodge else cycle.zones[0].center.x
    "laser": goal.y=790 if dodge else 628
    "pound": goal.x=cycle.gap_x if dodge else cycle.zones[0].rect.get_center().x
   b.stand_x=move_toward(b.stand_x,goal.x,560.0/60)
   b.stand_y=move_toward(b.stand_y,goal.y,330.0/60)
  inputs.append(Vector2(b.stand_x,b.stand_y))
  var hit=cycle.step(b)
  if cycle.serial==5:
   assert(cycle.kind=="stomp" and cycle.ticks_left==47)
   break
  if tick==0: assert(cycle.ticks_left==71)
  if hit:
   assert(cycle.phase==Cycle.Phase.ACTIVE)
   hits.append(cycle.kind)
  assert(cycle.zones.is_empty()==(cycle.phase==Cycle.Phase.RECOVERY))
  trace.append([cycle.phase,cycle.kind,cycle.ticks_left,cycle.zones.duplicate(true),hit])
 assert(cycle.serial==5)
 assert(hits==([] if dodge else ["stomp","missiles","laser","pound"]))
 return [inputs,trace]

func _init():
 for n in 12:
  for dodge in [false,true]:
   var run=simulate(n,dodge)
   assert(run==simulate(n,dodge,run[0]))
 var b=Battle.new(0,true)
 var cycle=Cycle.new(123)
 b.boss_max=300
 for hp in [300,200,100]:
  b.boss=hp
  var seen:={}
  for i in 900:
   cycle.step(b)
   seen[cycle.kind]=true
  assert(seen.size()==5-hp/100)
 # The shock wave leaves one slot open and covers everything else.
 for n in 40:
  var pounding=Cycle.new(n,[Cycle.DREADNOUGHT[3]])
  pounding.step(b)
  var covered:=0.0
  for zone in pounding.zones:
   assert(zone.rect.size.x>0)
   covered+=zone.rect.size.x
  assert(absf(covered+Cycle.SLOT-Cycle.WIDTH)<.01)
 print("Four attacks matched across 24 input replays, gap escapes, single hits and health thresholds.")
 quit()
