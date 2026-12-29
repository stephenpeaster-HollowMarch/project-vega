extends RefCounted

# Hologram target locks: a grid on the road with walls of light standing on
# its edge. The scene lists its zones every frame, and whatever was not listed
# hides.
const TALL:=7.5
var zones:Array[MeshInstance3D]=[]
var paints:Array[ShaderMaterial]=[]
var walls:Array[MeshInstance3D]=[]
var curtains:Array[ShaderMaterial]=[]
var tube:ArrayMesh
var box:ArrayMesh
var parent:Node3D
var used:=0

func _init(node:Node3D):
 parent=node
 tube=around(48,func(f): return Vector2.from_angle(f*TAU))
 # Four flat sides for a strip, each with its own corner points.
 box=around(4,func(f): return Vector2.from_angle(f*TAU+PI/4)*sqrt(2))

func around(sides:int,edge:Callable)->ArrayMesh:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for k in sides:
  var a:Vector2=edge.call(k/float(sides))
  var b:Vector2=edge.call((k+1)/float(sides))
  st.set_normal(Vector3(a.x+b.x,0,a.y+b.y).normalized())
  for corner in [[a,k,1],[b,k+1,1],[a,k,0],[a,k,0],[b,k+1,1],[b,k+1,0]]:
   st.set_uv(Vector2(corner[1]/float(sides),1-corner[2]))
   st.add_vertex(Vector3(corner[0].x,corner[2],corner[0].y))
 return st.commit()

# What is marked this frame, for the troops standing in it.
var covers:=[]
func begin():
 used=0
 covers.clear()

# center in metres, half sizes in metres, ready from 0 to 1.
func add(center:Vector3,half:Vector2,ready:float,strip:bool,seconds:float,safe:=false):
 if not safe: covers.append([center,half,strip,smoothstep(0,.16,ready)])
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
  var curtain:=ShaderMaterial.new()
  curtain.shader=preload("res://stage/holo.gdshader")
  curtain.render_priority=3
  var wall:=MeshInstance3D.new()
  wall.material_override=curtain
  wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  parent.add_child(wall)
  walls.append(wall)
  curtains.append(curtain)
  zones.append(zone)
  paints.append(paint)
 var zone:=zones[used]
 var paint:=paints[used]
 var wall:=walls[used]
 var curtain:=curtains[used]
 used+=1
 wall.visible=not safe
 wall.mesh=box if strip else tube
 wall.position=center+Vector3.UP*.1
 # It rises out of the road as the lock appears.
 wall.scale=Vector3(half.x,TALL*(.62 if strip else 1.0)*smoothstep(0,.16,ready),half.y)
 curtain.set_shader_parameter("clock",seconds)
 curtain.set_shader_parameter("ready",clampf(ready,0,1))
 curtain.set_shader_parameter("strip",1.0 if strip else 0.0)
 curtain.set_shader_parameter("span",half)
 zone.show()
 zone.position=center+Vector3.UP*.17
 zone.scale=Vector3(half.x*2,1,half.y*2)
 paint.set_shader_parameter("clock",seconds)
 paint.set_shader_parameter("ready",clampf(ready,0,1))
 paint.set_shader_parameter("strip",1.0 if strip else 0.0)
 paint.set_shader_parameter("span",half)
 paint.set_shader_parameter("safe",1.0 if safe else 0.0)

func finish():
 for i in range(used,zones.size()):
  zones[i].hide()
  walls[i].hide()
