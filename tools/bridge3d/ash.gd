extends RefCounted

# Raiders that fall to the fire upgrade turn to ash (Stephen, December 30).
const RING:=64
var batch:=MultiMesh.new()
var paint:=ShaderMaterial.new()
var next:=0

func _init(parent:Node3D):
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for uv in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
  st.set_uv(uv)
  st.add_vertex(Vector3(uv.x-.5,1-uv.y,0))
 paint.shader=preload("res://stage/ash.gdshader")
 paint.set_shader_parameter("sheet",preload("res://stage/ash.png"))
 paint.render_priority=2
 st.set_material(paint)
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_custom_data=true
 batch.mesh=st.commit()
 batch.instance_count=RING
 clear()
 var node:=MultiMeshInstance3D.new()
 node.multimesh=batch
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.custom_aabb=AABB(Vector3(-40,-2,-260),Vector3(80,40,300))
 parent.add_child(node)

func clear():
 for i in RING: batch.set_instance_custom_data(i,Color(-100,0,0,0))

func tick(now:float,stage:int):
 paint.set_shader_parameter("clock",now)
 paint.set_shader_parameter("swarm",float(clampi(stage,0,2)))

func fell(at:Vector3,now:float,seed_id:int):
 var luck:=fposmod(seed_id*.61803,1.0)
 batch.set_instance_transform(next,Transform3D(Basis.IDENTITY,at))
 # They catch fire a moment apart, never all at once.
 batch.set_instance_custom_data(next,Color(now+.10*fposmod(seed_id*.7549,1.0),luck,lerpf(.96,1.06,fposmod(luck*7.0,1.0)),0))
 next=(next+1)%RING
