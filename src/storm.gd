extends MeshInstance2D

# Lightning, aura, rings and speed streaks of Overdrive: one mesh, one draw
# call, moved entirely by the shader.
const STREAKS:=22
const BOLTS:=7
var paint:=ShaderMaterial.new()

func _init():
 show_behind_parent=true
 var points:=PackedVector2Array()
 var uvs:=PackedVector2Array()
 for id in 4+BOLTS+STREAKS:
  for uv in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
   points.append(Vector2(id,0))
   uvs.append(uv)
 var arrays:=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=points
 arrays[Mesh.ARRAY_TEX_UV]=uvs
 var made:=ArrayMesh.new()
 made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 mesh=made
 paint.shader=preload("res://src/storm.gdshader")
 material=paint
 hide()

func _ready(): RenderingServer.canvas_item_set_custom_rect(get_canvas_item(),true,Rect2(-2000,-2000,5000,6000))

func show_at(since:float,fade:float,feet:Vector2,beat:float):
 visible=fade>0
 if not visible: return
 paint.set_shader_parameter("since",since)
 paint.set_shader_parameter("fade",fade)
 paint.set_shader_parameter("feet",feet)
 paint.set_shader_parameter("beat",beat)
