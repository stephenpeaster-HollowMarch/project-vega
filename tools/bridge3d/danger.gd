extends RefCounted

# A small pool of ground decals. The scene lists its zones every frame, and
# whatever was not listed hides.
var zones:Array[MeshInstance3D]=[]
var paints:Array[ShaderMaterial]=[]
var parent:Node3D
var used:=0

func _init(node:Node3D):
 parent=node

func begin(): used=0

# center in metres, half sizes in metres, ready from 0 to 1.
func add(center:Vector3,half:Vector2,ready:float,strip:bool,seconds:float,safe:=false):
 if used==zones.size():
  var plane:=PlaneMesh.new()
  plane.size=Vector2.ONE
  var paint:=ShaderMaterial.new()
  paint.shader=preload("res://stage/danger.gdshader")
  paint.render_priority=-2
  var zone:=MeshInstance3D.new()
  zone.mesh=plane
  zone.material_override=paint
  zone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  parent.add_child(zone)
  zones.append(zone)
  paints.append(paint)
 var zone:=zones[used]
 var paint:=paints[used]
 used+=1
 zone.show()
 zone.position=center+Vector3.UP*.17
 zone.scale=Vector3(half.x*2,1,half.y*2)
 paint.set_shader_parameter("clock",seconds)
 paint.set_shader_parameter("ready",clampf(ready,0,1))
 paint.set_shader_parameter("strip",1.0 if strip else 0.0)
 paint.set_shader_parameter("span",half)
 paint.set_shader_parameter("safe",1.0 if safe else 0.0)

func finish():
 for i in range(used,zones.size()): zones[i].hide()
