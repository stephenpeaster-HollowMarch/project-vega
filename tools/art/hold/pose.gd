extends SceneTree
# ACT IT OUT FIRST (Stephen, January 1). Vega runs with the cannon on her right shoulder, held as a soldier holds a shoulder weapon. Contact is MEASURED, not looked at:
# the stock sinks until it presses the jacket, the right palm lies on the right side of the grip with the fingers round its front, the left palm is a shelf under the
# barrel with the fingers up its side, hair gives way to the metal. Legs and body: her own running motion. Numbers in O, JSON in the environment variable O changes them.
const S="/tmp/claude-0/s/083671405296/scratchpad/shots/"
const TORSO:=["RightShoulder","RightArm"]
var sk:Skeleton3D; var gun:Node3D; var who:Node3D; var anim:AnimationPlayer; var skin:MeshInstance3D; var solid:MeshInstance3D
var owner_of:PackedStringArray=[]; var rest_hand:={}; var gun_points:PackedVector3Array; var half:={}; var under:={}; var top_of:={}; var base_pose:Array=[]
var O:={"lean":-.10,"twist":.80,"rise":.05,"rx":.0,"over":.8,"rz":.095,"at":.44,"size":.48,"left":-.20,"head":.8,"tilt":.34,"out":1.6,"back":-1.0,"dip":-.30,"press":.003,"lx":-.02,"wrap":.8,"ky":-.020,
 "yaw":0.0,"view":.65,"pitch":.16} # yaw: how far the cannon is turned from the way she runs to her left, where the enemies come from (Stephen, January 2: "pointing downrange"). view: PI/2 is from behind
var told:={}
var hip:bool=OS.get_environment("WHO")=="nyx" # Nyx carries hers at the hip
func _init(): call_deferred("run")
func glb(f):
 var d:=GLTFDocument.new(); var s:=GLTFState.new(); d.append_from_file("res://"+f,s); return d.generate_scene(s)
func turned(c): # her cannon file looks to +x, here every barrel looks to -z
 var q:=Basis(Vector3.UP,PI*.5)
 for n in c.find_children("*","MeshInstance3D"):
  var m:=ArrayMesh.new()
  for k in n.mesh.get_surface_count():
   var a:Array=n.mesh.surface_get_arrays(k); var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]; var w:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
   for i in v.size(): v[i]=q*(n.transform*v[i]); w[i]=q*w[i]; gun_points.append(v[i])
   a[Mesh.ARRAY_VERTEX]=v; a[Mesh.ARRAY_NORMAL]=w; a[Mesh.ARRAY_TANGENT]=null; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a); m.surface_set_material(k,n.mesh.surface_get_material(k))
  n.mesh=m; n.transform=Transform3D.IDENTITY
# The cannon hangs from two hands beside her right hip. Nothing lies on her, so nothing is pressed: measured are both wrists, both reaches and how near it comes to her body.
# Her doll has no skirt. She is never shown without it, not even as a grey guide: a plain bell hangs from her hips, closed and long enough.
var skirt:MeshInstance3D
func dress():
 if not skirt:
  skirt=MeshInstance3D.new(); var bell:=CylinderMesh.new(); bell.top_radius=.080; bell.bottom_radius=.150; bell.height=.155; bell.cap_top=false; bell.cap_bottom=false; bell.radial_segments=40; skirt.mesh=bell
  var cloth:=StandardMaterial3D.new(); cloth.albedo_color=Color(.62,.50,.74); cloth.cull_mode=BaseMaterial3D.CULL_DISABLED; cloth.roughness=1.0; skirt.material_override=cloth; sk.add_child(skirt)
 var h:Transform3D=g("Hips"); var wide:float=O.get("skirt",1.0); skirt.transform=Transform3D(Basis(Vector3.UP,0).scaled(Vector3(wide*float(O.get("skirt_deep",1.0)),1.0+.12*float(wide>1.0),.92*wide)),h.origin+Vector3(-.006+float(O.get("skirt_on",0.0)),-.045,0))
func pose_hip(t:float):
 var o:=O; anim.play(o.get("motion","run")); anim.seek(t,true); anim.pause()
 if o.has("stands"): stand_up(o)
 var fwd:=Vector3.RIGHT; var up:=Vector3.UP; var right:=Vector3.BACK
 for b in ["Spine","Spine1","Spine2"]: turn(b,right,-o.lean/3.0); turn(b,up,-(o.twist-o.yaw)/3.0)
 turn("Neck",up,o.twist*o.head); turn("Neck",right,o.lean*.5+.10)
 var way:=Basis(up,o.yaw); var dir:=(way*(Basis(right,o.rise)*fwd)).normalized(); var b:=Basis(); b.z=-dir; b.y=(up-dir*up.dot(dir)).normalized(); b.x=b.y.cross(b.z).normalized()
 var hips:Vector3=g("Hips").origin; gun.transform=Transform3D(b*o.size,hips+way*fwd*float(o.get("hx",.10))+way*right*float(o.get("hz",.17))+up*float(o.get("hy",.03)))
 # right hand round the slanted grip behind, palm on its right side, index finger at the trigger before it; left hand from above over the crossbar
 var rod:Vector3=(gun.basis*Vector3(0,.143,-.076)).normalized(); var fr:Vector3=(dir-rod*dir.dot(rod)).normalized(); var kn:Vector3=gun.transform*Vector3(.030,.135,.400)
 arm("Right",kn-fr*.046+b.x*.006,way*Vector3(o.back,-1,o.out)); hand("Right",fr,-b.x)
 var fl:Vector3=(dir*cos(o.get("over_bar",.5))-b.y*sin(o.get("over_bar",.5))).normalized(); var bar:Vector3=gun.transform*Vector3(o.get("bar",-.01),.222,.003)
 arm("Left",bar-fl*.044+b.y*.018,way*Vector3(.2,-.6,-1)); hand("Left",fl,(-b.y-fl*(-b.y).dot(fl)).normalized())
 var arrays:Array=bake(); var P:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 for side in ["Right","Left"]:
  var h:Transform3D=g(side+"Hand"); var f:Basis=h.basis.orthonormalized()*(rest_hand[side].basis as Basis).orthonormalized().inverse()*(rest_hand[side].from as Basis); var r:=.019; var u0:=.040
  for i in P.size():
   if owner_of[i]!=side+"Hand": continue
   var v:=P[i]-h.origin; var u:=v.dot(f.x); var p:=v.dot(f.y); var th:=v.dot(f.z)
   if side=="Right" and u>u0-.006 and th>.0085 and th<=.026: continue
   if u<=u0 or th>.026: continue
   var a:=minf((u-u0)/r,3.4); P[i]=h.origin+f.x*(u0+(r-p)*sin(a))+f.y*(r-(r-p)*cos(a))+f.z*th
 var inv:Transform3D=gun.transform.affine_inverse(); var into:=0
 for i in range(0,P.size(),3):
  if owner_of[i] in ["Hips","RightUpLeg","Spine","Spine1"]:
   var q:Vector3=inv*P[i]
   if absf(q.x)<.075 and absf(q.y)<.10 and absf(q.z)<.42: into+=1
 told["body inside the cannon"]=into; dress()
 arrays[Mesh.ARRAY_VERTEX]=P; var m:=ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays); m.surface_set_material(0,skin.mesh.surface_get_material(0)); solid.mesh=m; skin.visible=false
func strip(c): # the sheet's cannon has no curved magazine
 for n in c.find_children("*","MeshInstance3D"):
  var m:=ArrayMesh.new()
  for k in n.mesh.get_surface_count():
   var a:Array=n.mesh.surface_get_arrays(k); var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]; var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]; var keep:=PackedInt32Array()
   for t in range(0,ix.size(),3):
    var mid:=(v[ix[t]]+v[ix[t+1]]+v[ix[t+2]])/3.0
    if mid.y<-.012 and mid.z>-.14 and mid.z<.105 or mid.y<-.125: continue
    for q in 3: keep.append(ix[t+q]); gun_points.append(v[ix[t+q]])
   a[Mesh.ARRAY_INDEX]=keep; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a); m.surface_set_material(k,n.mesh.surface_get_material(k))
  n.mesh=m
 for p in gun_points:
  var z:=roundi(p.z*25); half[z]=maxf(half.get(z,0.0),absf(p.x) if p.y>0 else 0.0); under[z]=minf(under.get(z,9.0),p.y); top_of[z]=maxf(top_of.get(z,-9.0),p.y)
func bone(b): return sk.find_bone("mixamorig_"+b)
func g(b): return sk.get_bone_global_pose(bone(b))
func put(b:String,x:Transform3D):
 var i:int=bone(b); var l:=sk.get_bone_global_pose(sk.get_bone_parent(i)).affine_inverse()*x; sk.set_bone_pose_rotation(i,l.basis.get_rotation_quaternion())
func turn(b:String,axis:Vector3,a:float): var t:Transform3D=g(b); put(b,Transform3D(Basis(axis.normalized(),a)*t.basis,t.origin))
func aim(b:String,tip:Vector3,to:Vector3):
 var t:Transform3D=g(b); put(b,Transform3D(Basis(Quaternion((tip-t.origin).normalized(),(to-t.origin).normalized()))*t.basis,t.origin))
func arm(side:String,hand:Vector3,pole:Vector3):
 var a:Vector3=g(side+"Arm").origin; var e:Vector3=g(side+"ForeArm").origin; var h:Vector3=g(side+"Hand").origin; var l1:=a.distance_to(e); var l2:=e.distance_to(h); var d:=minf(a.distance_to(hand),(l1+l2)*.985); var n:=(hand-a).normalized()
 var x:=(l1*l1-l2*l2+d*d)/(2*d); var y:=sqrt(maxf(0,l1*l1-x*x)); var s:=(pole-n*pole.dot(n)).normalized()
 aim(side+"Arm",e,a+n*x+s*y); aim(side+"ForeArm",g(side+"Hand").origin,a+n*d); told[side+" reach"]=a.distance_to(hand)-(l1+l2)
func frame(f:Vector3,p:Vector3,side:String)->Basis: # fingers, palm, thumb
 f=f.normalized(); p=(p-f*p.dot(f)).normalized(); return Basis(f,p,f.cross(p)*(1 if side=="Right" else -1))
func hand(side:String,f:Vector3,p:Vector3): # the hand looks where it is told; the forearm takes half of the roll, as a real one does
 var want:=frame(f,p,side)*(rest_hand[side].from as Basis).inverse()*(rest_hand[side].basis as Basis)
 var fa:Transform3D=g(side+"ForeArm"); var h:Vector3=g(side+"Hand").origin; var along:=(h-fa.origin).normalized(); var now:Basis=g(side+"Hand").basis.orthonormalized(); var q:=(want.orthonormalized()*now.inverse()).get_rotation_quaternion()
 var roll:=2.0*atan2(Vector3(q.x,q.y,q.z).dot(along),q.w); roll=wrapf(roll,-PI,PI); put(side+"ForeArm",Transform3D(Basis(along,roll*.6)*fa.basis,fa.origin))
 put(side+"Hand",Transform3D(want,g(side+"Hand").origin)); told[side+" wrist bent"]=roundi(rad_to_deg(along.angle_to(f.normalized())))
var raw:Array; var joints:PackedInt32Array; var pull:PackedFloat32Array
func bake()->Array: # her skin where the joints are NOW, worked out here: the engine does it only for the next picture
 var x:Array[Transform3D]=[]
 for i in skin.skin.get_bind_count():
  var k:int=skin.skin.get_bind_bone(i); if k<0: k=sk.find_bone(skin.skin.get_bind_name(i))
  x.append(sk.get_bone_global_pose(k)*skin.skin.get_bind_pose(i))
 var out:Array=raw.duplicate(); var V:PackedVector3Array=raw[Mesh.ARRAY_VERTEX]; var N:PackedVector3Array=raw[Mesh.ARRAY_NORMAL]; var v2:=PackedVector3Array(); var n2:=PackedVector3Array(); v2.resize(V.size()); n2.resize(V.size())
 for i in V.size():
  var p:=Vector3.ZERO; var n:=Vector3.ZERO; var sum:=0.0
  for q in 4:
   var w:=pull[i*4+q]
   if w>0: p+=(x[joints[i*4+q]]*V[i])*w; n+=(x[joints[i*4+q]].basis*N[i])*w; sum+=w
  v2[i]=p/sum; n2[i]=n.normalized()
 out[Mesh.ARRAY_VERTEX]=v2; out[Mesh.ARRAY_NORMAL]=n2; out[Mesh.ARRAY_BONES]=null; out[Mesh.ARRAY_WEIGHTS]=null; return out
# Her approved stance: both legs straight and apart, boots on the road, hips level ("I like her current neutral stance", Stephen).
func stand_up(o:Dictionary):
 for b_ in ["Hips","LeftUpLeg","LeftLeg","LeftFoot","LeftToeBase","RightUpLeg","RightLeg","RightFoot","RightToeBase","Spine","Spine1","Spine2","Neck","Head"]:
  var i:int=bone(b_); if i>=0: sk.set_bone_pose_rotation(i,sk.get_bone_rest(i).basis.get_rotation_quaternion())
 var h:int=bone("Hips"); sk.set_bone_pose_position(h,sk.get_bone_rest(h).origin)
 for side in ["Left","Right"]:
  var s:=-1.0 if side=="Left" else 1.0; turn(side+"UpLeg",Vector3.RIGHT,-s*float(o.get("apart",.13))); turn(side+"Foot",Vector3.RIGHT,s*float(o.get("apart",.13))*.8)
func pose(t:float):
 if hip: pose_hip(t); return
 var o:=O; anim.play(o.get("motion","run")); anim.seek(t,true); anim.pause()
 if o.has("stands"): stand_up(o)
 var fwd:=Vector3.RIGHT; var up:=Vector3.UP; var right:=Vector3.BACK
 # "hips": her pelvis upright under her as in the drawings Stephen likes, the clip pushes it back. The legs keep their swing.
 if o.has("hips"):
  turn("Hips",right,o.hips)
  for l in ["LeftUpLeg","RightUpLeg"]: turn(l,right,-o.hips)
 for b in ["Spine","Spine1","Spine2"]: turn(b,right,-o.lean/3.0); turn(b,up,-(o.twist-o.yaw)/3.0)
 turn("Neck",up,o.twist*o.head); turn("Neck",right,o.lean*.5+.10); turn("Neck",fwd,-o.tilt)
 var way:=Basis(up,o.yaw); var dir:=(way*(Basis(right,o.rise)*fwd)).normalized(); var b:=Basis(); b.z=-dir; b.y=(up-dir*up.dot(dir)).normalized(); b.x=b.y.cross(b.z).normalized() # b.x: her right
 var neck:Vector3=g("Neck").origin; var ahead:Vector3=way*fwd; var place:Vector3=neck+ahead*((neck.lerp(g("RightArm").origin,o.over)-neck).dot(ahead)+o.rx)+way*right*o.rz+up*.05; var arrays:Array
 for round_ in 4:
  gun.transform=Transform3D(b*o.size,Vector3.ZERO); gun.position=place-gun.basis*Vector3(0,-.017,o.at)
  # right hand: knuckles at the front edge of the grip, palm on its right side. left hand: palm up under the barrel
  var fr:Vector3=(dir*cos(o.dip)-b.y*sin(o.dip)).normalized(); var kn:Vector3=gun.transform*Vector3(.036,o.ky,.212); arm("Right",kn-fr*.046+b.x*.006,way*Vector3(o.back,-1,o.out)); hand("Right",fr,-b.x)
  var fl:Vector3=(b.x*sin(o.wrap)+dir*cos(o.wrap)).normalized(); var pl:Vector3=gun.transform*Vector3(o.lx,-.006,o.left); arm("Left",pl-fl*.036-b.y*.016,way*Vector3(.0,-1,-.5)); hand("Left",fl,b.y)
  arrays=bake(); var P:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]; var inv:Transform3D=gun.transform.affine_inverse(); var high:=-9.0; var under_it:=0
  for i in P.size():
   if owner_of[i] in TORSO and arrays[Mesh.ARRAY_NORMAL][i].y>.35:
    var q:Vector3=inv*P[i]
    if absf(q.x)<.055 and q.z>.36 and q.z<.50 and q.y<.12: high=maxf(high,q.y); under_it+=1
  told["shoulder under the stock"]=under_it; told["gap under the stock"]=snappedf((-.017-high)*o.size,.0001); if high<-8: push_error("nothing of her is under the stock"); break
  place+=b.y*((high+.017)*o.size-o.press)
 # fingers close, hair gives way
 var P:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]; var inv2:Transform3D=gun.transform.affine_inverse(); var hair:=0
 for side in ["Right","Left"]:
  var h:Transform3D=g(side+"Hand"); var f:Basis=h.basis.orthonormalized()*(rest_hand[side].basis as Basis).orthonormalized().inverse()*(rest_hand[side].from as Basis); var r:=.019 if side=="Right" else .040; var u0:=.043 if side=="Right" else .046
  for i in P.size():
   if owner_of[i]!=side+"Hand": continue
   var v:=P[i]-h.origin; var u:=v.dot(f.x); var p:=v.dot(f.y); var th:=v.dot(f.z)
   if side=="Right" and u>u0-.006 and th>.0085 and th<=.026: P[i]-=f.y*.010*smoothstep(u0-.006,u0+.012,u); continue # it lies on the outside of the guard, not in it
   if u<=u0 or th>.026: continue # the index finger lies straight along the guard, ready for the trigger; # the thumb stays as it is
   var a:=(u-u0)/r; P[i]=h.origin+f.x*(u0+(r-p)*sin(a))+f.y*(r-(r-p)*cos(a))+f.z*th
 for i in P.size():
  if owner_of[i]!="Head": continue
  var q:Vector3=inv2*P[i]; var z:=roundi(q.z*25); var w:float=half.get(z,0.0)+.012
  if q.y>under.get(z,9.0)-.01 and q.y<top_of.get(z,-9.0)+.01 and absf(q.x)<w: q.x=-w-.25*(w-absf(q.x)) ; P[i]=gun.transform*q; hair+=1
 told["hair pressed aside"]=hair; arrays[Mesh.ARRAY_VERTEX]=P; var m:=ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays); m.surface_set_material(0,skin.mesh.surface_get_material(0)); solid.mesh=m; skin.visible=false
 var e:Vector3=g("RightForeArm").origin; told["right elbow below shoulder"]=snappedf(g("RightArm").origin.y-e.y,.001); told["head beside"]=snappedf((inv2*g("Head").origin).x,.01)
func run():
 var W:=1500; var H:=900; root.size=Vector2i(W,H); root.msaa_3d=Viewport.MSAA_4X
 var w:=Node3D.new(); root.add_child(w)
 var e:=WorldEnvironment.new(); e.environment=Environment.new(); e.environment.background_mode=Environment.BG_COLOR; e.environment.background_color=Color(.0,.7,.16); e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color=Color.WHITE; e.environment.ambient_light_energy=.8; w.add_child(e)
 var l:=DirectionalLight3D.new(); l.rotation=Vector3(-.8,.5,0); l.light_energy=.6; w.add_child(l)
 var cam:=Camera3D.new(); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; w.add_child(cam)
 who=glb("nyx.glb" if hip else "vega.glb"); w.add_child(who); sk=who.find_children("*","Skeleton3D")[0]; anim=who.find_children("*","AnimationPlayer")[0]; skin=who.find_children("*","MeshInstance3D")[0]
 var a:Array=skin.mesh.surface_get_arrays(0); var B:PackedInt32Array=a[Mesh.ARRAY_BONES]; var We:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
 raw=a; joints=B; pull=We
 for i in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
  var best:=0
  for q in 4: if We[i*4+q]>We[i*4+best]: best=q
  var n:=String(skin.skin.get_bind_name(B[i*4+best])); owner_of.append((n if n!="" else sk.get_bone_name(skin.skin.get_bind_bone(B[i*4+best]))).trim_prefix("mixamorig_"))
 for side in ["Right","Left"]: # how the hands look at rest: fingers down along the hand, palm to the thigh
  var h:Transform3D=sk.get_bone_global_rest(bone(side+"Hand")); var s:=1.0 if side=="Right" else -1.0
  rest_hand[side]={"basis":h.basis.orthonormalized(),"from":frame(Vector3(.011,-.047,.017*s),Vector3(0,0,-s),side)}
 gun=glb("ncannon.glb" if hip else "cannon.glb"); (turned if hip else strip).call(gun); sk.add_child(gun); solid=MeshInstance3D.new(); sk.add_child(solid)
 if OS.get_environment("GREY")!="": # the pose alone: no colour that an artist could copy
  for m in [skin.mesh.surface_get_material(0)]+gun.find_children("*","MeshInstance3D").map(func(n): return n.mesh.surface_get_material(0)):
   var im:Image=(m as BaseMaterial3D).albedo_texture.get_image(); if im.is_compressed(): im.decompress()
   im.adjust_bcs(1.05,1.0,0.0); m.albedo_texture=ImageTexture.create_from_image(im)
 var given:=OS.get_environment("O"); var more:Variant=JSON.parse_string(given) if given!="" else null
 if more is Dictionary: O.merge(more,true)
 var job:=OS.get_environment("JOB"); var long:float=anim.get_animation(O.get("motion","run")).length
 if job=="stride": await stride(cam,long); quit(); return
 if job=="aims": await aims(cam,long); quit(); return
 # yaw 0: from her right side (she runs to the right of the picture). PI/2: from behind. -PI/2: from the front. PI: from her left side
 var views:=[[.65,.16],[PI*.5,.14],[0.0,.0],[-PI*.5,.0]]; var times:=[float(OS.get_environment("AT"))*long]; var size:=.86; var shift:=.16; var cell:=Vector2i(800,590); var columns:=2
 if job=="hands": views=[[.35,-.1],[PI*.62,.25],[-PI*.35,.0],[PI,.0]]; size=.42; shift=.20
 if job=="guide": views=[[O.view,O.pitch]]; size=1.48; cell=Vector2i(1024,1024); columns=1
 if job=="run": views=[[.65,.16]]; times=[]; size=1.3; shift=-.02; cell=Vector2i(480,540); columns=5; for k in 10: times.append(long*k/10.0)
 var rows:=ceili(views.size()*times.size()/float(columns)); var sheet:=Image.create(cell.x*columns+6*(columns-1),cell.y*rows+6*(rows-1),false,Image.FORMAT_RGB8); sheet.fill(Color.WHITE); var n:=0
 for t in times:
  pose(t); print(snappedf(t,.01)," ",told)
  for v in views:
   var mid:Vector3=sk.global_transform*g("Hips").origin if job in ["run","guide"] else sk.global_transform*(g("Neck").origin.lerp(gun.position,.5))
   cam.size=size; cam.transform=Transform3D(Basis(Vector3.UP,-v[0])*Basis(Vector3.RIGHT,-v[1]),Vector3.ZERO); cam.position=mid+cam.basis.z*5+(Vector3.UP*shift*-.5 if not job in ["run","guide"] else cam.basis.x*(.03*size)+cam.basis.y*(.02*size) if job=="guide" else Vector3.ZERO)
   for i in 3: await process_frame
   var im:=root.get_texture().get_image(); var wide:=mini(W,roundi(H*cell.x/float(cell.y))); im=im.get_region(Rect2i((W-wide)/2,0,wide,H)); im.resize(cell.x,cell.y,Image.INTERPOLATE_LANCZOS); im.convert(Image.FORMAT_RGB8)
   sheet.blit_rect(im,Rect2i(Vector2i.ZERO,cell),Vector2i(n%columns*(cell.x+6),n/columns*(cell.y+6))); n+=1
 sheet.save_png(S+"hold_%s.png"%job); print("done"); quit()
# The whole running step as sheets for the real bridge: right and left, the cannon stays on her right shoulder and points to where the enemies come from.
# Each picture with the road under her, her head, the open end of the barrel, so that the game can lay it down like a finished drawing.
const STEPS_:=16
# She stands and AIMS (Stephen, January 2, 2:40 AM: "It never looks like it's aimed at the actual enemies"). One picture for each direction a shot takes on the
# screen, in degrees from straight up, minus is left. The camera looks along the road, so a small turn of her body is a large one on the glass.
const AIMS:=[-60,-50,-40,-30,-20,-10,0,10,20,30,40,50,60]
func yaw_for(glass:float,pitch:float,rise:float)->float: # found by halving: how far she turns so that the barrel has this direction on the glass
 var low:=0.0; var high:=1.5
 for i in 30:
  var y:=(low+high)*.5
  if atan2(cos(rise)*sin(y),cos(rise)*cos(y)*sin(pitch)+sin(rise)*cos(pitch))<absf(deg_to_rad(glass)): low=y
  else: high=y
 return -signf(glass)*low
func aims(cam:Camera3D,long:float):
 var out:=OS.get_environment("OUT"); var own:=O.duplicate(); var list:=[]; cam.size=1.56
 for k in AIMS.size():
  O=own.duplicate(); O.yaw=yaw_for(AIMS[k],own.pitch,own.rise)+float(own.get("slant",0.0)); O.twist=float(own.twist)+O.yaw*float(own.get("follow",.5)); pose(long*.2)
  list.append(await shot_of(cam,PI/2,"%s/stand_%02d.png"%[out,k])); list[-1].glass=AIMS[k]
 # and the same while she runs to the right (to the left the game shows it in a mirror, as today)
 var runs:=[]; var v:float=own.get("run_view",1.02)
 for glass in own.get("run_aims",[]):
  for k in STEPS_:
   O=own.duplicate(); O.erase("stands"); O.merge(own.get("run",{}),true); O.yaw=(PI/2-v)+yaw_for(glass,O.pitch,O.rise); O.twist=float(O.twist)+yaw_for(glass,O.pitch,O.rise)*float(own.get("follow",.5)); pose(long*fposmod(.2+k/float(STEPS_*2),1.0))
   runs.append(await shot_of(cam,v,"%s/run_%d_%02d.png"%[out,int(glass),k])); runs[-1].glass=glass
 var r:=FileAccess.open(out+"/run.json",FileAccess.WRITE); r.store_string(JSON.stringify(runs)); r.close()
 var f:=FileAccess.open(out+"/stand.json",FileAccess.WRITE); f.store_string(JSON.stringify(list)); f.close(); print("done")
func shot_of(cam:Camera3D,v:float,file:String)->Dictionary:
 var hips:Vector3=sk.global_transform*g("Hips").origin
 cam.transform=Transform3D(Basis(Vector3.UP,-v)*Basis(Vector3.RIGHT,-float(O.pitch)),Vector3.ZERO); cam.position=Vector3(hips.x,.62,hips.z)+cam.basis.z*5
 for i in 3: await process_frame
 root.get_texture().get_image().get_region(Rect2i(300,0,900,900)).save_png(file)
 var at:=func(p:Vector3)->Array: var q:=cam.unproject_position(p); return [q.x-300,q.y]
 var front:=0.0; for p in gun_points: front=minf(front,p.z)
 var end:Vector3=sk.global_transform*(gun.transform*Vector3(0,.0,front)); var back:Vector3=sk.global_transform*(gun.transform*Vector3(0,.0,-front*.6)); var head:Vector3=sk.global_transform*(g("Head").origin+Vector3(0,.12,0))
 return {"floor":at.call(Vector3(hips.x,0,hips.z)),"head":at.call(head),"tip":at.call(end),"stock":at.call(back),"wrist":[told.get("Right wrist bent"),told.get("Left wrist bent")],"reach":[told.get("Right reach"),told.get("Left reach")],"inside":told.get("body inside the cannon")}
func stride(cam:Camera3D,long:float):
 var out:=OS.get_environment("OUT"); var told_all:={}; var own:=O.duplicate(); var side:float=own.view; var bias:float=own.get("bias",0.0)
 cam.size=1.56
 for way_ in ["right","left"]:
  var right_:bool=way_=="right"; var v:float=side if right_ else PI-side
  O=own.duplicate(); O.yaw=(PI/2-v)-bias # bias: how far to her right of straight ahead
  O.twist=own.twist if right_ else own.get("twist_left",.25)
  if not right_: O.lean=own.get("lean_left",own.lean)
  var list:=[]
  for k in STEPS_:
   pose(long*fposmod(.2+k/float(STEPS_*2),1.0))
   var hips:Vector3=sk.global_transform*g("Hips").origin
   cam.transform=Transform3D(Basis(Vector3.UP,-v)*Basis(Vector3.RIGHT,-float(O.pitch)),Vector3.ZERO); cam.position=Vector3(hips.x,.62,hips.z)+cam.basis.z*5
   for i in 3: await process_frame
   var im:=root.get_texture().get_image().get_region(Rect2i(300,0,900,900)); im.save_png("%s/%s_%02d.png"%[out,way_,k])
   var at:=func(p:Vector3)->Array: var q:=cam.unproject_position(p); return [q.x-300,q.y]
   var front:=0.0; for p in gun_points: front=minf(front,p.z)
   var end:Vector3=sk.global_transform*(gun.transform*Vector3(0,.035,front)); var head:Vector3=sk.global_transform*(g("Head").origin+Vector3(0,.12,0))
   list.append({"floor":at.call(Vector3(hips.x,0,hips.z)),"head":at.call(head),"tip":at.call(end),"wrist":[told.get("Right wrist bent"),told.get("Left wrist bent")],"reach":[told.get("Right reach"),told.get("Left reach")],"rest":[told.get("shoulder under the stock"),told.get("gap under the stock")]})
  told_all[way_]=list
 var f:=FileAccess.open(out+"/told.json",FileAccess.WRITE); f.store_string(JSON.stringify(told_all)); f.close(); print("done")
