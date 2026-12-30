extends SceneTree
const Battle=preload("res://src/battle.gd")
const Cycle=preload("res://src/attack_cycle.gd")
const Formation=preload("res://src/formation.gd")
# SWIFT=1 runs the shorter warnings of Medium and Hard, with a quicker player.
var swift:=OS.get_environment("SWIFT")=="1"
var REACT:=.30 if swift else .45

# The Dreadnought's long-range set: every move can be escaped from anywhere on
# the road, hits whoever ignores it, leaves two seconds to react and never
# overlaps with another attack.
func fight(move:int,seed_value:int,dodge:bool,level:int)->Dictionary:
 var b:=Battle.new(0,true)
 b.swift=swift
 b.preview=true
 b.only_move=move
 b.level=level
 b.recruits=100
 b.boss_max=1000000
 b.boss=1000000
 b.boss_at=-10
 b.boss_y=400
 b.time=60+seed_value*.37
 b.volley=INF
 b.stand_x=[Formation.MIN_X,Formation.MAX_X,270.0,160.0][seed_value%4]
 var f:=Formation.new()
 f.row=[628.0,731.0,790.0][seed_value%3]
 b.stand_y=f.row
 var moves:=0
 var hits:=0
 var least:=INF
 var marked:={}
 var quiet:=INF
 var ended:=-10.0
 var was:=false
 for tick in 60*18:
  b.health=5
  b.wounds=0
  b.recruits=100
  b.volley=INF
  b.stage_from=INF
  var here:=Vector2(b.stand(),b.stand_y)
  f.goal=b.stand_x
  f.goal_row=f.row
  if dodge and b.special_on and b.special.serial>0:
   var cycle=b.special
   var known:float=(cycle.warned-cycle.ticks_left)/60.0 if cycle.phase==Cycle.Phase.WARNING else 9.0
   if known>REACT and cycle.covers(here,b):
    var to:Vector2=cycle.refuge(here)
    f.goal=to.x
    f.goal_row=to.y
  f.step(1.0/60,b.nearest_row())
  b.stand_x=f.run(b.stand_x,1.0/60)
  b.stand_y=f.row
  var before:int=b.wounds
  b.tick(1.0/60)
  if b.wounds>before:
   hits+=1
  if b.special_on and not was: quiet=minf(quiet,b.time-ended)
  if was and not b.special_on:
   ended=b.time
   moves+=1
  was=b.special_on
  assert(not (b.special_on and b.strike_left>0),"two attacks at once")
  if b.special_on and b.special.serial>0:
   var cycle=b.special
   if cycle.kind=="volley":
    for shot in cycle.shots: least=minf(least,(shot.lands-shot.fired)/60.0)
   elif cycle.phase==Cycle.Phase.WARNING: least=minf(least,cycle.warned/60.0)
 return {"moves":moves,"hits":hits,"least":least,"quiet":quiet}

func _init():
 # One move per run when a number is given, so the three can run side by side.
 var only:=OS.get_cmdline_user_args()
 for move in 3:
  if only and int(only[0])!=move: continue
  var total:=0
  var struck:=0
  for level in 3:
   for seed_value in 12:
    var run:=fight(move,seed_value,true,level)
    assert(run.moves>=2,str(run))
    assert(run.hits==0,"move %d seed %d level %d %s"%[move,seed_value,level,run])
    assert(swift or run.least>=(1.4 if move==2 else 2.0),str(run))
    assert(run.quiet>=1.0,str(run))
    total+=run.moves
   struck+=fight(move,level,false,level).hits
  assert(struck>=3)
  print(["missile rain","visor laser","cannon volley"][move]," escaped ",total," times, standing still hit ",struck)
 print("Passed escapes, warnings, breathing room and one danger at a time.")
 quit()
