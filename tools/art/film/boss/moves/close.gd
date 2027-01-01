extends SceneTree
# Him close up in a few poses, fully dressed, as the game's camera sees him.
const Moves=preload("res://tests/moves.gd")
func _init(): call_deferred("run")
func run():
 var eye:=SubViewport.new()
 eye.size=Vector2i(950,950)
 eye.own_world_3d=true
 eye.msaa_3d=Viewport.MSAA_4X
 eye.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(eye)
 var world:=Node3D.new()
 eye.add_child(world)
 var env:=WorldEnvironment.new()
 env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR
 env.environment.background_color=Color(.74,.75,.77)
 world.add_child(env)
 var boss:=Node3D.new()
 world.add_child(boss)
 var him=Moves.new(boss,3.0,Moves.painted(OS.get_environment("SKIN")))
 var cam:=Camera3D.new()
 world.add_child(cam)
 cam.fov=30
 cam.current=true
 var out:=OS.get_environment("OUT")
 DirAccess.make_dir_recursive_absolute(out)
 var sweep:Array=Moves.sweep()
 var chop:Array=Moves.chop()
 var n:=0
 for shot in [[sweep,0,Vector3(0,3.2,8.4),Vector3(0,1.35,0)],[sweep,0,Vector3(4.6,2.2,4.2),Vector3(.5,1.5,0)],[sweep,2,Vector3(0,3.2,8.4),Vector3(0,1.35,0)],[chop,2,Vector3(0,3.4,8.4),Vector3(0,1.9,0)],[sweep,5,Vector3(0,3.2,8.4),Vector3(0,1.35,0)],[sweep,6,Vector3(0,3.2,8.4),Vector3(0,1.35,0)]]:
  him.pose(shot[0][shot[1]][0])
  cam.look_at_from_position(shot[2],shot[3])
  for k in 6: await process_frame
  eye.get_texture().get_image().save_png("%s/c%d.png"%[out,n])
  n+=1
 print("done")
 quit()
