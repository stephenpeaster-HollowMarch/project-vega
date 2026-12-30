extends RefCounted

# The coins of the jackpot, in the world: they land between the soldiers, pass
# behind and in front of them and throw shadows. Two draw calls for all of them.
const Jackpot:=preload("res://src/jackpot.gd")
const MANY:=[340,180,95,45] # for S, A, B and C
const FLY:=.55
var mesh:=MultiMesh.new()
var nodes:Array[MultiMeshInstance3D]=[]
var from:=Vector3.ZERO
var filled:=-1.0

func _init(parent:Node3D):
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for uv in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
  st.set_uv(uv)
  st.add_vertex(Vector3(uv.x-.5,.5-uv.y,0))
 mesh.transform_format=MultiMesh.TRANSFORM_3D
 mesh.use_colors=true
 mesh.use_custom_data=true
 mesh.mesh=st.commit()
 mesh.instance_count=MANY[0]
 mesh.visible_instance_count=0
 for shade in [true,false]:
  var paint:=ShaderMaterial.new()
  paint.shader=preload("res://stage/coins.gdshader")
  paint.set_shader_parameter("sheet",preload("res://assets/arcade/coins.png"))
  paint.set_shader_parameter("shade",shade)
  paint.set_shader_parameter("fly",FLY)
  paint.render_priority=-1 if shade else 0
  var node:=MultiMeshInstance3D.new()
  node.multimesh=mesh
  node.material_override=paint
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.custom_aabb=AABB(Vector3(-60,-5,-160),Vector3(120,60,190))
  node.hide()
  parent.add_child(node)
  nodes.append(node)

static func rnd(i:int,salt:float)->float: return fposmod(sin(i*12.9898+salt*78.233)*43758.5453,1.0)

# Where the score hangs, in the world, found from its place on the screen.
func hang(stage):
 from=stage.actor_world(270,470)
 for step in 60:
  if stage.on_glass(from).y<=Jackpot.SCORE_AT.y: break
  from.y+=.25

func fill(b,stage):
 filled=b.cleared_at
 hang(stage)
 var many:int=MANY[b.ranks[-1]]
 mesh.visible_instance_count=many
 var stream:float=lerpf(.25,1.15,many/float(MANY[0]))
 for i in many:
  var close:=i%19==7 # a few come right at the lens
  var row:float=lerpf(880,960,rnd(i,2)) if close else lerpf(470,850,pow(rnd(i,2),.75))
  var land:Vector3=stage.actor_world(lerpf(20,520,rnd(i,1)),row)
  var flight:=lerpf(.62,1.05,rnd(i,3))+(.15 if close else 0.0)
  var born:=stream*float(i)/many
  var leave:float=maxf(Jackpot.CALL-Jackpot.BURST+(Jackpot.HOP-Jackpot.CALL-FLY)*rnd(i,5),born+flight+.18)
  mesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*lerpf(.95,1.30,rnd(i,4))),land))
  mesh.set_instance_custom_data(i,Color(born,flight,lerpf(3.0,8.5,rnd(i,6)),leave))
  mesh.set_instance_color(i,Color(0,rnd(i,7),rnd(i,8),rnd(i,9)))

func sync(b,stage,chest:Vector3):
 var age:float=Jackpot.shown(b)
 var on:bool=b.shop and b.fierce and b.stage>0 and b.result=="" and not b.ranks.is_empty() and age>=Jackpot.RUN and age<Jackpot.HOP+1.0
 if on and filled!=b.cleared_at: fill(b,stage)
 for node in nodes:
  node.visible=on and age>=Jackpot.BURST
  if not node.visible: continue
  node.material_override.set_shader_parameter("clock",age-Jackpot.BURST)
  node.material_override.set_shader_parameter("from",from)
  node.material_override.set_shader_parameter("her",chest)
