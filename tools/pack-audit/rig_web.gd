extends Node2D
@export var save_records:=false
const Game=preload("res://src/main.gd")
const Battle=preload("res://src/battle.gd")

func _ready():
 var start:=Time.get_ticks_usec()
 var scene=load("res://stage/bridge.gd").new()
 var loaded:=Time.get_ticks_usec()
 add_child(scene)
 var built:=Time.get_ticks_usec()
 var lean:bool=scene.feet.model.has_meta("film_rig_only")
 print("CPU setup ",JSON.stringify([lean,loaded-start,built-loaded]))
 var frames:=[]
 var poses:=[]
 for pilot in 2:
  var runner=Game.Formation.new()
  var battle=Battle.new(pilot)
  var rig=scene.feet if pilot==0 else scene.nyx_feet
  var film=scene.film if pilot==0 else scene.nyx_film
  if rig.model.find_children("*","MeshInstance3D",true,false).is_empty()!=lean:
   print("CPU FAIL geometry")
   return
  var x:=270.0
  scene.sync(battle,x,runner)
  for goal in [270,76,464,270]:
   runner.goal=goal
   for tick in 20:
    battle.time+=1.0/60
    x=runner.run(x,1.0/60)
    scene.follow(x,1.0/60)
    scene.sync(battle,x,runner)
    poses.append(hash([rig.spine.global_transform,rig.legs[0].foot.global_transform,
     rig.legs[1].foot.global_transform,scene.muzzle(x,pilot),film.quad.global_transform,film.state]))
   await RenderingServer.frame_post_draw
   if frames.is_empty(): print("CPU first ",Time.get_ticks_usec()-start)
   var image:=get_viewport().get_texture().get_image()
   if image.is_empty() or rig.model.visible or not film.quad.is_visible_in_tree():
    print("CPU FAIL visibility ",pilot)
    return
   frames.append(hash(image.get_data()))
 print("CPU poses ",JSON.stringify(poses))
 print("CPU frames ",JSON.stringify(frames))
 print("CPU DONE")
