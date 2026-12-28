extends RefCounted

# Solve the existing rigid GLB joints in hip space, with +Z toward the
# enemy and local -X toward screen right. Never stretch the legs.
class Leg:
 var thigh:Node3D
 var shin:Node3D
 var foot:Node3D
 var hip:Node3D
 var upper:Basis
 var lower:Basis
 var sole:Basis
 var ankle:Vector3
 var knee:Vector3
 var side:float

 func _init(root:Node3D,suffix:String):
  hip=root
  thigh=root.find_child("Thigh*"+suffix,true,false)
  shin=thigh.find_child("Shin*"+suffix,true,false)
  foot=shin.find_child("Foot*",true,false)
  upper=thigh.basis
  lower=upper*shin.basis
  sole=hip.global_basis.inverse()*foot.global_basis
  ankle=hip.to_local(foot.global_position)
  knee=upper*shin.position
  side=signf(ankle.x)

 func solve(offset:Vector3,pitch:float):
  var delta:=ankle+offset-thigh.position
  var calf:=ankle-thigh.position-knee
  var length:=minf(delta.length(),knee.length()+calf.length()-.00001)
  var axis:=delta.normalized()
  var along:=(knee.length_squared()-calf.length_squared()+length*length)/(2*length)
  var pole:=Vector3(side*.26,0,1).slide(axis).normalized()
  var bend:=axis*along+pole*sqrt(maxf(0,knee.length_squared()-along*along))
  thigh.basis=Basis(Quaternion(knee.normalized(),bend.normalized()))*upper
  var shin_pose:=Basis(Quaternion(calf.normalized(),(axis*length-bend).normalized()))*lower
  shin.basis=thigh.basis.inverse()*shin_pose
  foot.basis=(shin_pose*foot.get_parent().basis).inverse()*Basis(Vector3.RIGHT,pitch)*sole

var hips:Node3D
var legs:Array[Leg]=[]
var rest:Vector3
func _init(hero:Node3D):
 hips=hero.find_child("Hips",true,false)
 rest=hips.position
 for suffix in ["R","L"]: legs.append(Leg.new(hips,suffix))

func pose(move):
 # Opposed swing and stance phases. Lower the pelvis as the planted
 # leg extends and roll the free boot heel-first into the next step.
 var power:float=move.effort
 var phase:float=move.run_phase
 var height:float=-power*(.18+.24*pow(cos(phase),2))
 hips.position=rest+Vector3.UP*height
 for leg in legs:
  var angle:float=phase+(PI if leg.side>0 else 0.0)
  var swing:=maxf(0,sin(angle))
  var reach:float=cos(angle)*move.heading*power
  var lift:=power*swing
  leg.solve(Vector3(.83*reach,1.17*lift-height,.32*reach-.44*lift),.46*lift)
