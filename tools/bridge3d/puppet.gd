extends RefCounted

# Poses a skinned character straight from its clips at a given battle time.
# No animation player runs, so Pause, Comment and replays show equal frames.
var skeleton:Skeleton3D
var clips:={}
var lengths:={}
var bones:={}

func attach(model:Node3D,keys:Array):
 skeleton=model.find_children("*","Skeleton3D",true,false)[0]
 var player:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
 for key in keys:
  var clip:=player.get_animation(key)
  lengths[key]=clip.length
  clips[key]=[]
  for track in clip.get_track_count():
   var type:=clip.track_get_type(track)
   if type!=Animation.TYPE_ROTATION_3D and type!=Animation.TYPE_POSITION_3D: continue
   var bone:=skeleton.find_bone(clip.track_get_path(track).get_concatenated_subnames())
   if bone>=0: clips[key].append([clip,track,type,bone])
 player.queue_free()
 for i in skeleton.get_bone_count(): bones[skeleton.get_bone_name(i).trim_prefix("mixamorig_")]=i

# Weight each bone separately: only maps a bone index to 0..1.
func pose_clip(key:String,seconds:float,weight:float=1.0,only:Callable=Callable()):
 var t:=fposmod(seconds,lengths[key])
 for entry in clips[key]:
  var bone:int=entry[3]
  var share:float=weight*only.call(bone) if only.is_valid() else weight
  if share<=0: continue
  if entry[2]==Animation.TYPE_ROTATION_3D:
   var turn:Quaternion=entry[0].rotation_track_interpolate(entry[1],t)
   skeleton.set_bone_pose_rotation(bone,skeleton.get_bone_pose_rotation(bone).slerp(turn,share) if share<1 else turn)
  else:
   var spot:Vector3=entry[0].position_track_interpolate(entry[1],t)
   skeleton.set_bone_pose_position(bone,skeleton.get_bone_pose_position(bone).lerp(spot,share) if share<1 else spot)

func lower(bone:int)->bool:
 var name:=skeleton.get_bone_name(bone)
 return name.ends_with("Hips") or name.contains("Leg") or name.contains("Foot") or name.contains("Toe")

func place_of(name:String)->Vector3:
 return skeleton.global_transform*skeleton.get_bone_global_pose(bones[name]).origin

func lowest()->float:
 var y:=INF
 for name in ["LeftFoot","RightFoot","LeftToeBase","RightToeBase"]: y=minf(y,place_of(name).y)
 return y

# Swing a bone so the direction from becomes to. Both are in world space.
func swing(name:String,from:Vector3,to:Vector3):
 var a:=from.normalized()
 var b:=to.normalized()
 var axis:=a.cross(b)
 if axis.length_squared()<1e-9: return
 turn(name,axis.normalized(),a.angle_to(b))

# Two-bone reach: the elbow or knee bends toward pole.
func reach(upper:String,lower:String,end:String,target:Vector3,pole:Vector3):
 var start:=place_of(upper)
 var a:=start.distance_to(place_of(lower))
 var b:=place_of(lower).distance_to(place_of(end))
 var line:=target-start
 var d:=clampf(line.length(),absf(a-b)+.01,a+b-.004)
 var dir:=line.normalized()
 var along:=(a*a-b*b+d*d)/(2*d)
 var side:=(pole-dir*pole.dot(dir)).normalized()
 var joint:=start+dir*along+side*sqrt(maxf(0,a*a-along*along))
 swing(upper,place_of(lower)-start,joint-start)
 swing(lower,place_of(end)-place_of(lower),start+dir*d-place_of(lower))

# Face a bone the way it faced at rest, turned by yaw around the vertical.
func face(name:String,rest:Quaternion,yaw:float,pitch:float=0.0):
 var bone:int=bones[name]
 var parent:=(skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone))).basis.get_rotation_quaternion()
 skeleton.set_bone_pose_rotation(bone,parent.inverse()*(Quaternion(Vector3.UP,yaw)*Quaternion(Vector3.RIGHT,pitch)*rest))

func world_turn(name:String)->Quaternion:
 return (skeleton.global_transform*skeleton.get_bone_global_pose(bones[name])).basis.get_rotation_quaternion()

# Turn a bone around an axis given in world space, keeping its children.
func turn(name:String,axis:Vector3,angle:float):
 var bone:int=bones[name]
 var frame:=skeleton.global_basis*skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone)).basis
 var local:=(frame.inverse()*axis).normalized()
 skeleton.set_bone_pose_rotation(bone,Quaternion(local,angle)*skeleton.get_bone_pose_rotation(bone))
