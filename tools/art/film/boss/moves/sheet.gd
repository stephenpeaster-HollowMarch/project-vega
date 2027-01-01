extends SceneTree
# The key poses side by side, seen by the camera of the game. args: none
const Moves=preload("res://tests/moves.gd")
func _init(): call_deferred("run")
func run():
 var world:=Node3D.new(); root.add_child(world)
 var env:=WorldEnvironment.new(); env.environment=Environment.new(); env.environment.background_mode=Environment.BG_COLOR; env.environment.background_color=Color(.80,.80,.80); env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color=Color(.30,.30,.36); world.add_child(env)
 var sun:=DirectionalLight3D.new(); sun.rotation_degrees=Vector3(-48,-38,0); sun.light_energy=.62; sun.shadow_enabled=true; world.add_child(sun)
 var floor:=MeshInstance3D.new(); var plane:=PlaneMesh.new(); plane.size=Vector2(60,60); floor.mesh=plane; var gray:=StandardMaterial3D.new(); gray.albedo_color=Color(.66,.64,.62); floor.material_override=gray; world.add_child(floor)
 for i in 13:
  var line:=MeshInstance3D.new(); var box:=BoxMesh.new(); box.size=Vector3(30,.01,.03); line.mesh=box; line.position=Vector3(0,.005,-6+i); var dark:=StandardMaterial3D.new(); dark.albedo_color=Color(.5,.48,.46); line.material_override=dark; world.add_child(line)
 var skin:=StandardMaterial3D.new(); skin.albedo_color=Color(.62,.62,.68); skin.diffuse_mode=BaseMaterial3D.DIFFUSE_TOON; skin.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
 var boss:=Node3D.new(); world.add_child(boss)
 var him=Moves.new(boss,3.0,skin)
 var cam:=Camera3D.new(); world.add_child(cam); cam.fov=34; cam.look_at_from_position(Vector3(0,3.4,8.6),Vector3(0,1.25,0)); cam.current=true
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.content_scale_size=Vector2i.ZERO
 root.size=Vector2i(480,480)
 root.msaa_3d=Viewport.MSAA_4X
 var out:=OS.get_environment("OUT"); DirAccess.make_dir_recursive_absolute(out)
 var what:=OS.get_environment("MOVE") if OS.has_environment("MOVE") else "sweep"
 var keys:Array=Moves.charge() if what=="charge" else Moves.chop() if what=="chop" else Moves.sweep()
 for i in keys.size():
  him.pose(keys[i][0])
  for k in 3: await process_frame
  root.get_texture().get_image().save_png("%s/k%d.png"%[out,i])
 if OS.get_cmdline_user_args().size()>0:
  for f in Moves.length(keys):
   him.pose(Moves.at(keys,f))
   await process_frame
   await process_frame
   root.get_texture().get_image().save_jpg("%s/f%03d.jpg"%[out,f],.9)
 print("done ",Moves.length(keys)); quit()
