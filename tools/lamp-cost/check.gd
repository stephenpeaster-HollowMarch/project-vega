extends Node2D
@export var save_records:=false
const Game=preload("res://src/main.gd")
const Battle=preload("res://src/battle.gd")
const CASES:=["zero","four","eight","crowd","troop","goods","film","barrier"]

func _ready():
 var s=load("res://stage/bridge.gd").new()
 add_child(s)
 var b=Battle.new(0,true)
 b.hazards=true
 b.fierce=true
 b.advance_stage()
 b.cleared_at=-60
 b.stage_from=0
 b.time=8
 b.recruits=300
 b.powers.offers.clear()
 for i in 2048: b.threats.append(490.0-370.0*i/2048)
 b.foes.enlist(0,b.time-1,4000,310.0,0)
 b.foes.enlist(1,b.time-1,4000,390.0,1)
 # Lane-specific enlist starts both at the fort. Advance them into the lit area.
 b.foes.active[0].y=390
 b.foes.active[1].y=475
 b.obstacle.begin(1,b.time-5.5,2)
 var formation=Game.Formation.new()
 for i in 120: formation.follow(270,b.recruits)
 s.sync(b,270,formation)
 var counts:=[s.swarm.visible_instance_count,s.allies.visible_instance_count,
  s.troops.batch.visible_instance_count,s.goods.visible_instance_count,s.barrier.root.visible]
 print("CPU fixture ",JSON.stringify(counts))
 if counts[0]!=2048 or counts[1]!=s.ALLIES_SHOWN or counts[2]!=2 or counts[3]<1 or not counts[4]:
  print("CPU FAIL fixture")
  return
 if DisplayServer.get_name()=="headless":
  for mesh in [s.swarm.mesh,s.allies.mesh,s.troops.batch.mesh,s.goods.mesh,s.film.quad.mesh,s.barrier.body.mesh]:
   print("CPU mesh ",mesh.surface_get_array_len(0)," indices ",mesh.surface_get_array_index_len(0))
  get_tree().quit()
  return
 var groups:={"crowd":[s.march,s.support],"troop":s.troops.inks,"goods":[s.goods_paint],
  "film":[s.film.paint,s.nyx_film.paint],"barrier":[s.barrier.paint]}
 var paints:=[]
 for group in groups.values(): paints.append_array(group)
 s.siege.fires.clear()
 s.siege.tints.clear()
 for foe in b.foes.active:
  s.siege.burn(s.foe_world(foe.x,foe.y),16,1.2,s.lamps.CORES[1])
 for i in 6:
  s.siege.burn(s.actor_world(200+140*(i%2),500+45*(i/2)),12,1.2,s.lamps.CORES[i%3])
 s.siege.light_up(paints)
 var fingerprints:={}
 for block in range(-2,12):
  var times:={}
  for step in CASES.size():
   var name:String=CASES[posmod(block*3+(step if block%2==0 else -step),CASES.size())]
   var start:=Time.get_ticks_usec()
   for group in groups:
    var lights:=4 if name=="four" else 8 if name=="eight" or name==group else 0
    for ink in groups[group]: ink.set_shader_parameter("lamp_count",lights)
   await RenderingServer.frame_post_draw
   var image:=get_viewport().get_texture().get_image()
   times[name]=Time.get_ticks_usec()-start
   if image.is_empty():
    print("CPU FAIL readback")
    return
   if block==-1: fingerprints[name]=hash(image.get_data())
  if block>=0: print("CPU block ",JSON.stringify(times))
 print("CPU pixels ",JSON.stringify(fingerprints))
 print("CPU DONE")
