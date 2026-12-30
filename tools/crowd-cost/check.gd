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
 for i in 2048: b.threats.append(490.0-370.0*i/2048)
 b.foes.enlist(0,7,4000)
 b.foes.enlist(1,7,4000)
 b.foes.active[0].y=390
 b.foes.active[1].y=475
 b.obstacle.begin(2,b.time-3.5,2)
 for i in 120: formation.follow(270,b.recruits)
 s.sync(b,270,formation)
 var counts:=[b.stage,s.swarm.visible_instance_count,s.allies.visible_instance_count,
  s.troops.batch.visible_instance_count,s.goods.visible_instance_count,s.barrier.root.visible]
 print("CPU fixture ",JSON.stringify(counts))
 if counts!=[2,2048,24,2,20,true]:
  print("CPU FAIL fixture")
  return
 var current:ShaderMaterial=s.march
 var plain:ShaderMaterial=current.duplicate()
 plain.set_shader_parameter("sheet",s.first_army)
 var legacy:=ShaderMaterial.new()
 legacy.shader=preload("res://stage/legacy.gdshader")
 legacy.render_priority=current.render_priority
 for key in ["sheet","clock","newest","friendly","recoil","surge","well","weak","lamp_count","lamp_tints","lamps"]:
  var value=plain.get_shader_parameter(key)
  if value!=null: legacy.set_shader_parameter(key,value)
 legacy.set_shader_parameter("swarm",2.0)
 if current.get_shader_parameter("sheet")!=s.troops.MARCHES[2]:
  print("CPU FAIL wave sheet")
  return
 var materials:=[legacy,plain,current]
 var refs:={}
 for block in range(-4,24):
  var times:=[0,0,0]
  for step in 3:
   var mode:=posmod(block/2+(step if block%2==0 else 2-step),3)
   var start:=Time.get_ticks_usec()
   s.swarm.mesh.surface_set_material(0,materials[mode])
   await RenderingServer.frame_post_draw
   var image:=get_viewport().get_texture().get_image()
   times[mode]=Time.get_ticks_usec()-start
   if block>=0:
    var pixels:=hash(image.get_data())
    if image.is_empty() or (refs.has(mode) and refs[mode]!=pixels):
     print("CPU FAIL unstable frame ",block," ",mode)
     return
    refs[mode]=pixels
  if block>=0: print("CPU block ",JSON.stringify(times))
 if refs[0]==refs[1] or refs[1]==refs[2] or refs[0]==refs[2]:
  print("CPU FAIL duplicate output")
  return
 print("CPU hashes ",JSON.stringify([refs[0],refs[1],refs[2]]))
 print("CPU DONE")
