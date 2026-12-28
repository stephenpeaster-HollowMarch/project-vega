extends Node3D

const HERO=preload("res://stage/vega.glb")
const ANGLE=PI*0.30
const SCALE=45.0
var swarm:=MultiMesh.new()
var allies:=MultiMesh.new()
var buffers:=[PackedFloat32Array(),PackedFloat32Array()]
var hero:Node3D
var boss:MeshInstance3D
var alternate:MeshInstance3D
var lit:MeshInstance3D
var marker:MeshInstance3D

func world(px:float,py:float)->Vector3:
 return Vector3((px-270)/SCALE,0,(py-480)/(SCALE*sin(ANGLE)))

func place(shape:Mesh,pos:Vector3)->MeshInstance3D:
 var node:=MeshInstance3D.new()
 node.mesh=shape
 node.position=pos
 add_child(node)
 return node

func block(at:Vector3,size:Vector3,color:Color)->MeshInstance3D:
 var shape:=BoxMesh.new()
 shape.size=size
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=color
 shape.material=mat
 return place(shape,at)

# Bake a single low-cost armored drone mesh with a contrasting visor.
func drone(tint:Color,facing:=1)->ArrayMesh:
 var surface:=SurfaceTool.new()
 var omit_hidden:bool="--optimized" in OS.get_cmdline_user_args()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var cube:=BoxMesh.new()
 var a:=cube.get_mesh_arrays()
 var parts:=[
  [Vector3(0,.22,0),Vector3(.25,.22,.19),tint.darkened(.2)],
  [Vector3(0,.393,0),Vector3(.316,.195,.28),tint],
  [Vector3(0,.403,.143),Vector3(.258,.056,.014),Color("fff3a5")],
  [Vector3(.147,.257,.053),Vector3(.087,.166,.167),tint],
  [Vector3(-.147,.257,.053),Vector3(.087,.166,.167),tint],
  [Vector3(0,.063,0),Vector3(.213,.125,.135),Color("151b2d")]]
 for part in parts:
  for index in a[Mesh.ARRAY_INDEX]:
   # Camera is orthographic. The drones never rotate or cast shadows here.
   var normal:Vector3=a[Mesh.ARRAY_NORMAL][index]
   if omit_hidden and normal.y<=0 and normal.z*facing<=0: continue
   surface.set_color(part[2])
   surface.set_normal(a[Mesh.ARRAY_NORMAL][index])
   surface.add_vertex(part[0]+a[Mesh.ARRAY_VERTEX][index]*part[1])
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 surface.set_material(mat)
 surface.index()
 return surface.commit()

func allocate(batch:MultiMesh,slot:int,n:int):
 var size:=maxi(n,batch.instance_count*2)
 batch.instance_count=size
 var data:=PackedFloat32Array()
 data.resize(size*12)
 var scale_factor:=1.0 if slot==0 else -.52
 for i in size:
  data[i*12]=scale_factor
  data[i*12+5]=absf(scale_factor)
  data[i*12+10]=scale_factor
 buffers[slot]=data

func _ready():
 var cam:=Camera3D.new()
 add_child(cam)
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.size=960/SCALE
 cam.position=Vector3(0,32*sin(ANGLE),32*cos(ANGLE))
 cam.rotation.x=-ANGLE
 var light:=DirectionalLight3D.new()
 light.rotation_degrees=Vector3(-48,-38,0)
 light.light_energy=1.24
 add_child(light)
 var env:=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("0b2032")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("bac9e1")
 env.ambient_light_energy=.72
 cam.environment=env
 block(Vector3(0,-.24,0),Vector3(12,.42,26),Color("172238"))
 for lane in [-4,0,4]:
  block(Vector3(lane,-.09,0),Vector3(3.86,.16,25),Color("354561"))
 lit=block(Vector3.ZERO,Vector3(3.84,.01,25),Color("415d79"))
 for side in [-1,1]:
  block(Vector3(side*5.91,.012,0),Vector3(.1,.12,25),Color("ffb240"))
 for i in range(-10,11):
  block(Vector3(0,.009,i*1.13),Vector3(11.76,.01,.022),Color("202f46"))
  for s in [-1,1]:
   block(Vector3(2*s,.018,i*1.13),Vector3(.045,.012,.51),Color("c0dbef"))
 # Batch the fixed bridge surfaces and stripe markings into one draw.
 var static_deck:=SurfaceTool.new()
 static_deck.begin(Mesh.PRIMITIVE_TRIANGLES)
 for piece in get_children():
  if piece is MeshInstance3D and piece!=lit:
   var arrays=piece.mesh.get_mesh_arrays()
   for idx in arrays[Mesh.ARRAY_INDEX]:
    static_deck.set_color(piece.mesh.material.albedo_color)
    static_deck.set_normal(arrays[Mesh.ARRAY_NORMAL][idx])
    static_deck.add_vertex(piece.position+arrays[Mesh.ARRAY_VERTEX][idx])
   piece.free()
 var deck_mat:=StandardMaterial3D.new()
 deck_mat.vertex_color_use_as_albedo=true
 deck_mat.vertex_color_is_srgb=true
 static_deck.set_material(deck_mat)
 static_deck.index()
 place(static_deck.commit(),Vector3.ZERO)
 var red:=drone(Color("ff294a"))
 for slot in 2:
  var batch:MultiMesh=[swarm,allies][slot]
  batch.transform_format=MultiMesh.TRANSFORM_3D
  batch.mesh=red if slot==0 else drone(Color("54caff"),-1)
  allocate(batch,slot,1024 if slot==0 else 256)
  batch.visible_instance_count=0
  var unit:=MultiMeshInstance3D.new()
  unit.multimesh=batch
  add_child(unit)
 boss=place(red,Vector3.ZERO)
 boss.scale=Vector3.ONE*4.8
 hero=HERO.instantiate()
 add_child(hero)
 hero.rotation.y=PI
 var cel:=ShaderMaterial.new()
 cel.shader=preload("res://stage/cel.gdshader")
 for part in hero.find_children("*","MeshInstance3D",true,false):
  part.material_override=cel
  part.lod_bias=.35
 hero.scale*=1.23
 alternate=place(drone(Color("bf7cff"),-1),Vector3.ZERO)
 alternate.scale=Vector3(-3,3,-3)
 var ring:=TorusMesh.new()
 ring.inner_radius=.51
 ring.outer_radius=.574
 var ring_mat:=StandardMaterial3D.new()
 ring_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 ring_mat.albedo_color=Color("ffba45")
 ring.material=ring_mat
 marker=place(ring,Vector3.ZERO)

func sync(b,x:float):
 var count:int=b.threats.size()-b.head
 if count>swarm.instance_count: allocate(swarm,0,count)
 swarm.visible_instance_count=count
 for j in count:
  var i:=count-1-j
  var pos:=world(b.enemy_x(i+b.kills+b.passed,true),b.threats[b.head+i]+8)
  buffers[0][j*12+3]=pos.x
  buffers[0][j*12+11]=pos.z
 if count: swarm.buffer=buffers[0]
 allies.visible_instance_count=b.recruits
 for i in b.recruits:
  var pos:=world(x+((i*7)%16-7.5)*10,752+int(i/16)*6.5)
  buffers[1][i*12+3]=pos.x
  buffers[1][i*12+11]=pos.z
 if b.recruits: allies.buffer=buffers[1]
 boss.visible=b.boss>0
 boss.position=world(270,b.boss_y+35)
 lit.position.x=(b.lane-1)*4
 hero.visible=b.hero==0
 alternate.visible=not hero.visible
 hero.position=world(x,731)
 alternate.position=hero.position
 marker.position=hero.position+Vector3.UP*.042
