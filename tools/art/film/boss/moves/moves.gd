extends "res://stage/puppet.gd"
# Boss 1's attacks as movement of the whole body (Stephen, January 1, 185). Everything is set in his own space:
# x to picture right, y up, z toward the player. Lengths are in legs. Angles in degrees, turning to picture right is plus.
var model:Node3D
var stride:={"Left":Vector3.ZERO,"Right":Vector3.ZERO} # where each foot is beside its place in the pose, y is how high
var parent:Node3D
var blade:MeshInstance3D
var leg:=1.0
var high:=1.0
var home:={} # feet at rest
var rest_hips:Vector3
var ground:=0.0
var rest:={} # world turn of each bone at rest

func _init(where:Node3D,height:float,skin:Material):
 parent=where
 high=height
 model=preload("res://stage/dreadnought.glb").instantiate()
 where.add_child(model)
 attach(model,["walk"])
 var shape:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
 if skin: shape.material_override=skin
 shape.extra_cull_margin=6
 if ResourceLoader.exists("res://stage/cast.gdshader"):
  var cast:=ShaderMaterial.new()
  cast.shader=load("res://stage/cast.gdshader")
  shape.material_overlay=cast
 var box:=shape.mesh.get_aabb()
 model.scale=Vector3.ONE*height/box.size.y
 model.rotation.y=-PI/2
 ground=-box.position.y*height/box.size.y
 model.position.y=ground
 skeleton.reset_bone_poses()
 leg=place_of("LeftUpLeg").distance_to(place_of("LeftLeg"))+place_of("LeftLeg").distance_to(place_of("LeftFoot"))
 rest_hips=local(place_of("Hips"))
 for side in ["Left","Right"]: home[side]=local(place_of(side+"Foot"))
 for name in ["Hips","Spine","Spine1","Spine2","Head","LeftFoot","RightFoot"]: rest[name]=world_turn(name)
 # the energy sword on the stump of his right arm
 blade=MeshInstance3D.new()
 var prism:=PrismMesh.new()
 prism.size=Vector3(.20,1.0,.06)
 blade.mesh=prism
 var hot:=StandardMaterial3D.new()
 hot.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 hot.albedo_color=Color(1,.62,.28)
 blade.material_override=hot
 where.add_child(blade)
 var heart:=MeshInstance3D.new()
 var inner:=PrismMesh.new()
 inner.size=Vector3(.115,.90,.075)
 heart.mesh=inner
 heart.position.y=-.03
 var white:=StandardMaterial3D.new()
 white.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 white.albedo_color=Color(1,.97,.90)
 heart.material_override=white
 blade.add_child(heart)
 streak=MeshInstance3D.new()
 streak.mesh=ImmediateMesh.new()
 var glow:=StandardMaterial3D.new()
 glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 glow.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 glow.cull_mode=BaseMaterial3D.CULL_DISABLED
 glow.vertex_color_use_as_albedo=true
 streak.material_override=glow
 streak.extra_cull_margin=9
 where.add_child(streak)

var streak:MeshInstance3D
# The last moments of the blade as one drawn sweep: white at the edge, orange behind it, gone after nine pictures.
func show_at(keys:Array,frame:float):
 var path:=[]
 for i in 17:
  var when:=frame-i*.375
  if when<0: break
  pose(at(keys,when))
  path.append([blade.transform*Vector3(0,-.18,0),blade.transform*Vector3(0,.5,0)])
 pose(at(keys,frame))
 parent.force_update_transform()
 blade.force_update_transform()
 for part in blade.get_children(): part.force_update_transform()
 skeleton.force_update_all_bone_transforms()
 var mesh:ImmediateMesh=streak.mesh
 mesh.clear_surfaces()
 var far:=0.0
 for i in range(1,path.size()): far+=path[i][1].distance_to(path[i-1][1])
 if path.size()<3 or far<leg*.9: return
 mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in path.size()-1:
  var fade:=[1-i/float(path.size()-1),1-(i+1)/float(path.size()-1)]
  # Three flat steps of colour from the edge inward.
  for band in [[.62,1.0,Color(1,.96,.86)],[.34,.62,Color(1,.66,.28)],[.10,.34,Color(.96,.34,.14)]]:
   var a0:Vector3=path[i][0].lerp(path[i][1],band[0]); var a1:Vector3=path[i][0].lerp(path[i][1],band[1])
   var b0:Vector3=path[i+1][0].lerp(path[i+1][1],band[0]); var b1:Vector3=path[i+1][0].lerp(path[i+1][1],band[1])
   var one:=Color(band[2],.80*fade[0]*fade[0]); var two:=Color(band[2],.80*fade[1]*fade[1])
   for v in [[a0,one],[a1,one],[b1,two],[a0,one],[b1,two],[b0,two]]:
    mesh.surface_set_color(v[1]); mesh.surface_add_vertex(v[0])
 mesh.surface_end()

func local(point:Vector3)->Vector3: return parent.global_transform.affine_inverse()*point
func out(v:Vector3)->Vector3: return parent.global_basis*v

# One pose: a dictionary with every channel. All of them are numbers or vectors, so two poses can be mixed.
const CHANNELS:=["hips","yaw","lean","roll","twist","bow","tilt","look","nod","left","right","left_up","right_up","arm","fore","gun_arm","gun_fore","left_yaw","right_yaw"]
func pose(p:Dictionary):
 skeleton.reset_bone_poses()
 model.position=Vector3(0,ground,0)
 # hips: where they are and where they face
 whole("Hips",Quaternion(Vector3.UP,deg_to_rad(p.yaw))*Quaternion(Vector3.BACK,deg_to_rad(-p.roll))*Quaternion(Vector3.RIGHT,deg_to_rad(p.lean)))
 var now:=local(place_of("Hips"))
 model.position+=rest_hips+p.hips*leg-now
 # the chest turns further than the hips, a third in each part of the spine
 var share:=0.0
 for name in ["Spine","Spine1","Spine2"]:
  share+=1.0/3
  whole(name,Quaternion(Vector3.UP,deg_to_rad(p.yaw+p.twist*share))*Quaternion(Vector3.BACK,deg_to_rad(-lerpf(p.roll,p.tilt,share)))*Quaternion(Vector3.RIGHT,deg_to_rad(lerpf(p.lean,p.bow,share))))
 whole("Head",Quaternion(Vector3.UP,deg_to_rad(p.look))*Quaternion(Vector3.RIGHT,deg_to_rad(p.nod)))
 # feet stay where they are set, the knees follow
 for side in ["Left","Right"]:
  var spot:Vector3=p["left" if side=="Left" else "right"]
  var raised:float=p["left_up" if side=="Left" else "right_up"]
  raised+=stride[side].y
  var goal:Vector3=home[side]+Vector3(spot.x,raised,spot.z)*leg+Vector3(stride[side].x,0,stride[side].z)
  var sign:=1.0 if side=="Left" else -1.0
  var toward:Vector3=out(Vector3(sin(deg_to_rad(p["left_yaw" if side=="Left" else "right_yaw"])),0,1).normalized()+Vector3(sign*.35,0,0))
  reach(side+"UpLeg",side+"Leg",side+"Foot",parent.global_transform*goal,toward)
  whole(side+"Foot",Quaternion(Vector3.UP,deg_to_rad(p["left_yaw" if side=="Left" else "right_yaw"]))*Quaternion(Vector3.RIGHT,raised*1.6))
 # arms: where the upper arm points and where the forearm points. The blade is the forearm made longer.
 aim("RightArm","RightForeArm",p.arm)
 aim("RightForeArm","RightHand",p.fore)
 aim("LeftArm","LeftForeArm",p.gun_arm)
 aim("LeftForeArm","LeftHand",p.gun_fore)
 skeleton.set_bone_pose_scale(bones["RightHand"],Vector3.ONE*.02)
 var from:=local(place_of("RightForeArm"))
 var to:=local(place_of("RightHand"))
 var way:=(to-from).normalized()
 var long:float=leg*1.75
 var flat:=way.cross(Vector3(0,0,1))
 if flat.length()<.05: flat=Vector3.RIGHT
 flat=flat.normalized()
 blade.transform=Transform3D(Basis(flat*long*.75,way*long,flat.cross(way)*long*.75),to+way*long*.46)

func whole(name:String,turned:Quaternion):
 var bone:int=bones[name]
 var above:=(skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone))).basis.get_rotation_quaternion()
 var base:=parent.global_basis.get_rotation_quaternion()
 skeleton.set_bone_pose_rotation(bone,above.inverse()*(base*turned*base.inverse()*rest[name]))
func aim(bone:String,tip:String,way:Vector3): swing(bone,place_of(tip)-place_of(bone),out(way.normalized()))

static func mix(a:Dictionary,b:Dictionary,t:Dictionary)->Dictionary:
 var o:={}
 for key in CHANNELS:
  var k:float=t.get(key,t.all)
  if key in ["arm","fore","gun_arm","gun_fore"]: o[key]=a[key].normalized().slerp(b[key].normalized(),k) if a[key].normalized().dot(b[key].normalized())>-.98 else a[key].lerp(b[key],k)
  else: o[key]=lerp(a[key],b[key],k)
 return o

const STANCE:={"hips":Vector3(0,-.06,0),"yaw":0.0,"lean":4.0,"roll":0.0,"twist":0.0,"bow":8.0,"tilt":0.0,"look":0.0,"nod":4.0,
 "left":Vector3(.20,0,.05),"right":Vector3(-.20,0,0),"left_up":0.0,"right_up":0.0,"left_yaw":14.0,"right_yaw":-14.0,
 "arm":Vector3(-.62,-.72,.10),"fore":Vector3(-.42,-.80,.42),"gun_arm":Vector3(.62,-.74,.10),"gun_fore":Vector3(-.15,-.45,.88)}
static func with(base:Dictionary,change:Dictionary)->Dictionary:
 var o:=base.duplicate()
 for key in change: o[key]=change[key]
 return o

# THE SWEEP, blade from picture left to picture right.
static func sweep()->Array:
 var k0:=STANCE
 var k1:=with(k0,{"hips":Vector3(-.10,-.20,0),"yaw":-16.0,"lean":9.0,"twist":-10.0,"bow":15.0,"tilt":-4.0,"look":-2.0,"nod":2.0,"arm":Vector3(-.78,-.55,-.10),"fore":Vector3(-.66,-.66,.18),"gun_arm":Vector3(.55,-.72,.35),"gun_fore":Vector3(-.10,-.30,.95)})
 var k2:=with(k0,{"hips":Vector3(-.24,-.36,-.06),"yaw":-42.0,"lean":12.0,"roll":-6.0,"twist":-46.0,"bow":22.0,"tilt":-10.0,"look":-8.0,"nod":0.0,"left_yaw":4.0,"right_yaw":-34.0,
  "arm":Vector3(-.72,.06,-.70),"fore":Vector3(-.50,.46,-.74),"gun_arm":Vector3(.20,-.52,.83),"gun_fore":Vector3(-.10,-.05,.99)})
 var k3:=with(k2,{"hips":Vector3(-.04,-.33,.06),"yaw":14.0,"lean":10.0,"roll":2.0,"twist":-62.0,"bow":18.0,"tilt":-4.0,"look":-2.0,"left":Vector3(.46,0,.24),"left_up":.05,"left_yaw":26.0,"right_yaw":-20.0,
  "arm":Vector3(-.90,-.02,-.44),"fore":Vector3(-.88,.10,-.46),"gun_arm":Vector3(.55,-.50,.67),"gun_fore":Vector3(.30,-.15,.94)})
 var k4:=with(k3,{"hips":Vector3(.10,-.38,.14),"yaw":30.0,"roll":6.0,"twist":-18.0,"bow":24.0,"tilt":4.0,"look":4.0,"nod":6.0,"left_up":0.0,
  "arm":Vector3(-.62,-.28,.73),"fore":Vector3(-.40,-.36,.84),"gun_arm":Vector3(.85,-.45,.25),"gun_fore":Vector3(.75,-.25,.60)})
 var k5:=with(k4,{"hips":Vector3(.12,-.38,.14),"yaw":34.0,"roll":8.0,"twist":10.0,"bow":22.0,"tilt":8.0,"look":8.0,"right_yaw":4.0,
  "arm":Vector3(.18,-.32,.93),"fore":Vector3(.62,-.34,.71),"gun_arm":Vector3(.90,-.40,-.15),"gun_fore":Vector3(.95,-.20,.20)})
 var k6:=with(k5,{"hips":Vector3(.10,-.30,.08),"yaw":40.0,"roll":9.0,"twist":26.0,"bow":16.0,"tilt":12.0,"look":14.0,"nod":4.0,"right":Vector3(-.02,0,.10),"right_up":.14,"right_yaw":40.0,
  "arm":Vector3(.38,-.36,.85),"fore":Vector3(.89,.06,.45),"gun_arm":Vector3(.62,-.52,-.58),"gun_fore":Vector3(.85,-.35,-.38)})
 var k7:=with(k6,{"hips":Vector3(.14,-.40,.06),"yaw":32.0,"twist":14.0,"bow":24.0,"tilt":9.0,"look":8.0,"nod":8.0,"right_up":0.0,"right":Vector3(.02,0,.06),
  "arm":Vector3(.34,-.52,.78),"fore":Vector3(.66,-.60,.45),"gun_arm":Vector3(.80,-.58,-.10),"gun_fore":Vector3(.72,-.55,.42)})
 var k8:=with(k0,{"hips":Vector3(.06,-.14,.03),"yaw":18.0,"twist":8.0,"bow":14.0,"look":4.0,"left":Vector3(.46,0,.16),"right":Vector3(-.04,0,.03),
  "arm":Vector3(.02,-.84,.54),"fore":Vector3(.22,-.82,.52),"gun_arm":Vector3(.72,-.68,.05),"gun_fore":Vector3(.25,-.52,.82)})
 # [pose, pictures at 60 a second on the way to it, how it gets there, pictures it is held]
 return [[k0,0,"",0],[k1,8,"out",0],[k2,11,"out",22],[k3,7,"in",0],[k4,5,"",0],[k5,5,"",2],[k6,10,"out",0],[k7,10,"both",0],[k8,22,"both",0],[k0,20,"both",0]]
const NAMES:=["stance","sink","wound up","hips first","blade passes","contact","over-swing","caught","push up","stance"]

static func length(keys:Array)->int:
 var n:=0
 for k in keys: n+=k[1]+k[3]
 return n
# Where he is after so many pictures. In each move the hips go first, the chest after them, the arm and the blade last.
static func at(keys:Array,frame:float)->Dictionary:
 var t:=frame
 for i in range(1,keys.size()):
  var k:Array=keys[i]
  if t<k[1]:
   var u:float=t/k[1]
   if i==3: return mix(keys[i-1][0],k[0],{"all":ease_of("out",u),"twist":u*u*u,"bow":u*u,"tilt":u*u,"arm":u*u*u,"fore":u*u*u*u,"look":u*u})
   return mix(keys[i-1][0],k[0],{"all":ease_of(k[2],u),"arm":ease_of(k[2],lag(u,.10)),"fore":ease_of(k[2],lag(u,.20)),"twist":ease_of(k[2],lag(u,.06)),"look":ease_of(k[2],lag(u,.12)),"gun_fore":ease_of(k[2],lag(u,.12))})
  t-=k[1]
  if t<k[3]:
   # Held, but alive: a tremble that grows while he is wound up.
   var held:Dictionary=k[0].duplicate()
   if i==2:
    var coil:float=smoothstep(0,1,t/k[3])
    held.twist+=-9*coil+sin(frame*2.3)*2.2*coil
    held.yaw+=-4*coil
    held.hips+=Vector3(-.02,-.05,0)*coil
    held.fore=(held.fore+Vector3(.06,.16,-.06)*coil+Vector3(0,.02*sin(frame*2.9),0)*coil).normalized()
   return held
  t-=k[3]
 return keys[-1][0]
static func lag(u:float,by:float)->float: return clampf((u-by)/(1-by),0,1)
static func ease_of(how:String,u:float)->float:
 match how:
  "in": return u*u
  "out": return 1-(1-u)*(1-u)
  "both": return u*u*(3-2*u)
 return u
