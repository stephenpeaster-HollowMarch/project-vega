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
 var previous:=Vector4.ZERO
 var current:=Vector4.ZERO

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
var last_move:RefCounted
var destination:=270.0
var old_height:=0.0

func _init(hero:Node3D):
 hips=hero.find_child("Hips",true,false)
 rest=hips.position
 for suffix in ["R","L"]: legs.append(Leg.new(hips,suffix))

func pose(move,x:float,units:float):
 var t:float=move.flight
 var settle:float=move.recovery
 # On a reversal blend from the last visible pose, even if several
 # physics ticks ran since the previous frame. Redrawing stays idempotent.
 if last_move!=move:
  last_move=move
  destination=270
  hips.position=rest
  for leg in legs: leg.current=Vector4.ZERO
 if destination!=move.destination:
  destination=move.destination
  old_height=hips.position.y-rest.y
  for leg in legs: leg.previous=leg.current
 var blend:=smoothstep(0,.095,t*move.duration)
 var direction:=signf(move.destination-move.launch)
 var lift:=sin(PI*smoothstep(.09,.92,t))
 var dip:=sin(PI*smoothstep(0,.31,t))
 var land:=sin(PI*smoothstep(.84,1.35,t+settle*.35))
 var height:=.39*lift-.36*dip-.46*land
 if old_height!=0: height=lerpf(old_height,height,blend)
 hips.position=rest+Vector3.UP*height
 for leg in legs:
  var lead:=leg.side*direction<0
  # Counter the moving root while a sole is planted. The leading boot
  # reaches forward first. The trailing boot settles after impact.
  var start:float=(x-move.launch)/units
  var finish:float=(x-move.destination)/units
  var lateral:=start*(1-smoothstep(.025,.16,t)) if lead else start*(1-smoothstep(.13,.24,t))
  lateral+=finish*smoothstep(.76,.87,t) if lead else finish*smoothstep(.87,.98,t)
  var swing:=sin(PI*smoothstep(0,.87,t)) if lead else sin(PI*smoothstep(.13,1.24,t+settle*.24))
  lateral+=direction*swing*(.25 if lead else -.39)
  var rise:=swing*(1.35 if lead else 2.04)
  var stride:=Vector4(lateral,rise,swing*(.74 if lead else -.74),swing*(-.18 if lead else .64))
  leg.current=leg.previous.lerp(stride,blend) if not leg.previous.is_zero_approx() else stride
  var step:=leg.current
  leg.solve(Vector3(step.x,step.y-height,step.z),step.w)
