extends SceneTree
# Bakes the allied rifleman: one firing row and one running row, each with a
# rifle in view, and prints where the muzzle lands in the cell.
# args: rigged.glb outdir
const TALL:=384
const WIDE:=288
const FRAMES:=8
func _init(): call_deferred("run")
func load_glb(p):
 var d=GLTFDocument.new(); var s=GLTFState.new(); assert(d.append_from_file(p,s)==OK); return d.generate_scene(s)
func block(parent,size,at,tint,glow:=false):
 var m=MeshInstance3D.new(); var b=BoxMesh.new(); b.size=size; m.mesh=b; m.position=at
 var p=StandardMaterial3D.new(); p.albedo_color=tint; p.metallic=.4; p.roughness=.45
 if glow: p.emission_enabled=true; p.emission=tint; p.emission_energy_multiplier=1.6
 m.material_override=p; parent.add_child(m)
func rifle()->Node3D:
 var r=Node3D.new(); var dark=Color("2b303b"); var mid=Color("596273"); var cyan=Color("57e6ff")
 block(r,Vector3(.055,.085,.24),Vector3(0,0,-.02),dark)
 block(r,Vector3(.045,.07,.13),Vector3(0,-.015,.15),mid)
 block(r,Vector3(.036,.036,.24),Vector3(0,.018,-.25),mid)
 block(r,Vector3(.052,.052,.05),Vector3(0,.018,-.375),dark)
 block(r,Vector3(.03,.045,.11),Vector3(0,.068,-.02),dark)
 block(r,Vector3(.034,.014,.13),Vector3(0,.099,-.02),cyan,true)
 block(r,Vector3(.060,.012,.18),Vector3(0,.022,-.03),cyan,true)
 block(r,Vector3(.034,.10,.045),Vector3(0,-.075,.03),dark)
 return r
func run():
 var a=OS.get_cmdline_user_args()
 var vp=SubViewport.new(); vp.size=Vector2i(TALL*2,TALL*2); vp.transparent_bg=true; vp.msaa_3d=Viewport.MSAA_8X; vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS; vp.own_world_3d=true; root.add_child(vp)
 var env=Environment.new(); env.background_mode=Environment.BG_COLOR; env.background_color=Color(0,0,0,0); env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color=Color("cfdcf2"); env.ambient_light_energy=.62
 var we=WorldEnvironment.new(); we.environment=env; vp.add_child(we)
 for l in [[Vector3(-48,-38,0),1.25,Color("fff1dc")],[Vector3(-20,150,0),.7,Color("9fd0ff")]]:
  var s=DirectionalLight3D.new(); s.rotation_degrees=l[0]; s.light_energy=l[1]; s.light_color=l[2]; vp.add_child(s)
 var piv=Node3D.new(); vp.add_child(piv)
 var n=load_glb(a[0]); piv.add_child(n)
 var sk:Skeleton3D=n.find_children("*","Skeleton3D",true,false)[0]
 var ap:AnimationPlayer=n.find_children("*","AnimationPlayer",true,false)[0]
 # Taller than one body, so helmets never leave the cell mid-stride.
 var span=1.22; var pitch=deg_to_rad(14.0)
 var cam=Camera3D.new(); vp.add_child(cam); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.size=span; cam.far=50
 cam.rotation.x=-pitch; cam.position=Vector3(0,span*(.5-.094)/cos(pitch),0)+Vector3(0,sin(pitch),cos(pitch))*10
 var hand=sk.find_bone("mixamorig_RightHand"); var arm=sk.find_bone("mixamorig_RightArm"); var hips=sk.find_bone("mixamorig_Hips")
 var gun=rifle(); vp.add_child(gun)
 var out=Image.create(WIDE*FRAMES,TALL*2,false,Image.FORMAT_RGBA8)
 for m in n.find_children("*","MeshInstance3D",true,false):
  var mat=m.mesh.surface_get_material(0).duplicate(); mat.metallic=.15; mat.roughness=.55; m.material_override=mat
 for row in 2:
  var clip=["fire","run"][row]; ap.play(clip); var L=ap.current_animation_length
  for f in FRAMES:
   ap.play(clip); ap.seek(L*f/FRAMES,true); ap.pause()
   piv.rotation_degrees.y=90.0; piv.position=Vector3.ZERO
   await process_frame
   var h=(sk.global_transform*sk.get_bone_global_pose(hips)).origin
   piv.position.x=-h.x; piv.position.z=-h.z
   await process_frame
   var low=INF
   for b in ["LeftToeBase","RightToeBase","LeftFoot","RightFoot"]: low=min(low,(sk.global_transform*sk.get_bone_global_pose(sk.find_bone("mixamorig_"+b))).origin.y)
   var r=(sk.global_transform*sk.get_bone_global_pose(hand)).origin; var s=(sk.global_transform*sk.get_bone_global_pose(arm)).origin
   if row==0:
    # Stock at the shoulder, barrel up the road and clear of the helmet.
    gun.position=s+Vector3(.075,.075,-.16); gun.rotation_degrees=Vector3(13,-7,0)
   else:
    gun.position=r+Vector3(.02,.05,-.05); gun.rotation_degrees=Vector3(42,-14,0)
   await process_frame
   await RenderingServer.frame_post_draw
   if f%4==0:
    var tip=cam.unproject_position(gun.global_transform*Vector3(0,.018,-.40)); print("tip row ",row," frame ",f," x ",snappedf((tip.x/(TALL*2)-.5)/.75,.001)," up ",snappedf(1-tip.y/(TALL*2),.001)," low ",snappedf(low,.001))
   var c=vp.get_texture().get_image(); c.convert(Image.FORMAT_RGBA8); c.resize(TALL,TALL,Image.INTERPOLATE_LANCZOS)
   out.blit_rect(c,Rect2i((TALL-WIDE)/2,0,WIDE,TALL),Vector2i(WIDE*f,TALL*row))
 out.save_png(a[1]+"/allies_red.png"); quit()
