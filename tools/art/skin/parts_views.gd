extends SceneTree
# Photographs a part from four sides into one picture (front, his right, back, his left) for the painter.
# PART = file, OUT = folder, NAME = name. Prints nothing but "done", writes NAME-3d.png and NAME.json with the cameras.
func _init(): go()
func go():
 var doc:=GLTFDocument.new()
 var state:=GLTFState.new()
 doc.append_from_file(OS.get_environment("PART"),state)
 var thing:Node3D=doc.generate_scene(state)
 var side:=1024
 var out:=Image.create(side*2,side*2,false,Image.FORMAT_RGB8)
 var eye:=SubViewport.new()
 eye.size=Vector2i(side,side)
 eye.own_world_3d=true
 eye.msaa_3d=Viewport.MSAA_4X
 eye.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(eye)
 var world:=Node3D.new()
 eye.add_child(world)
 world.add_child(thing)
 var shape:MeshInstance3D=thing.find_children("*","MeshInstance3D",true,false)[0]
 var look:=ShaderMaterial.new()
 var code:=Shader.new()
 code.code="shader_type spatial; render_mode unshaded, cull_disabled; varying vec3 n; void vertex(){ n=mat3(MODEL_MATRIX)*NORMAL; } void fragment(){ float l=dot(normalize(n),normalize((INV_VIEW_MATRIX*vec4(-.35,.55,.75,0.)).xyz)); ALBEDO=pow(COLOR.rgb,vec3(1.6))*mix(.45,1.35,clamp(l*.6+.45,0.,1.)); }"
 look.shader=code
 shape.material_override=look
 var env:=WorldEnvironment.new()
 env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR
 env.environment.background_color=Color.WHITE
 world.add_child(env)
 var box:=shape.mesh.get_aabb()
 var middle:=box.get_center()
 var wide:float=maxf(box.size.y,maxf(box.size.x,box.size.z))*1.16
 var cam:=Camera3D.new()
 world.add_child(cam)
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.size=wide
 cam.near=.01
 cam.far=30
 cam.current=true
 var views:=[]
 for i in 12: await process_frame
 for k in 4:
  var from:=Vector3(0,sin(.24),cos(.24)).rotated(Vector3.UP,k*PI/2)
  cam.position=middle+from*8
  cam.look_at(middle)
  for i in 8: await process_frame
  var shot:=eye.get_texture().get_image()
  shot.convert(Image.FORMAT_RGB8)
  out.blit_rect(shot,Rect2i(0,0,side,side),Vector2i(k%2*side,k/2*side))
  var b:=cam.global_basis
  views.append([[b.x.x,b.x.y,b.x.z],[b.y.x,b.y.y,b.y.z],[b.z.x,b.z.y,b.z.z]])
 var name:=OS.get_environment("NAME")
 out.save_png(OS.get_environment("OUT")+"/"+name+"-3d.png")
 var f:=FileAccess.open(OS.get_environment("OUT")+"/"+name+".json",FileAccess.WRITE)
 f.store_string(JSON.stringify({"middle":[middle.x,middle.y,middle.z],"wide":wide,"views":views}))
 f.close()
 print("done")
 quit()
