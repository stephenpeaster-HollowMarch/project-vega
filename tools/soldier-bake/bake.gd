extends SceneTree
# Bakes sprite rows from an animated GLB. args: glb gun.glb outdir
const CELL:=256
const FRAMES:=8
func _init(): call_deferred("run")
func load_glb(p):
 var d=GLTFDocument.new(); var s=GLTFState.new(); assert(d.append_from_file(p,s)==OK); return d.generate_scene(s)
func run():
 var a=OS.get_cmdline_user_args()
 var vp=SubViewport.new(); vp.size=Vector2i(CELL*2,CELL*2); vp.transparent_bg=true; vp.msaa_3d=Viewport.MSAA_8X; vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS; vp.own_world_3d=true; root.add_child(vp)
 var env=Environment.new(); env.background_mode=Environment.BG_COLOR; env.background_color=Color(0,0,0,0); env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color=Color("cfdcf2"); env.ambient_light_energy=.62
 var we=WorldEnvironment.new(); we.environment=env; vp.add_child(we)
 for l in [[Vector3(-48,-38,0),1.25,Color("fff1dc")],[Vector3(-20,150,0),.7,Color("9fd0ff")]]:
  var s=DirectionalLight3D.new(); s.rotation_degrees=l[0]; s.light_energy=l[1]; s.light_color=l[2]; vp.add_child(s)
 var piv=Node3D.new(); vp.add_child(piv)
 var n=load_glb(a[0]); piv.add_child(n)
 var sk:Skeleton3D=n.find_children("*","Skeleton3D",true,false)[0]
 var ap:AnimationPlayer=n.find_children("*","AnimationPlayer",true,false)[0]
 var cam=Camera3D.new(); vp.add_child(cam); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.size=1.1; cam.far=50
 var pitch=deg_to_rad(14.0); cam.rotation.x=-pitch; cam.position=Vector3(0,.46,0)+Vector3(0,sin(pitch),cos(pitch))*10
 var hand=sk.find_bone("mixamorig_RightHand"); var left=sk.find_bone("mixamorig_LeftHand"); var hips=sk.find_bone("mixamorig_Hips")
 var holder=Node3D.new(); var gun=load_glb(a[1]); holder.add_child(gun); vp.add_child(holder)
 for m in gun.find_children("*","MeshInstance3D",true,false): print("gun box ",m.get_aabb())
 for row in [["raider","run",0.0,false],["ally_fire","fire",180.0,true],["ally_run","run",180.0,true]]:
  var img=Image.create(CELL*FRAMES,CELL,false,Image.FORMAT_RGBA8)
  ap.play(row[1]); var L=ap.current_animation_length
  for m in n.find_children("*","MeshInstance3D",true,false):
   var mat=m.mesh.surface_get_material(0).duplicate(); mat.metallic=.15; mat.roughness=.55; m.material_override=mat
  for f in FRAMES:
   ap.play(row[1]); ap.seek(L*f/FRAMES,true); ap.pause()
   piv.rotation_degrees.y=row[2]-90.0; piv.position=Vector3.ZERO
   await process_frame
   var h=piv.global_transform.affine_inverse()*(sk.global_transform*sk.get_bone_global_pose(hips)).origin
   piv.position.x=-(piv.transform.basis*h).x
   holder.visible=row[1]=="fire"
   if holder.visible:
    var r=(sk.global_transform*sk.get_bone_global_pose(hand)).origin; var lf=(sk.global_transform*sk.get_bone_global_pose(left)).origin
    if f==0: print(row[0]," hands ",r," ",lf)
    holder.global_position=r.lerp(lf,.4); holder.look_at(holder.global_position+Vector3(0,.02,-1)); holder.scale=Vector3.ONE*.55
   await process_frame
   await RenderingServer.frame_post_draw
   var c=vp.get_texture().get_image(); c.convert(Image.FORMAT_RGBA8); c.resize(CELL,CELL,Image.INTERPOLATE_LANCZOS)
   img.blit_rect(c,Rect2i(0,0,CELL,CELL),Vector2i(CELL*f,0))
  img.save_png(a[2]+"/"+row[0]+".png")
 quit()
