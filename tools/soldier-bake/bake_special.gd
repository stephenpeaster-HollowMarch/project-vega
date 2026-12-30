extends SceneTree
# The two special soldiers, baked like today's (bake_allies.gd): the movements of
# the rifleman are carried over to their own bodies, bone by bone.
# args: today.glb laser.glb mortar.glb gun.glb outdir [look]
const TALL:=384
const WIDE:=288
const FRAMES:=8
var old:Skeleton3D
# On the gun, in its own measure: where the hands hold it.
const GRIP:=Vector3(0,.02,.40)
const HANDLE:=Vector3(0,.17,-.02)
var player:AnimationPlayer
func _init(): call_deferred("run")
func load_glb(p):
 var d=GLTFDocument.new(); var s=GLTFState.new(); assert(d.append_from_file(p,s)==OK); return d.generate_scene(s)

# How each bone of today's soldier is turned away from its rest, put on the new one.
func carry(sk:Skeleton3D):
 var order:=sk.get_parentless_bones()
 var at:=0
 while at<order.size():
  var b:=order[at]
  at+=1
  order.append_array(sk.get_bone_children(b))
  var o:=old.find_bone(sk.get_bone_name(b))
  if o<0: continue
  var turned:=old.get_bone_global_pose(o).basis.get_rotation_quaternion()*old.get_bone_global_rest(o).basis.get_rotation_quaternion().inverse()
  if upright>0:
   var name:=sk.get_bone_name(b)
   if name.contains("Spine") or name.contains("Neck") or name.contains("Head"): turned=turned.slerp(Quaternion.IDENTITY,upright)
  var want:=turned*sk.get_bone_global_rest(b).basis.get_rotation_quaternion()
  var up:=sk.get_bone_parent(b)
  var above:=sk.get_bone_global_pose(up).basis.get_rotation_quaternion() if up>=0 else Quaternion.IDENTITY
  sk.set_bone_pose_rotation(b,above.inverse()*want)
  if up<0 or sk.get_bone_name(b).contains("Hips"):
   var tall:=sk.get_bone_global_rest(b).origin.y/old.get_bone_global_rest(o).origin.y
   sk.set_bone_pose_position(b,sk.get_bone_rest(b).origin+(old.get_bone_pose_position(o)-old.get_bone_rest(o).origin)*tall)

# His colours, the squad's own: royal blue plates, warm gold, tanks full of light.
const SKIN:="""shader_type spatial;
render_mode cull_back;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform float tanks=0.0;
uniform float ember=0.0;
void fragment(){
 vec3 c=texture(skin,UV).rgb;
 float hi=max(c.r,max(c.g,c.b)), lo=min(c.r,min(c.g,c.b)), l=dot(c,vec3(.30,.59,.11));
 float blue=smoothstep(.02,.10,c.b-max(c.r,c.g*.98));
 vec3 royal=mix(vec3(.018,.060,.26),vec3(.046,.285,.80),smoothstep(.01,.17,l)); royal=mix(royal,vec3(.24,.56,1.0),smoothstep(.20,.60,l));
 float gold=smoothstep(.03,.12,min(c.r,c.g)-c.b)*smoothstep(.05,.16,c.r);
 vec3 gilt=mix(vec3(.18,.075,.008),vec3(.95,.52,.06),smoothstep(.02,.34,l)); gilt=mix(gilt,vec3(1.0,.86,.38),smoothstep(.34,.75,l));
 vec3 steel=vec3(l)*vec3(.78,.86,1.0)*1.05;
 vec3 o=mix(steel,gilt,gold); o=mix(o,royal,blue);
 float glass=tanks*smoothstep(.42,.62,l)*(1.0-blue)*(1.0-gold);
 // Tanks full of light: brighter in the middle than at their sides.
 float core=pow(clamp(dot(NORMAL,VIEW),0.0,1.0),1.6);
 o=mix(o,mix(vec3(.01,.16,.40),vec3(.05,.62,.80),core),glass);
 ALBEDO=o; METALLIC=.12; ROUGHNESS=mix(.50,.34,gold); 
 EMISSION=mix(vec3(.0,.16,.38),vec3(.30,.95,1.05),core)*glass*.85;
}"""
const GUN:="""shader_type spatial;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
void fragment(){
 vec3 c=texture(skin,UV).rgb; float l=dot(c,vec3(.30,.59,.11));
 float glow=smoothstep(.02,.09,c.g-c.r)*smoothstep(.10,.22,l);
 ALBEDO=mix(vec3(l)*vec3(.80,.88,1.0)*1.35,vec3(.02,.5,.7),glow); METALLIC=.2; ROUGHNESS=.45; EMISSION=vec3(.10,.95,1.15)*glow*1.3;
}"""
func paint(m:MeshInstance3D,code:String,values:Dictionary):
 var s:=Shader.new(); s.code=code
 var p:=ShaderMaterial.new(); p.shader=s; p.set_shader_parameter("skin",m.mesh.surface_get_material(0).albedo_texture)
 for k in values: p.set_shader_parameter(k,values[k])
 m.material_override=p

# He stands upright under his load: from the movement only a part of the bow.
var upright:=0.0
func turn(sk:Skeleton3D,b:int,by:Quaternion):
 var up:=sk.get_bone_parent(b)
 var above:=sk.get_bone_global_pose(up).basis.get_rotation_quaternion() if up>=0 else Quaternion.IDENTITY
 sk.set_bone_pose_rotation(b,above.inverse()*by*sk.get_bone_global_pose(b).basis.get_rotation_quaternion())

# The hand goes to a place, in the skeleton's own space; the elbow toward out.
func reach(sk:Skeleton3D,side:String,goal:Vector3,out:Vector3):
 var arm:=sk.find_bone("mixamorig_"+side+"Arm"); var fore:=sk.find_bone("mixamorig_"+side+"ForeArm"); var hand:=sk.find_bone("mixamorig_"+side+"Hand")
 var s:=sk.get_bone_global_pose(arm).origin; var e:=sk.get_bone_global_pose(fore).origin; var w:=sk.get_bone_global_pose(hand).origin
 var a:=s.distance_to(e); var c:=e.distance_to(w); var way:=goal-s; var far:=minf(way.length(),(a+c)*.995); way=way.normalized()
 var along:=(a*a-c*c+far*far)/(2*far); var off:=sqrt(maxf(0,a*a-along*along))
 var side_way:=(out-way*out.dot(way)).normalized()
 var elbow:=s+way*along+side_way*off
 turn(sk,arm,Quaternion((e-s).normalized(),(elbow-s).normalized()))
 e=sk.get_bone_global_pose(fore).origin; w=sk.get_bone_global_pose(hand).origin
 turn(sk,fore,Quaternion((w-e).normalized(),(s+way*far-e).normalized()))

func run():
 var a=OS.get_cmdline_user_args()
 var vp=SubViewport.new(); vp.size=Vector2i(TALL*2,TALL*2); vp.transparent_bg=true; vp.msaa_3d=Viewport.MSAA_8X; vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS; vp.own_world_3d=true; root.add_child(vp)
 var env=Environment.new(); env.background_mode=Environment.BG_COLOR; env.background_color=Color(0,0,0,0); env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color=Color("cfdcf2"); env.ambient_light_energy=.72
 var we=WorldEnvironment.new(); we.environment=env; vp.add_child(we)
 for l in [[Vector3(-48,-38,0),1.25,Color("fff1dc")],[Vector3(-20,150,0),.7,Color("9fd0ff")]]:
  var s=DirectionalLight3D.new(); s.rotation_degrees=l[0]; s.light_energy=l[1]; s.light_color=l[2]; vp.add_child(s)
 var ghost=load_glb(a[0]); ghost.visible=false; vp.add_child(ghost)
 old=ghost.find_children("*","Skeleton3D",true,false)[0]; player=ghost.find_children("*","AnimationPlayer",true,false)[0]
 # Larger than a rifleman, whose cell holds 1.22.
 var span=1.08;var pitch=deg_to_rad(14.0)
 var cam=Camera3D.new(); vp.add_child(cam); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.size=span; cam.far=50
 cam.rotation.x=-pitch; cam.position=Vector3(0,span*(.5-.094)/cos(pitch),0)+Vector3(0,sin(pitch),cos(pitch))*10
 for kind in 2:
  var piv=Node3D.new(); vp.add_child(piv)
  var n=load_glb(a[1+kind]); piv.add_child(n)
  var sk:Skeleton3D=n.find_children("*","Skeleton3D",true,false)[0]
  for m in n.find_children("*","MeshInstance3D",true,false):
   paint(m,SKIN,{"tanks":1.0 if kind==0 else 0.0})
   print("body ",kind," box ",m.get_aabb())
  var gun:Node3D
  if kind==0:
   gun=Node3D.new(); vp.add_child(gun); var g=load_glb(a[3]); gun.add_child(g)
   for m in g.find_children("*","MeshInstance3D",true,false):
    print("gun box ",m.get_aabb()," ",m.global_transform)
    paint(m,GUN,{})
  if a.size()>5:
   # One large picture of each, from behind, and the gun from its side.
   for view in 3:
    var clip:String=["fire","run","fire"][view]; player.play(clip); player.seek(player.current_animation_length*.3,true); player.pause(); await process_frame
    upright=[.80 if kind==0 else .70,.35,.8][view]; carry(sk); piv.rotation_degrees.y=[90.0,90.0,-50.0][view]; piv.position=Vector3.ZERO; await process_frame
    var h=(sk.global_transform*sk.get_bone_global_pose(sk.find_bone("mixamorig_Hips"))).origin; piv.position.x=-h.x; piv.position.z=-h.z; await process_frame
    if gun:
     var hip:=(sk.global_transform*sk.get_bone_global_pose(sk.find_bone("mixamorig_Hips"))).origin
     var spun:=Basis(Vector3.UP,deg_to_rad([0.0,0.0,-140.0][view]))
     gun.basis=spun*Basis.from_euler(Vector3(deg_to_rad(9),deg_to_rad(-7),0))*Basis.from_scale(Vector3.ONE*.60); gun.position=hip+spun*Vector3(.19,.045,-.16)
     var into:=sk.global_transform.affine_inverse()
     reach(sk,"Right",into*(gun.global_transform*GRIP),into.basis*(spun*Vector3(.7,.1,.7))); reach(sk,"Left",into*(gun.global_transform*HANDLE),into.basis*(spun*Vector3(-.8,-.3,.2)))
    await process_frame; await process_frame; await RenderingServer.frame_post_draw
    vp.get_texture().get_image().save_png(a[4]+"/look_%d_%d.png"%[kind,view])
   piv.queue_free()
   if gun: gun.queue_free()
   continue
  var out=Image.create(WIDE*FRAMES,TALL*2,false,Image.FORMAT_RGBA8)
  for row in 2:
   var clip=["fire","run"][row]; player.play(clip); var L=player.current_animation_length
   for f in FRAMES:
    player.play(clip); player.seek(L*f/FRAMES,true); player.pause()
    await process_frame
    upright=[.80 if kind==0 else .70,.35][row]
    carry(sk)
    piv.rotation_degrees.y=90.0; piv.position=Vector3.ZERO
    await process_frame
    var h=(sk.global_transform*sk.get_bone_global_pose(sk.find_bone("mixamorig_Hips"))).origin
    piv.position.x=-h.x; piv.position.z=-h.z
    await process_frame
    if gun:
     # At his right hip, muzzle up the road, one hand behind, one on top.
     var hip:=(sk.global_transform*sk.get_bone_global_pose(sk.find_bone("mixamorig_Hips"))).origin
     var bob:=0.0 if row==0 else .012*sin(TAU*f/FRAMES*2)
     gun.position=hip+Vector3(.225,.055+bob,-.18); gun.rotation_degrees=Vector3(20,-11,0)
     gun.scale=Vector3.ONE*.75
     var into:=sk.global_transform.affine_inverse()
     reach(sk,"Right",into*(gun.global_transform*GRIP),into.basis*Vector3(.7,.1,.7))
     reach(sk,"Left",into*(gun.global_transform*HANDLE),into.basis*Vector3(-.8,-.3,.2))
    var low=INF
    for b in ["LeftToeBase","RightToeBase","LeftFoot","RightFoot"]: low=min(low,(sk.global_transform*sk.get_bone_global_pose(sk.find_bone("mixamorig_"+b))).origin.y)
    if f==0: print(kind," ",clip," low ",low," hips ",h)
    await process_frame
    await RenderingServer.frame_post_draw
    var c=vp.get_texture().get_image(); c.convert(Image.FORMAT_RGBA8); c.resize(TALL,TALL,Image.INTERPOLATE_LANCZOS)
    out.blit_rect(c,Rect2i((TALL-WIDE)/2,0,WIDE,TALL),Vector2i(WIDE*f,TALL*row))
  out.save_png(a[4]+"/special_%d.png"%kind)
  piv.queue_free()
  if gun: gun.queue_free()
 quit()
