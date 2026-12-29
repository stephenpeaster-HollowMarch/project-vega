extends "res://bake_allies.gd"
# Bakes freed soldiers running toward the lens and a little to the right, to
# rejoin the squad: one row of eight frames. The game mirrors it for the left.
# args: rigged.glb outdir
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
 var span=1.22; var pitch=deg_to_rad(14.0)
 var cam=Camera3D.new(); vp.add_child(cam); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.size=span; cam.far=50
 cam.rotation.x=-pitch; cam.position=Vector3(0,span*(.5-.094)/cos(pitch),0)+Vector3(0,sin(pitch),cos(pitch))*10
 var hand=sk.find_bone("mixamorig_RightHand"); var hips=sk.find_bone("mixamorig_Hips")
 var gun=rifle(); vp.add_child(gun)
 var out=Image.create(WIDE*FRAMES,TALL,false,Image.FORMAT_RGBA8)
 for m in n.find_children("*","MeshInstance3D",true,false):
  var mat=m.mesh.surface_get_material(0).duplicate(); mat.metallic=.15; mat.roughness=.55; m.material_override=mat
 ap.play("run"); var L=ap.current_animation_length
 for f in FRAMES:
  ap.play("run"); ap.seek(L*f/FRAMES,true); ap.pause()
  piv.rotation_degrees.y=-52.0; piv.position=Vector3.ZERO
  await process_frame
  var h=(sk.global_transform*sk.get_bone_global_pose(hips)).origin
  piv.position.x=-h.x; piv.position.z=-h.z
  await process_frame
  var r=(sk.global_transform*sk.get_bone_global_pose(hand)).origin
  gun.position=r+Vector3(.03,.04,.05); gun.rotation_degrees=Vector3(24,140,0)
  await process_frame
  await RenderingServer.frame_post_draw
  var c=vp.get_texture().get_image(); c.convert(Image.FORMAT_RGBA8); c.resize(TALL,TALL,Image.INTERPOLATE_LANCZOS)
  out.blit_rect(c,Rect2i((TALL-WIDE)/2,0,WIDE,TALL),Vector2i(WIDE*f,0))
 out.save_png(a[1]+"/join_red.png"); quit()
