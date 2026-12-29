extends "res://bake_allies.gd"
# Bakes soldiers being blown off their feet: two takes of sixteen frames.
# Take one is thrown backward over the heels. Take two cartwheels sideways.
# Limbs trail the body and whip past it, and both takes end crumpled on deck.
# args: rigged.glb outdir
const CELL:=256
const TAKE:=16
var skeleton:Skeleton3D
func bend(part:String,axis:Vector3,angle:float):
 var bone:=skeleton.find_bone("mixamorig_"+part)
 var frame:=skeleton.global_basis*skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone)).basis
 var local:=(frame.inverse()*axis).normalized()
 skeleton.set_bone_pose_rotation(bone,Quaternion(local,angle)*skeleton.get_bone_pose_rotation(bone))
func soft(from:float,to:float,t:float)->float: return smoothstep(from,to,t)
func run():
 var a:=OS.get_cmdline_user_args()
 var vp:=SubViewport.new(); vp.size=Vector2i(CELL*2,CELL*2); vp.transparent_bg=true; vp.msaa_3d=Viewport.MSAA_8X; vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS; vp.own_world_3d=true; root.add_child(vp)
 var env:=Environment.new(); env.background_mode=Environment.BG_COLOR; env.background_color=Color(0,0,0,0); env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color=Color("cfdcf2"); env.ambient_light_energy=.62
 var we:=WorldEnvironment.new(); we.environment=env; vp.add_child(we)
 for l in [[Vector3(-48,-38,0),1.25,Color("fff1dc")],[Vector3(-20,150,0),.7,Color("9fd0ff")]]:
  var s:=DirectionalLight3D.new(); s.rotation_degrees=l[0]; s.light_energy=l[1]; s.light_color=l[2]; vp.add_child(s)
 var body:=Node3D.new(); vp.add_child(body)
 var piv:=Node3D.new(); body.add_child(piv)
 var n=load_glb(a[0]); piv.add_child(n); piv.rotation_degrees.y=90
 skeleton=n.find_children("*","Skeleton3D",true,false)[0]
 var ap:AnimationPlayer=n.find_children("*","AnimationPlayer",true,false)[0]
 var cam:=Camera3D.new(); vp.add_child(cam); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.size=1.24; cam.far=50
 var pitch:=deg_to_rad(14.0); cam.rotation.x=-pitch; cam.position=Vector3(0,sin(pitch),cos(pitch))*10
 for m in n.find_children("*","MeshInstance3D",true,false):
  var mat=m.mesh.surface_get_material(0).duplicate(); mat.metallic=.15; mat.roughness=.55; m.material_override=mat
 var out:=Image.create(CELL*8,CELL*4,false,Image.FORMAT_RGBA8)
 var X:=Vector3.RIGHT; var Z:=Vector3.BACK
 for take in 2:
  for f in TAKE:
   var t:=f/float(TAKE-1)
   ap.play("run"); ap.seek(ap.current_animation_length*.12,true); ap.pause()
   body.transform=Transform3D.IDENTITY
   await process_frame
   # Phases: struck, thrown, tumbling, then down.
   var struck:=soft(0,.10,t)
   var loose:=soft(.06,.26,t)*(1-soft(.80,1,t))
   var down:=soft(.80,.96,t)
   var whip:=sin(t*TAU*1.9)
   var late:=sin(t*TAU*1.9-1.1)
   var side:=1.0 if take==0 else -1.0
   # The chest caves first, then the back arches while the limbs trail.
   var fold:=-.55*struck*(1-loose)+.50*loose+.16*whip*loose
   bend("Spine",X,fold); bend("Spine1",X,fold*.5)
   bend("Spine",Vector3.UP,.45*side*loose+.18*late*loose)
   bend("Neck",X,.55*loose*(.6+.4*late)-.35*struck*(1-loose)); bend("Head",Z,.4*side*late*loose)
   for arm in [["Left",-1.0,whip],["Right",1.0,late]]:
    # Arms fly out and over the head, each on its own beat.
    var s:float=arm[1]; var beat:float=arm[2]
    bend(arm[0]+"Arm",Z,s*(1.15+.55*beat)*loose+s*.55*down)
    bend(arm[0]+"Arm",X,(1.05+.75*beat)*loose-.25*struck*(1-loose))
    bend(arm[0]+"ForeArm",X,(.35-.55*beat)*loose)
    bend(arm[0]+"Hand",X,-.5*beat*loose)
   for leg in [["Left",-1.0,late],["Right",1.0,-whip]]:
    var s:float=leg[1]; var beat:float=leg[2]
    bend(leg[0]+"UpLeg",X,(.55+.70*beat)*loose+(.35 if s>0 else -.05)*down)
    bend(leg[0]+"UpLeg",Z,s*(.30+.16*beat)*loose+s*.22*down)
    bend(leg[0]+"Leg",X,-(.75-.60*beat)*loose-(.9 if s>0 else .15)*down)
    bend(leg[0]+"Foot",X,-.4*loose)
   # Whole-body spin, quick off the blast and slower toward the landing.
   var turn:=pow(t,.82)
   var spin:Basis
   if take==0: spin=Basis(X,TAU*1.0*turn+PI*.5*soft(.45,.92,t))*Basis(Vector3.UP,.9*loose+.5*down)
   else: spin=Basis(Vector3.UP,2.3*turn)*Basis(Z,-(TAU*1.0*turn+PI*.5*soft(.45,.92,t)))
   body.basis=spin
   await process_frame
   var hips:Vector3=(skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone("mixamorig_Spine"))).origin
   body.position-=hips
   await process_frame
   await RenderingServer.frame_post_draw
   var c:=vp.get_texture().get_image(); c.convert(Image.FORMAT_RGBA8); c.resize(CELL,CELL,Image.INTERPOLATE_LANCZOS)
   out.blit_rect(c,Rect2i(0,0,CELL,CELL),Vector2i(CELL*(f%8),CELL*(take*2+f/8)))
 out.save_png(a[1]+"/hit_red.png"); quit()
