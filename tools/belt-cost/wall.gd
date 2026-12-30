extends Node2D
@export var save_records:=false
const Game=preload("res://src/main.gd")
const Battle=preload("res://src/battle.gd")
var s
var b=Battle.new(0,true)
var formation=Game.Formation.new()
func _ready():
 s=load("res://stage/bridge.gd").new()
 add_child(s)
 b.hazards=true
 b.fierce=true
 b.drops=true
 for i in 2: b.advance_stage()
 b.cleared_at=-60
 b.stage_from=0
 b.time=8
 b.recruits=300
 b.powers.offers.clear()
 for i in 2048: b.threats.append(585.0-465.0*i/2048)
 b.foes.enlist(0,7,4000)
 b.foes.enlist(1,7,4000)
 b.foes.active[0].y=390
 b.foes.active[1].y=475
 b.powers.owned[Battle.Powers.BARRICADE]=1
 b.powers.wall=Battle.Powers.WALL_HP*.65
 for i in 120: formation.follow(270,b.recruits)
 s.wall.up_at=b.time-1
 s.wall.stood=true
 for warm in 6: s.sync(b,270,formation)
 var panes:=[]
 for part in s.wall.root.get_children():
  if part.material_override==s.wall.light: panes.append(part)
 var counts:=[s.swarm.visible_instance_count,s.allies.visible_instance_count,panes.size(),s.wall.ground.get_child_count(),s.wall_hits(b).size()]
 print("CPU counts ",JSON.stringify(counts))
 if counts!=[2048,24,4,6,6] or not s.wall.root.visible or s.wall.root.scale!=Vector3.ONE or s.wall.glow<=0:
  print("CPU FAIL wall")
  return
 for i in range(-4,16):
  for j in 4:
   var mask:=posmod(i+(j if i%2==0 else -j),4)
   for pane in panes: pane.visible=bool(mask&1)
   s.wall.ground.visible=bool(mask&2)
   var start:=Time.get_ticks_usec()
   await RenderingServer.frame_post_draw
   var image:=get_viewport().get_texture().get_image()
   var elapsed:=Time.get_ticks_usec()-start
   if i>=0: print("CPU wall ",JSON.stringify([i,mask,elapsed,hash(image.get_data())]))
 print("CPU DONE")
