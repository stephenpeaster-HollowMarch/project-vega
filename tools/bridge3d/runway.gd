extends RefCounted

# Runners are announced: a flare goes up over the gate, and the lane they will
# take lights up all the way to the squad.
const MOST:=6
const WIDTH:=25.0 # in the raiders' own columns, half of it to each side
const TO_ROW:=690.0
var lanes:=MultiMesh.new()

func _init(parent:Node3D):
 var sheet:=PlaneMesh.new()
 sheet.size=Vector2.ONE
 var paint:=ShaderMaterial.new()
 paint.shader=preload("res://stage/runway.gdshader")
 paint.render_priority=1
 sheet.material=paint
 lanes.transform_format=MultiMesh.TRANSFORM_3D
 lanes.use_custom_data=true
 lanes.mesh=sheet
 lanes.instance_count=MOST
 lanes.visible_instance_count=0
 var node:=MultiMeshInstance3D.new()
 node.multimesh=lanes
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.custom_aabb=AABB(Vector3(-60,-1,-400),Vector3(120,4,600))
 parent.add_child(node)

func sync(b,stage):
 var n:=0
 if b.fierce:
  for foe in b.foes.active:
   if foe.kind!=b.Foes.Kind.RUNNER or n==MOST: continue
   var age:float=b.time-foe.born
   var near:Vector3=stage.foe_world(foe.x,foe.y)
   var far:Vector3=stage.foe_world(foe.x,TO_ROW)
   var side:float=absf(stage.foe_world(foe.x+WIDTH*.5,foe.y).x-near.x)*2
   var long:=maxf(.1,far.z-near.z)
   # The lane keeps its width on the road, whatever the distance.
   lanes.set_instance_transform(n,Transform3D(Basis(Vector3(side,0,0),Vector3.UP,Vector3(far.x-near.x,0,long)),Vector3((near.x+far.x)*.5,.05,(near.z+far.z)*.5)))
   var close:=clampf((foe.y-300)/360,0,1)
   lanes.set_instance_custom_data(n,Color(clampf(age*2.6,0,1)*(.62+.38*close),fmod(b.time,1000.0),long,close))
   n+=1
 lanes.visible_instance_count=n
