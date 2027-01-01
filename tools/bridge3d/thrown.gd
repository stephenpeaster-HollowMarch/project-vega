extends RefCounted

# THROWN SOLDIERS STAND IN THE WORLD (December 31). They were painted flat over the finished picture, so whoever
# came down behind her lay in front of her, and his dust cut her in two. Now each one is a wall at the place on the
# road where he flies or lies: she hides him, he hides what is behind him. Same drawings, same flight (src/knock.gd).
const MOST:=48
const CLOUDS:=150
const UP:=Vector3(0,.970296,-.241922) # up the picture plane
const LENS:=Vector3(0,.241922,.970296) # toward the camera
const Siege:=preload("res://stage/siege.gd")
const Tall:=preload("res://src/tall.gd")
var stage
var bodies:=MultiMesh.new()
var clouds:=MultiMesh.new()
var nodes:=[]
var used:=0
var puffs:=0
var sheet_size:=Vector2(2048,1024)

func _init(on:Node3D,sheet:Texture2D,siege):
 stage=on
 sheet_size=sheet.get_size()
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for uv in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
  st.set_uv(uv)
  st.add_vertex(Vector3(uv.x-.5,.5-uv.y,0))
 var mesh:=st.commit()
 for k in 2:
  var batch:MultiMesh=[clouds,bodies][k]
  batch.transform_format=MultiMesh.TRANSFORM_3D
  batch.use_colors=true
  batch.use_custom_data=true
  batch.mesh=mesh
  batch.instance_count=[CLOUDS,MOST][k]
  batch.visible_instance_count=0
  var ink:=ShaderMaterial.new()
  ink.shader=preload("res://stage/siege.gdshader") if k==0 else preload("res://stage/thrown.gdshader")
  if k==0:
   ink.set_shader_parameter("sheet",siege.art)
   ink.set_shader_parameter("low",preload("res://stage/siege_low.png"))
  else: ink.set_shader_parameter("sheet",sheet)
  ink.render_priority=[2,4][k]
  var node:=MultiMeshInstance3D.new()
  node.multimesh=batch
  node.material_override=ink
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.custom_aabb=AABB(Vector3(-60,-5,-120),Vector3(120,80,180))
  node.visible=false
  on.add_child(node)
  nodes.append(node)

# The place on the road under a point of the glass, and how many metres one point of the glass is there.
func road(glass:Vector2)->Vector3:
 var at:=glass+Vector2(0,Tall.spare)
 var eye:Vector3=stage.cam.project_ray_origin(at)
 var way:Vector3=stage.cam.project_ray_normal(at)
 return eye+way*(-eye.y/minf(way.y,-.01))
func metre(at:Vector3)->float: return 1.0/maxf(.01,stage.on_glass(at+Vector3.RIGHT).x-stage.on_glass(at).x)

func start():
 used=0
 puffs=0
func done():
 clouds.visible_instance_count=puffs
 bodies.visible_instance_count=used
 nodes[0].visible=puffs>0
 nodes[1].visible=used>0

# feet: on the glass, where he would stand. high: how far above it his middle is, and wide: how large, both in points.
func body(feet:Vector2,high:float,wide:float,spin:float,cell:Rect2,tint:Color,hot:float):
 if used>=MOST: return
 var at:=road(feet)
 var unit:=metre(at)
 var right:=Vector3.RIGHT*cos(-spin)+UP*sin(-spin)
 var middle:=at+UP*high*unit+LENS*.15
 var size:=wide*unit
 # Whoever lies on the road would sink into it with his lower half, cut off in a straight line. He comes a step
 # nearer on the same line of sight and gets smaller by as much: the picture stays the same, the cut is gone.
 var low:float=middle.y-size*.5*UP.y
 if low<.06:
  var eye:Vector3=stage.cam.global_position
  var nearer:float=(eye.y-.06)/(eye.y-low)
  middle=eye+(middle-eye)*nearer
  size*=nearer
 bodies.set_instance_transform(used,Transform3D(Basis(right*size,LENS.cross(right)*size,LENS),middle))
 bodies.set_instance_custom_data(used,Color(cell.position.x/sheet_size.x,cell.position.y/sheet_size.y,cell.size.x/sheet_size.x,hot))
 bodies.set_instance_color(used,tint)
 used+=1
func cloud(feet:Vector2,high:float,wide:float,turn:float,strong:float):
 if puffs>=CLOUDS or strong<=.01: return
 var at:=road(feet)
 var unit:=metre(at)
 var right:=Vector3.RIGHT*cos(turn)+UP*sin(turn)
 clouds.set_instance_transform(puffs,Transform3D(Basis(right*wide*unit,LENS.cross(right)*wide*unit,LENS),at+UP*maxf(high,wide*.22)*unit+LENS*.05))
 clouds.set_instance_custom_data(puffs,Siege.picture(Siege.PUFF))
 clouds.set_instance_color(puffs,Color(.95,.90,.85,strong))
 puffs+=1
func shade(feet:Vector2,wide:float,strong:float):
 if puffs>=CLOUDS or strong<=.01: return
 var at:=road(feet)
 var unit:=metre(at)
 clouds.set_instance_transform(puffs,Transform3D(Basis(Vector3(wide*unit,0,0),Vector3(0,0,-wide*unit),Vector3.UP),Vector3(at.x,.07,at.z)))
 clouds.set_instance_custom_data(puffs,Color(-1,0,.35,0))
 clouds.set_instance_color(puffs,Color(1,1,1,strong))
 puffs+=1
