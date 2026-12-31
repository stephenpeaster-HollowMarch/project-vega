extends "res://stage/puppet.gd"

# One continuous skinned body walks, braces, fires and staggers. The rigid
# pieces in bridge.gd only appear when he breaks apart.
const WALK:="walk"
const CYCLE:=1.72
const STANCE:=.24
var model:Node3D
var ground:float
var rest_hips:Vector3
var parent:Node3D
var hull:BaseMaterial3D

func _init(boss:Node3D,height:float,skin:Material):
 parent=boss
 model=preload("res://stage/dreadnought.glb").instantiate()
 boss.add_child(model)
 attach(model,[WALK])
 var shape:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
 shape.material_override=skin
 hull=skin
 var shadow:=ShaderMaterial.new()
 shadow.shader=preload("res://stage/cast.gdshader")
 shape.material_overlay=shadow
 # Skinned bounds follow the rest pose. Keep him from being culled mid-stride.
 shape.extra_cull_margin=4
 var box:=shape.mesh.get_aabb()
 model.scale=Vector3.ONE*height/box.size.y
 model.rotation.y=-PI/2
 ground=-box.position.y*height/box.size.y
 model.position.y=ground
 rest_hips=local(place_of("Hips"))
 rest_low=lowest_local()

var rest_low:float
func local(point:Vector3)->Vector3: return parent.global_transform.affine_inverse()*point

func lowest_local()->float:
 var y:=INF
 for name in ["LeftFoot","RightFoot","LeftToeBase","RightToeBase"]: y=minf(y,local(place_of(name)).y)
 return y

func share(bone:int)->float:
 var name:=skeleton.get_bone_name(bone)
 if name.contains("Arm") or name.contains("Hand") or name.contains("Shoulder"): return .16
 return 1.0 if lower(bone) else .55

func pose(age:float,walk:float,brace:float,recoil:float,stagger:float,kneel:=0.0,aim:={}):
 walk*=1-kneel
 brace*=1-kneel
 skeleton.reset_bone_poses()
 model.position=Vector3(0,ground,0)
 if walk>0: pose_clip(WALK,age/CYCLE*lengths[WALK],walk,share)
 var side_axis:=(parent.global_basis*Vector3.RIGHT).normalized()
 var up:=(parent.global_basis*Vector3.UP).normalized()
 # The clip is a slim human walk. Plant his legs wide and roll his weight.
 var ahead:=(parent.global_basis*Vector3.BACK).normalized()
 var roll:=sin(age*TAU/CYCLE)
 for side in ["Left","Right"]:
  var out:=signf(local(place_of(side+"UpLeg")).x)
  turn(side+"UpLeg",ahead,out*STANCE*walk)
  turn(side+"Foot",ahead,-out*STANCE*walk)
 turn("Spine",ahead,.055*roll*walk)
 # Lean into the shot, rock back on recoil, breathe while standing.
 turn("Spine",side_axis,.10*brace-.16*recoil-.30*stagger+.018*sin(age*2.3)*(1-walk))
 turn("Head",side_axis,.09*brace-.10*recoil)
 for side in ["Left","Right"]:
  var sign:=1.0 if side=="Left" else -1.0
  turn(side+"Arm",side_axis,-.34*brace-.2*recoil)
  turn(side+"Arm",up,sign*(.07*brace-.24*stagger))
 # The clip drifts, so hold the hips over his mark and a boot on the deck.
 var hips:=local(place_of("Hips"))
 model.position+=Vector3(rest_hips.x-hips.x,0,rest_hips.z-hips.z)
 model.position.y+=rest_low-lowest_local()
 if kneel>0: drop(kneel)
 if not aim.is_empty():
  turn("Spine2",up,aim.yaw*.65)
  turn("Spine2",side_axis,aim.bow*.35)
  turn("Head",up,aim.yaw*.35)
  turn("Head",side_axis,aim.bow*.65)
  for i in 2:
   var name:String=["Right","Left"][i]
   turn(name+"Arm",side_axis,-.62*aim.lift[i]-.34*aim.kick[i])
   if aim.kick[i]>0: turn("Spine2",up,(-.16 if i else .16)*aim.kick[i])

# He stoops under the lintel and comes out of the dark of the tunnel.
func emerge(stoop:float,light:float):
 hull.albedo_color=Color(1,1,1).lerp(Color(.10,.035,.035),1-light)
 if stoop<=0: return
 var side_axis:=(parent.global_basis*Vector3.RIGHT).normalized()
 turn("Spine",side_axis,.62*stoop)
 turn("Head",side_axis,-.42*stoop)

const KNEE:=.13 # from the joint to the outside of its armor, in legs
# He plants himself against the launch: a wide, low stance like a gunner, chest up,
# head up, both cannons out to the sides, the shoulders with the missiles to the
# front. (Until December 30 he went down on one knee. From the front that looked
# like a heap: "His entire body seemed to crumple to the ground", Stephen.)
func drop(kneel:float):
 var right:=(parent.global_basis*Vector3.RIGHT).normalized()
 var ahead:=(parent.global_basis*Vector3.BACK).normalized()
 var up:=parent.global_basis.y.normalized()
 var feet:=[place_of("LeftFoot"),place_of("RightFoot")]
 var leg:=place_of("LeftUpLeg").distance_to(place_of("LeftLeg"))+place_of("LeftLeg").distance_to(place_of("LeftFoot"))
 # Down by a fifth of his legs, the boots apart, knees over them and outward.
 model.global_position-=up*leg*.20*kneel
 for i in 2:
  var side:String=["Left","Right"][i]
  var out:=right*signf(local(feet[i]).x)
  reach(side+"UpLeg",side+"Leg",side+"Foot",feet[i]+(out*.15+ahead*(.10 if i==0 else -.14))*leg*kneel,(ahead+out*.55).normalized())
 turn("Spine",right,.16*kneel)
 turn("Head",right,-.20*kneel)
 for side in ["Left","Right"]:
  var sign:=1.0 if side=="Left" else -1.0
  turn(side+"Arm",right,.30*kneel)
  turn(side+"Arm",ahead,sign*.34*kneel)

func eye()->Vector3: return place_of("Head")+parent.global_basis*Vector3(0,.10,.42)

# Where a missile leaves his shoulder.
func pod(side:int)->Vector3:
 var name:="Left" if side>0 else "Right"
 return place_of(name+"Arm")+parent.global_basis*Vector3(0,.42,-.1)

# The mouth of the barrel, measured on the model: it lies on the hand bone's own
# axis, a quarter of a unit out, whichever way the arm points.
const MUZZLE:=.25
func cannon(side:int)->Vector3:
 var hand:Transform3D=skeleton.global_transform*skeleton.get_bone_global_pose(bones["LeftHand" if side>0 else "RightHand"])
 return hand*Vector3(-.004,MUZZLE,.004)

func chest()->Vector3:
 return place_of("Spine2")+(parent.global_basis*Vector3.BACK)*.45
