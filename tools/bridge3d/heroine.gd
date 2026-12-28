extends RefCounted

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
var skeleton:Skeleton3D
var clips:={}
var lengths:={}
var bones:={}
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
 skeleton=model.find_children("*","Skeleton3D",true,false)[0]
 var player:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
 for key in [AIM,RUN]:
  var clip:=player.get_animation(key)
  lengths[key]=clip.length
  clips[key]=[]
  for track in clip.get_track_count():
   var type:=clip.track_get_type(track)
   if type!=Animation.TYPE_ROTATION_3D and type!=Animation.TYPE_POSITION_3D: continue
   var bone:=skeleton.find_bone(clip.track_get_path(track).get_concatenated_subnames())
   if bone>=0: clips[key].append([clip,track,type,bone])
 player.queue_free()
 for name in ["Hips","Spine","Spine2","RightHand","LeftHand","LeftFoot","RightFoot","LeftToeBase","RightToeBase"]:
  bones[name]=skeleton.find_bone("mixamorig_"+name)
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
 pose_clip(AIM,.2,1.0,-1)
 sole=lowest()

func pose_clip(key:String,seconds:float,weight:float,below:int):
 var t:=fposmod(seconds,lengths[key])
 for entry in clips[key]:
  var bone:int=entry[3]
  if below>=0 and not lower(bone): continue
  if entry[2]==Animation.TYPE_ROTATION_3D:
   var turn:Quaternion=entry[0].rotation_track_interpolate(entry[1],t)
   skeleton.set_bone_pose_rotation(bone,skeleton.get_bone_pose_rotation(bone).slerp(turn,weight) if weight<1 else turn)
  else:
   var spot:Vector3=entry[0].position_track_interpolate(entry[1],t)
   skeleton.set_bone_pose_position(bone,skeleton.get_bone_pose_position(bone).lerp(spot,weight) if weight<1 else spot)

func lower(bone:int)->bool:
 var name:=skeleton.get_bone_name(bone)
 return name.ends_with("Hips") or name.contains("Leg") or name.contains("Foot") or name.contains("Toe")

func place_of(name:String)->Vector3:
 return skeleton.global_transform*skeleton.get_bone_global_pose(bones[name]).origin

func lowest()->float:
 var y:=INF
 for name in ["LeftFoot","RightFoot","LeftToeBase","RightToeBase"]: y=minf(y,place_of(name).y-root.global_position.y)
 return y

# Aim with the torso while the hips and legs turn into the run.
func pose(move,seconds:float=0.0,kick:float=0.0,lean:float=0.0):
 model.position=Vector3.ZERO
 pose_clip(AIM,.24+.05*sin(seconds*2.1),1.0,-1)
 var power:float=move.effort
 var aim:=skeleton.get_bone_global_pose(bones.Spine).basis.get_rotation_quaternion()
 if power>0:
  pose_clip(RUN,move.run_phase/TAU*lengths[RUN]*.5+lengths[RUN]*.1,power,bones.Hips)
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
 model.position=Vector3(-drift.x,sole-lowest(),-drift.z)
 for i in 2: legs[i].foot.global_position=place_of(["RightFoot","LeftFoot"][i])
 spine.global_position=place_of("Spine2")
 var right:=place_of("RightHand")
 gun.global_position=right.lerp(place_of("LeftHand"),.42)+Vector3(.34,-.30,-.62+kick*.22)
 gun.rotation=Vector3(.03+kick*.05,-.05,-lean*.1)

func tip()->Vector3:
 return gun.global_transform*Vector3(0,.09,-.5)
