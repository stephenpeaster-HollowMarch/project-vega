extends SceneTree
# Photographs boss 1 in his rest pose, flat light, straight from six sides and two from above. Each photo is painted over sharply
# from the approved sheet and then laid back on to the body (bake.py). Run with OUT=<folder> in a stage that has the models.
const SIDES:={"front":[0,0],"back":[180,0],"left":[90,0],"right":[-90,0],"front_up":[0,42],"back_up":[180,42],"front_down":[0,-40],"under":[0,-82]}
func _init(): call_deferred("run")
func run():
 var world:=Node3D.new(); root.add_child(world)
 var env:=WorldEnvironment.new(); env.environment=Environment.new(); env.environment.background_mode=Environment.BG_COLOR; env.environment.background_color=Color(.5,.5,.5); world.add_child(env)
 var model:Node3D=load("res://stage/dreadnought.glb").instantiate(); world.add_child(model)
 for p in model.find_children("*","AnimationPlayer",true,false): p.queue_free()
 var skeleton:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]; skeleton.reset_bone_poses()
 # In the sword phase the right cannon is torn off. What stands there is the stump (modelled and painted on its own).
 if OS.has_environment("BARE"): skeleton.set_bone_pose_scale(skeleton.find_bone("mixamorig_RightHand"),Vector3.ONE*.02)
 # LOWER=1: both cannons hang down in front of his thighs, as in his approved view from behind. Held forward they hide behind the forearms,
 # and the forearms look like fists from there.
 if OS.has_environment("LOWER"):
  for side in ["Left","Right"]:
   var fore:=skeleton.find_bone("mixamorig_%sForeArm"%side)
   var at:=skeleton.get_bone_global_pose(fore)
   var to:=(skeleton.get_bone_global_pose(skeleton.find_bone("mixamorig_%sHand"%side)).origin-at.origin).normalized()
   var up:=(skeleton.global_basis.inverse()*Vector3.UP).normalized()
   var ahead:=(skeleton.global_basis.inverse()*Vector3.RIGHT).normalized()
   var out:=(at.origin-skeleton.get_bone_global_pose(skeleton.find_bone("mixamorig_Hips")).origin)
   out=(out-up*out.dot(up)-ahead*out.dot(ahead)).normalized()
   skeleton.set_bone_global_pose(fore,Transform3D(Basis(Quaternion(to,(ahead*-.28-up+out*.16).normalized()))*at.basis,at.origin))
 var parts:Node3D=load("res://stage/dreadnought_parts.glb").instantiate()
 var from:MeshInstance3D=parts.find_children("*","MeshInstance3D",true,false)[0]
 var flat:=StandardMaterial3D.new(); flat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; flat.albedo_texture=ImageTexture.create_from_image(Image.load_from_file(OS.get_environment("SKIN"))) if OS.has_environment("SKIN") else from.mesh.surface_get_material(0).albedo_texture; flat.cull_mode=BaseMaterial3D.CULL_DISABLED
 var shape:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]; shape.material_override=flat
 var box:AABB=shape.global_transform*shape.mesh.get_aabb()
 print("box ",box.position," ",box.size)
 var middle:=box.get_center(); var wide:float=maxf(box.size.y,box.size.z)*1.07
 var cam:=Camera3D.new(); world.add_child(cam); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.size=wide; cam.near=.01; cam.far=20; cam.current=true
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED; root.content_scale_size=Vector2i.ZERO; root.size=Vector2i(1536,1536); root.msaa_3d=Viewport.MSAA_4X
 var out:=OS.get_environment("OUT"); DirAccess.make_dir_recursive_absolute(out); var book:={"middle":[middle.x,middle.y,middle.z],"wide":wide,"views":{}}
 # HEAD=1: one picture of the head alone, large, for a sharp face. It carries its own middle and width (bake.py).
 var sides:Dictionary=SIDES if not OS.has_environment("HEAD") else {"head":[0,4]}
 # SHEET=1: the five sides of a reference sheet, seen from a little above like in his approved sheet (January 1)
 if OS.has_environment("SHEET"): sides={"front":[0,2],"quarter":[-38,2],"side":[-90,2],"quarter_back":[-142,2],"back":[180,2],"quarter_left":[38,2],"side_left":[90,2]}
 if OS.has_environment("HEAD"):
  var bone:=skeleton.find_bone("mixamorig_Head")
  middle=skeleton.global_transform*skeleton.get_bone_global_pose(bone).origin+Vector3.UP*box.size.y*.060
  wide*=.30
  cam.size=wide
 for name in sides:
  var turn:=Basis(Vector3.UP,deg_to_rad(sides[name][0]+90))*Basis(Vector3.RIGHT,-deg_to_rad(sides[name][1]))
  cam.global_transform=Transform3D(turn,middle+turn.z*wide*2)
  for i in 3: await process_frame
  root.get_texture().get_image().save_png("%s/%s.png"%[out,name])
  book.views[name]=[[turn.x.x,turn.x.y,turn.x.z],[turn.y.x,turn.y.y,turn.y.z],[turn.z.x,turn.z.y,turn.z.z],[middle.x,middle.y,middle.z],wide]
 FileAccess.open(out+"/views.json",FileAccess.WRITE).store_string(JSON.stringify(book)); print("done"); quit()
