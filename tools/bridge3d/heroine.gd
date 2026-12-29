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

func _init(parent:Node3D,who:int=0):
 root=parent
 look=LOOKS[who]
 model=look.model.instantiate()
 root.add_child(model)
 model.scale=Vector3.ONE*HEIGHT
 model.rotation.y=PI/2
 attach(model,[AIM,RUN])
 dress(model.find_children("*","MeshInstance3D",true,false)[0])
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

# Aim with the torso while the hips and legs turn into the run.
func pose(move,seconds:float=0.0,kick:float=0.0,lean:float=0.0):
 model.position=Vector3.ZERO
 pose_clip(AIM,.24+.05*sin(seconds*2.1))
 var power:float=move.effort
 var aim:=skeleton.get_bone_global_pose(bones.Spine).basis.get_rotation_quaternion()
 if power>0:
  pose_clip(RUN,move.run_phase/TAU*lengths[RUN]*.5+lengths[RUN]*.1,power,legs_only)
  var hips:int=bones.Hips
  var facing:=Quaternion(up,-move.heading*TURN*power)
  skeleton.set_bone_pose_rotation(hips,facing*skeleton.get_bone_pose_rotation(hips))
 var parent:=skeleton.get_bone_global_pose(bones.Hips).basis.get_rotation_quaternion()
 var bank:=Quaternion((skeleton.global_basis.inverse()*Vector3.BACK).normalized(),-lean*.13)
 var push:=Quaternion((skeleton.global_basis.inverse()*Vector3.RIGHT).normalized(),kick*.07+.012*sin(seconds*3.7))
 skeleton.set_bone_pose_rotation(bones.Spine,parent.inverse()*(push*bank*aim))
 # The lowest sole always rests on the deck.
 # The run clip travels, so pin the hips over the commander's position.
 var drift:=place_of("Hips")-root.global_position
 model.position=Vector3(-drift.x,sole-feet_level(),-drift.z)
 for i in 2: legs[i].foot.global_position=place_of(["RightFoot","LeftFoot"][i])
 spine.global_position=place_of("Spine2")
 var right:=place_of("RightHand")
 gun.global_position=right.lerp(place_of("LeftHand"),.42)+Vector3(.34,-.30,-.62+kick*.22)
 gun.rotation=Vector3(.03+kick*.05,-.05,-lean*.1)
 trail(seconds,kick)

# Springs see the torso move through the world, not just the root.
func trail(seconds:float,kick:float):
 sway.move(seconds,place_of("Spine1"),kick)
 var into:=skeleton.global_basis.inverse()
 paint.set_shader_parameter("clock",seconds)
 paint.set_shader_parameter("hair",into*sway.hair.at*look.flow)
 paint.set_shader_parameter("soft",into*sway.soft.at)
 if skirt: drape(seconds)

func tip()->Vector3:
 return gun.global_transform*Vector3(0,.09,-.5)
