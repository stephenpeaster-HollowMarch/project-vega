extends Node3D

const Battle=preload("res://src/battle.gd")
var enemy_columns:=PackedFloat32Array()
const HERO=preload("res://stage/vega.glb")
const ANGLE=PI*0.30
const SCALE=45.0
const DEPTH_SCALE=SCALE*sin(ANGLE)
var swarm:=MultiMesh.new()
var allies:=MultiMesh.new()
var buffers:=[PackedFloat32Array(),PackedFloat32Array()]
var hero:Node3D
var boss:MeshInstance3D
var alternate:Node3D
var lit:MeshInstance3D
var marker:MeshInstance3D

func world(px:float,py:float)->Vector3:
 return Vector3((px-270)/SCALE,0,(py-480)/DEPTH_SCALE)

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
 if facing>0:
  # Side thrusters frame a dark faceplate. Keep six solids per drone.
  return armor([
   [Vector3(0,.12,.025),Vector3(.21,.20,.22),Color("56132c")],
   [Vector3(0,.31,.015),Vector3(.245,.25,.24),tint],
   [Vector3(0,.33,.147),Vector3(.238,.14,.036),Color("241932")],
   [Vector3(0,.35,.17),Vector3(.17,.065,.018),Color("ffec8d")],
   [Vector3(-.157,.23,-.064),Vector3(.074,.24,.34),tint.darkened(.19)],
   [Vector3(.157,.23,-.064),Vector3(.074,.24,.34),tint.darkened(.19)]],facing)
 var shoulder:=Color("11639b")
 var parts:=[
  [Vector3(0,.22,0),Vector3(.25,.22,.19),tint.darkened(.2)],
  [Vector3(0,.393,0),Vector3(.316,.195,.28),tint],
  [Vector3(0,.403,.143),Vector3(.258,.056,.014),Color("fff3a5")],
  [Vector3(.147,.257,.053),Vector3(.087,.166,.167),shoulder],
  [Vector3(-.147,.257,.053),Vector3(.087,.166,.167),shoulder],
  [Vector3(0,.063,0),Vector3(.213,.125,.135),Color("151b2d")]]
 return armor(parts,facing)

# Broad shoulders, paired barrels and a crown distinguish the boss in a swarm.
# Bake all armor plates into one mesh at startup, just like the drones.
func dreadnought()->ArrayMesh:
 var steel:=Color("232139")
 var red:=Color("cf163c")
 var hot:=Color("ff4831")
 var gold:=Color("ffad23")
 var glow:=Color("fff8ab")
 var parts:=[
  [Vector3(0,.76,0),Vector3(2.3,1.12,1.03),steel],
  [Vector3(0,1.18,.28),Vector3(1.1,.67,.91),red],
  [Vector3(0,1.32,.76),Vector3(.58,.44,.15),steel],
  [Vector3(0,1.32,.85),Vector3(.32,.25,.1),gold],
  [Vector3(0,1.32,.92),Vector3(.19,.16,.06),glow],
  [Vector3(0,1.83,0),Vector3(.94,.67,.8),steel],
  [Vector3(0,2.14,-.09),Vector3(1.01,.27,.82),red],
  [Vector3(0,1.92,.416),Vector3(.76,.115,.08),glow],
  [Vector3(0,2.31,.27),Vector3(.14,.42,.16),gold]]
 for side in [-1,1]:
  var x:float=side
  parts.append_array([
   [Vector3(.4*x,.28,.23),Vector3(.61,.55,1.13),steel],
   [Vector3(.4*x,.42,.65),Vector3(.52,.36,.42),red],
   [Vector3(.44*x,2.34,.06),Vector3(.135,.72,.2),gold],
   [Vector3(x,1.61,-.18),Vector3(.82,.82,1.11),red],
   [Vector3(x,2.04,-.18),Vector3(.67,.08,.98),hot],
   [Vector3(1.18*x,2.1,-.18),Vector3(.115,.06,.98),gold],
   [Vector3(x,1,.67),Vector3(.55,.6,1.15),steel],
   [Vector3(x,1,1.04),Vector3(.63,.68,.19),hot],
   [Vector3(x,1,1.26),Vector3(.33,.33,.05),gold],
   [Vector3(x,1,1.3),Vector3(.2,.2,.05),glow]])
 return armor(parts,1)

func armor(parts:Array,facing:int)->ArrayMesh:
 var surface:=SurfaceTool.new()
 var omit_hidden:bool="--baseline" not in OS.get_cmdline_user_args()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var cube:=BoxMesh.new()
 var a:=cube.get_mesh_arrays()
 for part in parts:
  for index in a[Mesh.ARRAY_INDEX]:
   # Camera is orthographic. The drones never rotate or cast shadows here.
   var normal:Vector3=a[Mesh.ARRAY_NORMAL][index]
   # Imported box normals can have tiny nonzero components on flat axes.
   if omit_hidden and normal.y<.5 and normal.z*facing<.5: continue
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
 var scale_factor:=1.0 if slot==0 else -.44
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
 boss=place(dreadnought(),Vector3.ZERO)
 hero=HERO.instantiate()
 add_child(hero)
 hero.rotation.y=PI
 var cel:=ShaderMaterial.new()
 cel.shader=preload("res://stage/cel.gdshader")
 for part in hero.find_children("*","MeshInstance3D",true,false):
  part.material_override=cel
  part.lod_bias=.35
 hero.scale*=1.23
 alternate=preload("res://stage/nyx.glb").instantiate()
 add_child(alternate)
 for part in alternate.find_children("*","MeshInstance3D",true,false):
  part.material_override=cel
 var ring:=TorusMesh.new()
 ring.inner_radius=.51
 ring.outer_radius=.574
 var ring_mat:=StandardMaterial3D.new()
 ring_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 ring_mat.albedo_color=Color("ffba45")
 ring.material=ring_mat
 marker=place(ring,Vector3.ZERO)

var last_formation
var last_revision:=-1

# Enemy IDs survive queue compaction. Their horizontal coordinates never
# change, so a new wave only adds columns for enemies we haven't seen yet.
func sync_swarm(b:Battle):
 var count:=b.threats.size()-b.head
 if count>swarm.instance_count: allocate(swarm,0,count)
 swarm.visible_instance_count=count
 if count==0: return
 var first:=b.kills+b.passed
 var end:=first+count
 for id in range(enemy_columns.size(),end):
  enemy_columns.append((Battle.enemy_x(id,true)-270)/SCALE)
 var packed:PackedFloat32Array=buffers[0]
 var cursor:=3
 var repelled:=first<b.repulse_first+b.repulse_offsets.size()
 for j in count:
  var i:=count-1-j
  var y:=b.enemy_y(i) if repelled else b.threats[b.head+i]
  packed[cursor]=enemy_columns[first+i]
  packed[cursor+8]=(y+8-480)/DEPTH_SCALE
  cursor+=12
 buffers[0]=packed
 swarm.buffer=packed

func sync(b:Battle,x:float,formation):
 sync_swarm(b)
 allies.visible_instance_count=b.recruits
 if b.recruits and (last_formation!=formation or last_revision!=formation.revision):
  for i in formation.points.size():
   var slot:Vector2=formation.points[i]
   var pos:=world(slot.x,slot.y+4)
   buffers[1][i*12+3]=pos.x
   buffers[1][i*12+11]=pos.z
  allies.buffer=buffers[1]
  last_formation=formation
  last_revision=formation.revision
 boss.visible=b.boss>0
 boss.position=world(270,b.boss_y+35)
 lit.position.x=(b.aim_lane()-1)*4
 hero.visible=b.hero==0
 alternate.visible=not hero.visible
 hero.position=world(x,731)
 alternate.position=hero.position
 marker.position=hero.position+Vector3.UP*.042
