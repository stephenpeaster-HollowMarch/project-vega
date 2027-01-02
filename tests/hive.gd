extends SceneTree
const Battle=preload("res://src/battle.gd")
const Cycle=preload("res://src/attack_cycle.gd")
const Formation=preload("res://src/formation.gd")
# SWIFT=1 runs the shorter warnings of Medium and Hard, with a quicker player.
var swift:=OS.get_environment("SWIFT")=="1"
var REACT:=.30 if swift else .45

# The Queen's big set: each move can be escaped from anywhere, hits whoever
# ignores it and warns for two seconds. Drones can be shot down.
func fight(move:int,seed_value:int,dodge:bool,level:int,shoots:bool)->Dictionary:
 var b:=Battle.new(0,true)
 b.swift=swift
 b.advance_stage()
 b.hive=true
 b.preview=true
 b.only_move=move
 b.level=level
 b.recruits=100
 b.boss_max=1000000
 b.boss=1000000
 b.time=100+seed_value*.37
 b.boss_at=b.time-10
 b.boss_y=400
 b.volley=INF
 b.stand_x=[Formation.MIN_X,Formation.MAX_X,270.0,160.0][seed_value%4]
 var f:=Formation.new()
 f.row=[628.0,731.0,790.0][seed_value%3]
 b.stand_y=f.row
 var out:={"hits":0,"moves":0,"least":INF,"downed":0}
 var was:=false
 for tick in 60*16:
  b.health=5
  b.wounds=0
  b.recruits=100
  b.volley=INF if not shoots else b.volley
  b.stage_from=INF
  f.goal=b.stand_x
  f.goal_row=f.row
  var here:=Vector2(b.stand(),b.stand_y)
  if b.special_on and b.special.serial>0 and dodge:
   var known:float=(b.special.warned-b.special.ticks_left)/60.0 if b.special.phase==Cycle.Phase.WARNING else 9.0
   if known>REACT and b.special.covers(here,b):
    var to:Vector2=b.special.refuge(here)
    f.goal=to.x
    f.goal_row=to.y
  f.step(1.0/60,b.nearest_row())
  b.stand_x=f.run(b.stand_x,1.0/60)
  b.stand_y=f.row
  if shoots and b.special_on and tick%6==0 and b.special.intercept(b.stand()): out.downed+=1
  b.tick(1.0/60)
  assert(b.result=="",b.result)
  if b.wounds>0: out.hits+=1
  if b.special_on and not was: out.least=minf(out.least,b.special.warned/60.0 if b.special.serial>0 else INF)
  if was and not b.special_on: out.moves+=1
  was=b.special_on
 return out

func _init():
 var shortest:=INF
 for move in 3:
  for level in 3:
   var moves:=0
   var idle:=0
   for seed_value in 12:
    var quick:=fight(move,seed_value,true,level,false)
    assert(quick.moves>=2,str([move,level,quick]))
    assert(quick.hits==0,"%d %d %d hit %d"%[move,level,seed_value,quick.hits])
    shortest=minf(shortest,quick.least)
    var still:=fight(move,seed_value,false,level,false)
    idle+=still.hits
    moves+=still.moves
   printerr("so far: move %d of 3, level %d of 3"%[move+1,level+1]) # a sign of life: stopped by the clock, it says how far it came (Wren, Relay 1417)
   assert(idle>=moves-12,"standing still must hurt: %d of %d"%[idle,moves])
 var shot:=fight(2,2,false,1,true)
 assert(shot.downed>0 and shot.hits==0,str(shot))
 # Recordings from before keep her old blow, and only she has the set.
 var old:=Battle.new(0,true)
 assert(not old.hive and not old.sky())
 old.hive=true
 assert(not old.sky())
 for entry in Cycle.SKY: assert(entry.warn>=120)
 # How long she really had, not what the table says: it was measured here and never looked at (Ember by reading, Relay 1329).
 print("shortest warning ",snappedf(shortest,.01)," s")
 assert(shortest>=(1.6 if swift else 2.0) and shortest<9,"a warning of only %.2f s"%shortest)
 print("Passed sky dive, acid rain and laser drones: fair, dodgeable, drones can be shot.")
 quit()
