extends SceneTree
# His model from every side, plain, for the reference sheet.
func _init(): call_deferred("run")
func run():
 var out:=OS.get_cmdline_user_args()[0]
 var view:=SubViewport.new(); view.size=Vector2i(1200,1000); view.own_world_3d=true; view.render_target_update_mode=SubViewport.UPDATE_ALWAYS; view.msaa_3d=Viewport.MSAA_4X; root.add_child(view)
 var world:=Node3D.new(); view.add_child(world)
 var model:Node3D=load("res://stage/dreadnought.glb").instantiate(); world.add_child(model)
 await process_frame
 var box:=AABB(); var first:=true
 var tex:Texture2D
 for file in DirAccess.get_files_at("res://stage"):
  if file.begins_with("dreadnought_parts_Color") and file.ends_with(".jpg"): tex=load("res://stage/"+file)
 for m in model.find_children("*","MeshInstance3D",true,false):
  var bb:AABB=m.global_transform*m.get_aabb()
  box=bb if first else box.merge(bb); first=false
  var c:=StandardMaterial3D.new(); c.albedo_texture=tex; c.roughness=1; c.diffuse_mode=BaseMaterial3D.DIFFUSE_TOON
  m.material_override=c
 print("stage box ",box)
 var env:=WorldEnvironment.new(); env.environment=Environment.new(); env.environment.background_mode=Environment.BG_COLOR; env.environment.background_color=Color("dfe3e8"); env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color=Color.WHITE; env.environment.ambient_light_energy=.62; world.add_child(env)
 var sun:=DirectionalLight3D.new(); sun.light_energy=.62; world.add_child(sun)
 var cam:=Camera3D.new(); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.size=maxf(box.size.y,maxf(box.size.x,box.size.z))*1.0; world.add_child(cam); cam.current=true
 var mid:=box.get_center()
 for k in 8:
  var a:=k*TAU/8
  cam.position=mid+Vector3(sin(a),0,cos(a))*20*maxf(1,box.size.y); cam.far=400; cam.look_at(mid)
  sun.rotation=Vector3(-.75,a+.35,0)
  for j in 4: await process_frame
  await RenderingServer.frame_post_draw
  view.get_texture().get_image().save_png(out+"/turn%d.png"%k)
 print("stage ok"); quit()
