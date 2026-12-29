extends "res://stage/puppet.gd"

# Poses the skinned commander from battle time, never from an animation
# player, so Pause, Comment and replays always show the same frame.
class Foot:
 var foot:=Node3D.new()

const AIM:="fire"
const RUN:="run"
const HEIGHT:=5.0
const TURN:=1.05
var legs:=[Foot.new(),Foot.new()]
var spine:=Node3D.new()
var root:Node3D
var model:Node3D
var gun:Node3D
var up:Vector3
var sole:=INF
var travel:=0.0

func _init(parent:Node3D):
 root=parent
 model=preload("res://stage/vega.glb").instantiate()
 root.add_child(model)
 model.scale=Vector3.ONE*HEIGHT
 model.rotation.y=PI/2
 attach(model,[AIM,RUN])
 for part in model.find_children("*","MeshInstance3D",true,false):
  var skin:BaseMaterial3D=part.mesh.surface_get_material(0).duplicate()
  skin.metallic=.1
  skin.metallic_texture=null
  skin.roughness=.62
  skin.roughness_texture=null
  skin.rim_enabled=true
  skin.rim=.35
  skin.rim_tint=.4
  part.material_override=skin
 gun=Node3D.new()
 root.add_child(gun)
 var weapon:Node3D=preload("res://stage/cannon.glb").instantiate()
 gun.add_child(weapon)
 gun.scale=Vector3.ONE*HEIGHT*.44
 for leg in legs: root.add_child(leg.foot)
 root.add_child(spine)
 # Hip rotations are relative to the root bone, which has its own tilt.
 var base:=skeleton.global_basis*skeleton.get_bone_global_pose(skeleton.get_bone_parent(bones.Hips)).basis
 up=(base.inverse()*Vector3.UP).normalized()
 pose_clip(AIM,.2)
 sole=feet_level()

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

func tip()->Vector3:
 return gun.global_transform*Vector3(0,.09,-.5)
