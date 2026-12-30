extends RefCounted

# The empty shells of her cannon: solid brass that mirrors the sky, tumbles,
# bounces on the road twice, rolls out and is gone after a moment. A shell is
# written once, when it leaves the cannon, and the shader plays the rest from
# the battle clock.
const RING:=40
const SIDES:=14
# How far along and how wide: rim, groove, body, shoulder, neck, and back inside.
const TURNED:=[[0,.001],[0,.170],[.045,.170],[.060,.140],[.085,.140],[.105,.168],[.66,.158],[.78,.112],[1,.112],[1,.086],[.62,.086],[.62,.001]]
var shells:=MultiMesh.new()
var inks:Array[ShaderMaterial]=[]
var next:=0

func _init(parent:Node3D):
 shells.transform_format=MultiMesh.TRANSFORM_3D
 shells.mesh=turn()
 shells.instance_count=RING
 for shade in [true,false]:
  var ink:=ShaderMaterial.new()
  ink.shader=preload("res://stage/brass_shade.gdshader") if shade else preload("res://stage/brass.gdshader")
  if not shade: ink.set_shader_parameter("mirror",preload("res://stage/gold_sky.png"))
  ink.render_priority=-1 if shade else 0
  var node:=MultiMeshInstance3D.new()
  node.multimesh=shells
  node.material_override=ink
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.custom_aabb=AABB(Vector3(-60,-10,-300),Vector3(120,60,400))
  parent.add_child(node)
  inks.append(ink)
 clear()

# A lathe: the profile once around. UV.x is 1 inside the mouth.
func turn()->ArrayMesh:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for k in TURNED.size()-1:
  var a:Array=TURNED[k]
  var b:Array=TURNED[k+1]
  var out:=Vector2(b[0]-a[0],-(b[1]-a[1])).normalized() # along the radius, along the axis
  for i in SIDES:
   for c:Array in [[a,i],[b,i],[b,i+1],[a,i],[b,i+1],[a,i+1]]:
    var t:float=TAU*c[1]/SIDES
    st.set_normal(Vector3(cos(t)*out.x,out.y,sin(t)*out.x))
    st.set_uv(Vector2(1.0 if k>8 else 0.0,c[0][0]))
    st.add_vertex(Vector3(cos(t)*c[0][1],c[0][0]-.5,sin(t)*c[0][1]))
 return st.commit()

func clear():
 for i in RING: shells.set_instance_transform(i,Transform3D(Basis(Vector3.ZERO,Vector3(-100,0,0),Vector3.ZERO),Vector3.ZERO))

# from: the port of the cannon. way: metres a second. The instance carries both.
func throw(from:Vector3,way:Vector3,when:float,seed_id:int):
 shells.set_instance_transform(next,Transform3D(Basis(way,Vector3(when,fposmod(seed_id*.61803,1.0),.40),Vector3.ZERO),from))
 next=(next+1)%RING

var last:=-1.0
func tick(now:float):
 if now<last: clear()
 last=now
 for ink in inks: ink.set_shader_parameter("clock",now)
