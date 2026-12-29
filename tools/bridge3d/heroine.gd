extends "res://stage/puppet.gd"

# Poses the skinned commander from battle time, never from an animation
# player, so Pause, Comment and replays always show the same frame.
class Foot:
 var foot:=Node3D.new()

const AIM:="fire"
const RUN:="run"
const HEIGHT:=5.0
const TURN:=1.05
# What differs between commanders. Heights are fractions of the figure.
const LOOKS:=[
 {"model":preload("res://stage/vega.glb"),"tie":.84,"span":.30,"hair_sat":[0.0,.24],"hair_x":-.052,"suit":false,"skirt":false,"flow":.22,"gun":Color.WHITE,"length":1.0},
 {"model":preload("res://stage/nyx.glb"),"tie":.93,"span":.33,"hair_sat":[.27,1.0],"hair_x":-.036,"suit":true,"skirt":true,"flow":1.0,"gun":Color("b48cff"),"length":1.35}]
var look:Dictionary
var paint:=ShaderMaterial.new()
var sway=preload("res://stage/sway.gd").new()
var skirt:MeshInstance3D
var legs:=[Foot.new(),Foot.new()]
var spine:=Node3D.new()
var root:Node3D
var model:Node3D
var gun:Node3D
var up:Vector3
var sole:=INF
var travel:=0.0

func _init(parent:Node3D,who:int=0,rig_only:=false):
 root=parent
 look=LOOKS[who]
 model=look.model.instantiate()
 root.add_child(model)
 model.scale=Vector3.ONE*HEIGHT
 model.rotation.y=PI/2
 attach(model,[AIM,RUN])
 # Film playback uses the bones but never displays this mesh.
 if not rig_only: dress(model.find_children("*","MeshInstance3D",true,false)[0])
 gun=Node3D.new()
 root.add_child(gun)
 var weapon:Node3D=preload("res://stage/cannon.glb").instantiate()
 gun.add_child(weapon)
 gun.scale=Vector3(1,1,look.length)*HEIGHT*.44
 if look.gun!=Color.WHITE:
  for part in weapon.find_children("*","MeshInstance3D",true,false):
   var tint:BaseMaterial3D=part.mesh.surface_get_material(0).duplicate()
   tint.albedo_color=look.gun
   part.material_override=tint
 if look.skirt: sew()
 for leg in legs: root.add_child(leg.foot)
 root.add_child(spine)
 # Hip rotations are relative to the root bone, which has its own tilt.
 var base:=skeleton.global_basis*skeleton.get_bone_global_pose(skeleton.get_bone_parent(bones.Hips)).basis
 up=(base.inverse()*Vector3.UP).normalized()
 pose_clip(AIM,.2)
 sole=feet_level()
 hip_height=place_of("Hips").y-root.global_position.y-sole

# Paint motion masks from the rest pose and keep loose hair on the head bone.
func dress(part:MeshInstance3D):
 var skin:BaseMaterial3D=part.mesh.surface_get_material(0)
 var picture:Image=skin.albedo_texture.get_image()
 if picture.is_compressed(): picture.decompress()
 var arrays:=part.mesh.surface_get_arrays(0)
 var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
 var joints:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
 var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
 var marks:=PackedVector2Array()
 var rest:=PackedColorArray()
 var box:=part.mesh.get_aabb()
 var head:=part.skin.get_bind_count()
 for i in part.skin.get_bind_count():
  if part.skin.get_bind_name(i)=="mixamorig_Head" or part.skin.get_bind_bone(i)==bones.Head: head=i
 var each:=joints.size()/points.size()
 for i in points.size():
  var v:=points[i]
  var h:=(v.y-box.position.y)/box.size.y
  var tone:=picture.get_pixel(mini(int(fposmod(uvs[i].x,1)*picture.get_width()),picture.get_width()-1),mini(int(fposmod(uvs[i].y,1)*picture.get_height()),picture.get_height()-1))
  var strand:=0.0
  if v.x<look.hair_x and h>.53 and h<look.tie and (tone.v>.24 and absf(v.z)>.045 and h>.63 if look.skirt else tone.v>.5 and (h>.70 or absf(v.z)<.03)) and tone.s>=look.hair_sat[0] and tone.s<=look.hair_sat[1]:
   strand=clampf((look.tie-h)/look.span,0,1)
   if look.skirt:
    for k in each:
     joints[i*each+k]=head
     weights[i*each+k]=1.0 if k==0 else 0.0
  # Soft areas ease out to nothing at their borders.
  var side:=absf(v.z)
  var chest:=smoothstep(.030,.070,v.x)*smoothstep(.695,.725,h)*(1-smoothstep(.765,.80,h))*(1-smoothstep(.06,.085,side))
  var seat:=smoothstep(.012,.045,-v.x)*smoothstep(.475,.515,h)*(1-smoothstep(.565,.60,h))*(1-smoothstep(.07,.10,side))
  marks.append(Vector2(strand,maxf(chest,seat*.7) if strand==0 else 0.0))
  rest.append(Color(h,side*5,v.x+.5,1.0))
 arrays[Mesh.ARRAY_BONES]=joints
 arrays[Mesh.ARRAY_WEIGHTS]=weights
 arrays[Mesh.ARRAY_TEX_UV2]=marks
 arrays[Mesh.ARRAY_COLOR]=rest
 var mesh:=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 paint.shader=preload("res://stage/heroine.gdshader")
 paint.set_shader_parameter("skin",skin.albedo_texture)
 paint.set_shader_parameter("bumps",skin.normal_texture)
 paint.set_shader_parameter("suit",look.suit)
 mesh.surface_set_material(0,paint)
 part.mesh=mesh
 part.extra_cull_margin=2

# The skirt is its own ring of cloth around the hips, open at the bottom.
const WAIST:=.625
const HEM:=.502
func sew():
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var around:=72
 var down:=9
 for row in down+1:
  var t:=row/float(down)
  for k in around+1:
   var turn:=k*TAU/around
   var wide:=lerpf(.083,.146,pow(t,.82))*HEIGHT
   var deep:=lerpf(.068,.138,pow(t,.82))*HEIGHT
   st.set_uv(Vector2(k/float(around),t))
   st.set_normal(Vector3(cos(turn),.35,sin(turn)).normalized())
   st.add_vertex(Vector3(cos(turn)*wide,(WAIST-(WAIST-HEM)*t)*HEIGHT,sin(turn)*deep))
 for row in down:
  for k in around:
   var a:=row*(around+1)+k
   for id in [a,a+1,a+around+1,a+1,a+around+2,a+around+1]: st.add_index(id)
 skirt=MeshInstance3D.new()
 skirt.mesh=st.commit()
 var cloth:=ShaderMaterial.new()
 cloth.shader=preload("res://stage/skirt.gdshader")
 cloth.render_priority=3
 skirt.material_override=cloth
 skirt.extra_cull_margin=2
 root.add_child(skirt)

# Follow the pelvis: its place, its heading and a share of its tilt.
func drape(seconds:float):
 var hips:=place_of("Hips")
 var across:=place_of("LeftUpLeg")-place_of("RightUpLeg")
 var yaw:=atan2(-across.z,across.x)
 if absf(wrapf(yaw,-PI,PI))>PI/2: yaw+=PI
 var tilt:=clampf(asin(clampf(across.normalized().y,-1,1)),-.25,.25)*(1.0 if across.x>0 else -1.0)
 skirt.global_basis=Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,tilt*.7)
 skirt.global_position=hips-skirt.global_basis*Vector3(0,hip_height,0)
 var cloth:ShaderMaterial=skirt.material_override
 var back:=skirt.global_transform.affine_inverse()
 cloth.set_shader_parameter("clock",seconds)
 cloth.set_shader_parameter("swing",back.basis*sway.cloth.at)
 cloth.set_shader_parameter("lift",sway.lift)
 for pair in [["a","Left"],["b","Right"]]:
  cloth.set_shader_parameter("hip_"+pair[0],back*place_of(pair[1]+"UpLeg"))
  cloth.set_shader_parameter("knee_"+pair[0],back*place_of(pair[1]+"Leg"))
var hip_height:=0.0

func feet_level()->float:
 return lowest()-root.global_position.y

func legs_only(bone:int)->float:
 return 1.0 if lower(bone) else 0.0

# Firing stances. Places are fractions of her height from the spot she holds:
# x to her right, y up, z back toward the camera. Angles are in radians.
const STANCES:=[
 {"name":"HIP POP","hips":Vector3(-.045,-.012,0),"yaw":-.10,"roll":-.19,"left":Vector3(-.060,0,-.030),"right":Vector3(.110,0,.030),"toes":[.18,-.60],"heel":.0,
  "spine":Vector3(-.09,-.10,.17),"head":Vector3(.02,.05,.09),"rh":Vector3(.105,.690,-.150),"lh":Vector3(.050,.715,-.325),"gun":Vector3(.03,.03,0)},
 {"name":"SIDE-ON","hips":Vector3(0,-.030,.02),"yaw":-1.05,"roll":0.0,"left":Vector3(-.03,0,-.135),"right":Vector3(.045,0,.150),"toes":[-.25,-1.25],"heel":0.0,
  "spine":Vector3(-.16,.10,0.0),"head":Vector3(-.02,.72,-.04),"rh":Vector3(.085,.765,-.150),"lh":Vector3(.045,.775,-.330),"gun":Vector3(.02,0,0)},
 {"name":"LOW LUNGE","hips":Vector3(-.030,-.060,.02),"yaw":-.30,"roll":.05,"left":Vector3(-.120,0,-.120),"right":Vector3(.130,0,.130),"toes":[.20,-.75],"heel":0.0,
  "spine":Vector3(.20,.06,-.05),"head":Vector3(-.16,.22,0),"rh":Vector3(.170,.560,-.060),"lh":Vector3(.105,.610,-.235),"gun":Vector3(.0,.0,0)},
 {"name":"GLANCE BACK","hips":Vector3(.030,-.010,0),"yaw":1.05,"roll":.13,"left":Vector3(-.045,0,.105),"right":Vector3(.030,0,-.045),"toes":[1.15,.75],"heel":0.0,
  "spine":Vector3(-.10,.75,.05),"head":Vector3(-.02,2.05,.06),"rh":Vector3(.120,.770,-.300),"lh":null,"gun":Vector3(.04,-.03,0)}]
var stance:=0
# The victory spin: one full turn and a jump, gun held high.
const CHEER_TIME:=1.35
var cheer:=-1.0
var rest_turn:={}

func at(spot:Vector3)->Vector3: return root.global_position+spot*HEIGHT

func pose(move,seconds:float=0.0,kick:float=0.0,lean:float=0.0):
 var power:float=move.effort
 var s:Dictionary=STANCES[stance]
 var hold:=1.0-power
 var breath:=sin(seconds*2.2)
 skeleton.reset_bone_poses()
 model.position=Vector3.ZERO
 root.rotation=Vector3.ZERO
 var joy:=0.0
 var leap:=0.0
 if cheer>=0 and cheer<CHEER_TIME:
  joy=smoothstep(0,.16,cheer)*(1-smoothstep(CHEER_TIME-.22,CHEER_TIME,cheer))
  leap=sin(PI*clampf((cheer-.18)/.80,0,1))
 if rest_turn.is_empty():
  for name in ["LeftFoot","RightFoot","LeftToeBase","RightToeBase","Head","Hips"]: rest_turn[name]=world_turn(name)
  rest_hips=place_of("Hips")-root.global_position
 # Hips first: every other part hangs from them.
 turn("Hips",Vector3.BACK,s.roll*hold+.012*breath*hold)
 turn("Hips",Vector3.UP,s.yaw*hold)
 var hip:Vector3=s.hips*hold
 hip.y+=.0035*breath*hold
 var ground:=root.global_position.y
 model.position+=at(hip)+Vector3(rest_hips.x*0,rest_hips.y,0)-place_of("Hips")
 for side in ["Left","Right"]:
  var foot:Vector3=s[side.to_lower()]
  # Knees tuck in the air, one higher than the other.
  foot.y+=leap*(.17 if side=="Right" else .06)
  foot.z+=leap*(.10 if side=="Right" else .03)
  var ankle:float=.043+(.035*s.heel if side=="Right" else 0.0)
  var knee:=Vector3.FORWARD.rotated(Vector3.UP,s.toes[0 if side=="Left" else 1])
  reach(side+"UpLeg",side+"Leg",side+"Foot",at(foot+Vector3(0,ankle,0)),knee)
  face(side+"Foot",rest_turn[side+"Foot"],s.toes[0 if side=="Left" else 1],-.45*s.heel if side=="Right" else 0.0)
 if power>0:
  var planted:=lowest()
  pose_clip(RUN,move.run_phase/TAU*lengths[RUN]*.5+lengths[RUN]*.1,power,legs_only)
  turn("Hips",Vector3.UP,-move.heading*TURN*power)
  # The run clip travels, so pin the hips over the commander's position.
  var drift:=place_of("Hips")-at(hip)
  model.position-=Vector3(drift.x,0,drift.z)
  # Ease from the stance's contact height to the run's, never above either.
  model.position.y+=lerpf(planted,ground+sole,power)-lowest()
 # Bring the chest back toward the enemy from wherever the hips point.
 var twist:float=-(s.yaw*hold-move.heading*TURN*power)
 for part in ["Spine","Spine1","Spine2"]:
  turn(part,Vector3.UP,(twist*.8+s.spine.y)/3)
  turn(part,Vector3.RIGHT,(s.spine.x+.10*power-kick*.10+.016*sin(seconds*3.1))/3)
  turn(part,Vector3.BACK,(s.spine.z*hold-lean*.13)/3)
 face("Head",rest_turn.Head,s.head.y*hold,s.head.x)
 turn("Head",Vector3.BACK,s.head.z*hold)
 # Recoil runs up the arm that holds the gun.
 var recoil:=Vector3(0,.012,.030)*kick
 var chest:=(place_of("Spine2")-at(Vector3(0,.72,0)))/HEIGHT*.6
 var right:Vector3=at((s.rh as Vector3).lerp(Vector3(.135,1.01,-.045),joy)+chest+recoil)
 reach("RightArm","RightForeArm","RightHand",right,Vector3(.75,-1,.35))
 if s.lh!=null: reach("LeftArm","LeftForeArm","LeftHand",at((s.lh as Vector3).lerp(Vector3(-.175,1.0,-.03),joy)+chest+recoil),Vector3(-.75,-1,.1))
 else:
  # The free hand rests on her hip and lifts for balance as she runs.
  var perch:=place_of("LeftUpLeg").lerp(place_of("Hips"),.15)+Vector3(-.052,.075,-.015)*HEIGHT
  var swing_out:=place_of("LeftArm")+Vector3(-.13,-.17,.05+.05*sin(move.run_phase))*HEIGHT
  reach("LeftArm","LeftForeArm","LeftHand",perch.lerp(swing_out,power),Vector3(-1,-.15,.9))
 for i in 2: legs[i].foot.global_position=place_of(["RightFoot","LeftFoot"][i])
 spine.global_position=place_of("Spine2")
 gun.rotation=s.gun+Vector3(kick*.10+1.05*joy,0,-lean*.1)
 gun.global_position=place_of("RightHand")-gun.global_basis*GRIP
 trail(seconds,kick)
 if joy>0:
  root.rotation.y=TAU*smoothstep(.12,.98,cheer)
  root.position.y+=leap*1.55
const GRIP:=Vector3(0,-.12,.03)
var rest_hips:Vector3

# Springs see the torso move through the world, not just the root.
func trail(seconds:float,kick:float):
 sway.move(seconds,place_of("Spine1"),kick)
 var into:=skeleton.global_basis.inverse()
 paint.set_shader_parameter("clock",seconds)
 paint.set_shader_parameter("hair",into*sway.hair.at*look.flow)
 paint.set_shader_parameter("soft",into*sway.soft.at)
 if skirt: drape(seconds)

func tip()->Vector3:
 return gun.global_transform*Vector3(0,.125,-.5)
