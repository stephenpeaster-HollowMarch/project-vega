extends RefCounted

# Watches the horde and marks where each raider fell. The shader does the rest.
const RING:=160
const SHARDS:=11
var batch:=MultiMesh.new()
var paint:=ShaderMaterial.new()
var next:=0
var first:=0
var count:=0
var seen:={}
# Burned by the fire upgrade they turn to ash instead (stage/ash.gd).
static var burning:=true
var ash:RefCounted
var taken:={}
var last:=-1.0

func _init(parent:Node3D,sheet:Texture2D):
 if burning: ash=preload("res://stage/ash.gd").new(parent)
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for part in SHARDS+1:
  for uv in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
   st.set_uv(uv)
   st.set_uv2(Vector2(part,0))
   st.add_vertex(Vector3((uv.x-.5)*.75,1-uv.y,0))
 paint.shader=preload("res://stage/wreck.gdshader")
 paint.set_shader_parameter("sheet",sheet)
 paint.render_priority=2
 st.set_material(paint)
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_custom_data=true
 batch.mesh=st.commit()
 batch.instance_count=RING
 for i in RING: batch.set_instance_custom_data(i,Color(-100,0,0,0))
 var node:=MultiMeshInstance3D.new()
 node.multimesh=batch
 node.custom_aabb=AABB(Vector3(-40,-2,-260),Vector3(80,40,300))
 parent.add_child(node)

# After CONTINUE: what burst before she fell is not seen bursting once more.
func settle():
 if ash: ash.clear()
 for i in RING: batch.set_instance_custom_data(i,Color(-100,0,0,0))

# old: the crowd's transforms from the last frame, back row first.
func scan(b,old:PackedFloat32Array,line:float):
 var now:float=b.time
 if now<last or b.first_id<first:
  seen.clear()
  count=0
  if ash: ash.clear()
  for i in RING: batch.set_instance_custom_data(i,Color(-100,0,0,0))
 last=now
 taken=b.cores.ashes if ash else {}
 if ash: ash.tick(now,b.stage)
 paint.set_shader_parameter("clock",now)
 paint.set_shader_parameter("swarm",float(b.stage))
 for id in range(first,mini(b.first_id,first+count)):
  if not seen.has(id): fell(id,old,now,line)
 for id in b.gone:
  if seen.has(id): continue
  seen[id]=true
  if id<first+count: fell(id,old,now,line)
 if seen.size()>400: seen=b.gone.duplicate()
 first=b.first_id
 count=b.threats.size()-b.head

func fell(id:int,old:PackedFloat32Array,now:float,line:float):
 var base:=(count-1-(id-first))*12
 if base<0 or base+11>=old.size() or old[base+11]>line: return
 if ash and taken.has(id):
  taken.erase(id)
  ash.fell(Vector3(old[base+3],0,old[base+11]),now,id)
  return
 batch.set_instance_transform(next,Transform3D(Basis.IDENTITY,Vector3(old[base+3],0,old[base+11])))
 batch.set_instance_custom_data(next,Color(now,fposmod(id*.61803,1.0),0,0))
 next=(next+1)%RING
