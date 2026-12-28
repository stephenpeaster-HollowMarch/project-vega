extends Node3D

const Battle=preload("res://src/battle.gd")
var enemy_columns:=PackedFloat32Array()
const HERO=preload("res://stage/vega.glb")
const ANGLE=28.0*PI/180
const FOV=42.0
const FOCAL=480.0/tan(FOV*PI/360)
const ZOOM=.66
const SLOPE=ZOOM/(FOCAL*tan(ANGLE))
var cam:=Camera3D.new()
var lanes:Array[MeshInstance3D]=[]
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

# Inverse perspective keeps the simulation's breach time and HUD line exact.
func world(px:float,py:float)->Vector3:
 var k:=ZOOM+(py-480)*SLOPE
 return Vector3((px-270)/(SCALE*k),0,(py-480)/(DEPTH_SCALE*k))

func half_width(y:float)->float:
 var flare:=maxf(0,(325-y)/220)
 return 110+maxf(0,y-390)*.093+108*flare*flare

func edge(y:float)->float:
 return half_width(y)+103+maxf(0,y-400)*.09

func column(y:float)->float:
 return (half_width(y)-12)/74

func screen_x(px:float,y:float)->float:
 return px-cam.position.x*SCALE*(ZOOM+(y-480)*SLOPE)

func enemy_screen(px:float,y:float)->Vector2:
 return Vector2(screen_x(270+(px-270)*column(y+8),y+8),y)

func follow(x:float,dt:float):
 cam.position.x=lerpf(cam.position.x,(x-270)*.085/SCALE,1-exp(-dt*10))

func strip(st:SurfaceTool,y:float,end:float,left:float,right:float,l2:float,r2:float,color:Color,h:=0.0):
 var corners:=[world(left,y),world(right,y),world(l2,end),world(r2,end)]
 for idx in [0,1,2,2,1,3]:
  st.set_normal(Vector3.UP)
  st.set_color(color)
  st.add_vertex(corners[idx]+Vector3.UP*h)

func surface()->SurfaceTool:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 st.set_material(mat)
 return st

func deck():
 var road:=surface()
 var paths:=[surface(),surface(),surface()]
 for i in range(0,48):
  var y:=float(i*20)
  var end:=y+20
  var a:=half_width(y)
  var b:=half_width(end)
  var outer:=edge(y)
  var far_edge:=edge(end)
  var x1:=[-outer,-a,a,outer]
  var x2:=[-far_edge,-b,b,far_edge]
  for lane in 3:
   var col:=Color("303f54") if lane==1 else Color("21354a")
   strip(road,y,end,270+x1[lane],270+x1[lane+1],270+x2[lane],270+x2[lane+1],col)
   strip(paths[lane],y,end,270+x1[lane],270+x1[lane+1],270+x2[lane],270+x2[lane+1],Color("405a73"),.008)

  for side in [-1,1]:
   var rail:float=270+side*outer
   var rail2:float=270+side*far_edge
   var line:float=270+side*a
   var line2:float=270+side*b
   var tint:=Color("59defd") if side<0 else Color("ffad38")
   strip(road,y,end,rail-5,rail+5,rail2-5,rail2+5,Color("101e30"),.04)
   strip(road,y,end,rail-2,rail+2,rail2-2,rail2+2,tint,.07)
   strip(road,y,end,line-3,line+3,line2-3,line2+3,Color("142135"),.04)
   if i%2==0: strip(road,y,end,line-1.2,line+1.2,line2-1.2,line2+1.2,tint,.07)
   # Inlaid directional chevrons run along the narrower supply channels.
   if i%4==1:
    var mid:float=(rail+line)*.5
    var mid2:float=(rail2+line2)*.5
    for sign_x in [-1,1]:
     var tip:float=mid2+sign_x*21
     strip(road,y, end-6,mid-4,mid+4,tip-4,tip+4,tint.darkened(.33),.05)
 # Evenly spaced joints in world space make the lower angle visible on the deck.
 for i in range(-24,6):
  var z:=i*2.6
  var y:=480+z*DEPTH_SCALE*ZOOM/(1-z*DEPTH_SCALE*SLOPE)
  if y<90 or y>860: continue
  var outer:=edge(y)
  strip(road,y,y+clampf((ZOOM+(y-480)*SLOPE)*1.7,.6,2),270-outer,270+outer,270-outer,270+outer,Color("1f3043"),.025)
 road.index()
 place(road.commit(),Vector3.ZERO)
 for path in paths:
  path.index()
  lanes.append(place(path.commit(),Vector3.ZERO))

func place(shape:Mesh,pos:Vector3)->MeshInstance3D:
 var node:=MeshInstance3D.new()
 node.mesh=shape
 node.position=pos
 add_child(node)
 return node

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
 # Keep the intact boss in one draw. Only expose the separate assemblies
 # during the knockout, with all faces present for rotating parts.
 for span in [[0,5],[5,9],[9,11],[11,19],[19,21],[21,29]]:
  var group:=parts.slice(span[0],span[1])
  var pivot:Vector3=group[1][0] if group.size()==8 else group[0][0]
  var local:=[]
  for piece in group: local.append([piece[0]-pivot,piece[1],piece[2]])
  var fragment:=place(armor(local,1,true),Vector3.ZERO)
  fragment.hide()
  debris.append(fragment)
  pivots.append(pivot)
 return armor(parts,1)

var debris:Array[MeshInstance3D]=[]
var pivots:=PackedVector3Array()

func breakup(time:float):
 if time<0 and not debris[0].visible: return
 for i in debris.size():
  var piece:=debris[i]
  piece.visible=time>=0 and time<.9
  if not piece.visible: continue
  var pivot:=pivots[i]
  var velocity:=Vector3(pivot.x*4.4,3.5+pivot.y*1.4,-1.8 if i==1 else 1.4)
  var offset:=velocity*time-Vector3.UP*10*time*time
  piece.position=boss.position+(pivot+offset)*boss.scale.x
  piece.rotation=Vector3(time*(2+i),time*pivot.x*4,-time*pivot.x*6)
  piece.scale=boss.scale*(1-.98*smoothstep(.42,.9,time))

func armor(parts:Array,facing:int,rotating:=false)->ArrayMesh:
 var surface:=SurfaceTool.new()
 var omit_hidden:bool=not rotating and "--baseline" not in OS.get_cmdline_user_args()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var cube:=BoxMesh.new()
 var a:=cube.get_mesh_arrays()
 for part in parts:
  for index in a[Mesh.ARRAY_INDEX]:
   # Perspective exposes both side faces. The drones never rotate or cast shadows here.
   var normal:Vector3=a[Mesh.ARRAY_NORMAL][index]
   # Imported box normals can have tiny nonzero components on flat axes.
   if omit_hidden and absf(normal.x)<.5 and normal.y<.5 and normal.z*facing<.5: continue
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
 add_child(cam)
 cam.fov=FOV
 cam.near=.4
 cam.position=Vector3(0,sin(ANGLE),cos(ANGLE))*FOCAL/(ZOOM*SCALE)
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
 deck()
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
 hero.scale*=1.46
 alternate=preload("res://stage/nyx.glb").instantiate()
 alternate.scale*=1.18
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
  enemy_columns.append(Battle.enemy_x(id,true)-270)
 var packed:PackedFloat32Array=buffers[0]
 var cursor:=3
 var repelled:=first<b.repulse_first+b.repulse_offsets.size()
 for j in count:
  var i:=count-1-j
  var y:=b.enemy_y(i) if repelled else b.threats[b.head+i]
  var offset:float=y+8-480
  var k:=ZOOM+offset*SLOPE
  # Inline the width curve in the packed loop to avoid two calls per drone.
  var flare:=maxf(0,(-155-offset)/220)
  var width:=98+maxf(0,offset+90)*.093+108*flare*flare
  packed[cursor]=enemy_columns[first+i]*width/(74*SCALE*k)
  packed[cursor+8]=offset/(DEPTH_SCALE*k)
  var size:=1.17/maxf(.59,k)
  packed[cursor-3]=size
  packed[cursor+2]=size
  packed[cursor+7]=size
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
 var boss_anchor:=b.boss_visual_y()+53
 boss.position=world(270,boss_anchor)
 boss.scale=Vector3.ONE*1.17/(ZOOM+(boss_anchor-480)*SLOPE)
 lit=lanes[b.aim_lane()]
 for lane in lanes: lane.visible=lane==lit
 hero.visible=b.hero==0
 alternate.visible=not hero.visible
 hero.position=world(x,731)
 alternate.position=hero.position
 marker.position=hero.position+Vector3.UP*.042
