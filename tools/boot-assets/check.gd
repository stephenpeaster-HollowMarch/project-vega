extends Node2D
@export var save_records:=false

func _ready():
 var resources:=[]
 var loads:={}
 for name in ["dreadnought_parts.glb","dreadnought.glb","queen.glb","thresher.glb","walker.glb","runner.glb","vega.glb","nyx.glb","cannon.glb","goods.png","turns.png","island.png","allies_hit.png","allies.png","raiders.png","barriers.png","join.png","siege.png","power_icons.png","bridge.gd"]:
  if name=="cannon.glb" and not ResourceLoader.exists("res://stage/"+name): continue
  var start:=Time.get_ticks_usec()
  var resource=load("res://stage/"+name)
  loads[name]=Time.get_ticks_usec()-start
  if not resource:
   print("CPU FAIL ",name)
   return
  resources.append(resource)
 print("CPU loads ",JSON.stringify(loads))
 var stage=resources.back().new()
 add_child(stage)
 for child in stage.get_children():
  if child is Node3D and child!=stage.boss and child!=stage.cam and not child is Light3D:
   child.hide()
 stage.boss.show()
 stage.boss.position=stage.world(270,540)
 var material=stage.debris[0].mesh.surface_get_material(0)
 if material.normal_enabled or material.metallic_texture or material.roughness_texture or not material.albedo_texture:
  print("CPU FAIL material")
  return
 var prints:=[]
 for i in 6:
  stage.titan.pose(.2*i,.3*i,.1,.2,.1)
  if i>=3:
   stage.boss.hide()
   stage.breakup(.12*(i-2))
  await RenderingServer.frame_post_draw
  var image:=get_viewport().get_texture().get_image()
  if image.is_empty() or prints.has(hash(image.get_data())):
   print("CPU FAIL frame ",i)
   return
  prints.append(hash(image.get_data()))
 print("CPU frames ",JSON.stringify(prints))
 print("CPU DONE")
