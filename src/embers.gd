extends MultiMeshInstance2D

# Every round, shell case and spark in one draw call. A shot is written once,
# when it is fired, and the shader plays its flash, flight and impact from the
# battle clock. A paused frame therefore still holds every round in place.
const RING:=220
const PARTS:=16
enum Style { SQUAD, LEAD, PLASMA, LEAD_PLASMA, HIT }
# Painted trails, flashes and hits, and brass that is solid (tools/bridge3d/brass.gd).
# Which one is his choice, the others stay for comparison.
# Which look: 0 today, 1 slim tracers, 2 chunky bolts, 3 manga ink.
static var look:=1 # slim, Stephen's pick, December 30
static var painted:bool:
 get: return look>0
var batch:=MultiMesh.new()
var paint:=ShaderMaterial.new()
var next:=0
var last:=-1.0
var dressed:=false

func _init():
 show_behind_parent=true
 var points:=PackedVector2Array()
 var uvs:=PackedVector2Array()
 var colors:=PackedColorArray()
 for part in PARTS:
  for uv in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
   # x carries the part, so an instance needs no other per-vertex data.
   points.append(Vector2(part,0))
   uvs.append(uv)
 var arrays:=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=points
 arrays[Mesh.ARRAY_TEX_UV]=uvs
 var mesh:=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 batch.transform_format=MultiMesh.TRANSFORM_2D
 batch.use_colors=true
 batch.use_custom_data=true
 batch.mesh=mesh
 batch.instance_count=RING
 multimesh=batch
 paint.shader=preload("res://src/embers.gdshader")
 material=paint
 clear()

func _ready(): RenderingServer.canvas_item_set_custom_rect(get_canvas_item(),true,Rect2(-2000,-2000,5000,6000))

func clear():
 for i in RING: batch.set_instance_custom_data(i,Color(-100,.1,0,0))

func tick(now:float):
 if now<last: clear()
 last=now
 paint.set_shader_parameter("clock",now)
 if painted!=dressed:
  dressed=painted
  paint.set_shader_parameter("painted",1.0 if painted else 0.0)
  if painted: paint.set_shader_parameter("art",load("res://assets/ui/gunfire%s.png"%["","_b","_c"][look-1]))

# size: how large things look where the round lands, 1 at the front row.
func fire(from:Vector2,to:Vector2,born:float,flight:float,seed_id:int,style:int,size:float,tint:Color,shells:=true)->int:
 var slot:=next
 batch.set_instance_transform_2d(next,Transform2D(to-from,Vector2(size,style),from))
 batch.set_instance_color(next,tint)
 batch.set_instance_custom_data(next,Color(born,flight,fposmod(seed_id*.61803,1.0),seed_id%2 if shells else 2))
 next=(next+1)%RING
 return slot
# The round starts somewhere else now: the barrel it just left moves on with her.
func carry(slot:int,from:Vector2,to:Vector2,size:float,style:int): batch.set_instance_transform_2d(slot,Transform2D(to-from,Vector2(size,style),from))
