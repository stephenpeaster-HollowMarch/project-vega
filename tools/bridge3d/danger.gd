extends RefCounted

# Hologram target locks: a grid on the road with walls of light standing on
# its edge. The scene lists its zones every frame, and whatever was not listed
# hides.
const TALL:=7.5
# The share of that height the walls have now: low while the solid body of boss 1 fights, or he stands behind red glass with one leg.
var low:=1.0
var zones:Array[MeshInstance3D]=[]
var paints:Array[ShaderMaterial]=[]
var walls:=[] # the far and the near half of each
var tube:ArrayMesh
var box:ArrayMesh
var parent:Node3D
var used:=0

# The safe floor: everywhere she can stand that no mark covers.
const HOLES:=12
var haven:=MeshInstance3D.new()
var haven_paint:=ShaderMaterial.new()
var room:=Rect2()
var holes:=PackedVector4Array()
var ways:=PackedVector4Array()
var way_half:=1.0
func shelter(marks:Array,reach:Rect2,seconds:float,paths:=[]):
 holes.clear()
 ways.clear()
 for line in paths:
  if ways.size()==4 or line[3]<=.01: continue
  ways.append(Vector4(line[0].x,line[0].z,line[1].x,line[1].z))
  way_half=line[2]
 var solid:=0.0
 for zone in marks:
  if zone[3]<=.01 or holes.size()==HOLES: continue
  solid=maxf(solid,zone[3])
  holes.append(Vector4(zone[0].x,zone[0].z,-zone[1].x if zone[2] else zone[1].x,zone[1].y))
 haven.visible=solid>0
 if solid<=0: return
 room=reach
 haven.position=Vector3(reach.get_center().x,.15,reach.get_center().y)
 haven.scale=Vector3(reach.size.x,1,reach.size.y)
 haven_paint.set_shader_parameter("count",holes.size())
 var padded:=holes.duplicate()
 padded.resize(HOLES)
 haven_paint.set_shader_parameter("holes",padded)
 var lines:=ways.duplicate()
 lines.resize(4)
 haven_paint.set_shader_parameter("ways",ways.size())
 haven_paint.set_shader_parameter("paths",lines)
 haven_paint.set_shader_parameter("path_half",way_half)
 haven_paint.set_shader_parameter("room",Vector4(reach.position.x,reach.position.y,reach.end.x,reach.end.y))
 haven_paint.set_shader_parameter("strength",clampf(solid,0,1))
 haven_paint.set_shader_parameter("clock",fposmod(seconds,600.0))

# Is this spot green? The same sum as the shader, for the tests.
func green(x:float,z:float)->bool:
 if not haven.visible or not room.has_point(Vector2(x,z)): return false
 for hole in holes:
  var q:=Vector2(x-hole.x,z-hole.y)
  var h:=Vector2(absf(hole.z),hole.w)
  if hole.z<0:
   if absf(q.x)<=h.x+.12 and absf(q.y)<=h.y+.12: return false
  elif (q/h).length()<=1+.12/minf(h.x,h.y): return false
 for line in ways:
  var here:=Vector2(x,z)
  if here.distance_to(Geometry2D.get_closest_point_to_segment(here,Vector2(line.x,line.y),Vector2(line.z,line.w)))<=way_half+.12: return false
 return true

func _init(node:Node3D):
 parent=node
 haven_paint.shader=preload("res://stage/haven.gdshader")
 haven_paint.render_priority=-3
 var sheet:=PlaneMesh.new()
 sheet.size=Vector2.ONE
 haven.mesh=sheet
 haven.material_override=haven_paint
 haven.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 haven.hide()
 parent.add_child(haven)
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
  var pair:=[]
  for near in 2:
   var curtain:=ShaderMaterial.new()
   curtain.shader=preload("res://stage/holo.gdshader")
   # Behind the crowd and her, and in front of both (film.gd is drawn at 4).
   curtain.render_priority=5 if near else -1
   curtain.set_shader_parameter("near",float(near))
   var wall:=MeshInstance3D.new()
   wall.material_override=curtain
   wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   parent.add_child(wall)
   pair.append(wall)
  walls.append(pair)
  zones.append(zone)
  paints.append(paint)
 var zone:=zones[used]
 var paint:=paints[used]
 used+=1
 for wall in walls[used-1]:
  wall.visible=not safe
  wall.mesh=box if strip else tube
  wall.position=center+Vector3.UP*.1
  # It rises out of the road as the lock appears.
  wall.scale=Vector3(half.x,TALL*(.62 if strip else 1.0)*low*smoothstep(0,.16,ready),half.y)
  wall.material_override.set_shader_parameter("clock",seconds)
  wall.material_override.set_shader_parameter("ready",clampf(ready,0,1))
  wall.material_override.set_shader_parameter("strip",1.0 if strip else 0.0)
  wall.material_override.set_shader_parameter("span",half)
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
  for wall in walls[i]: wall.hide()
