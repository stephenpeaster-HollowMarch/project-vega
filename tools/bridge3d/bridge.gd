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
var vega_muzzle:Vector3
const NYX_MUZZLE:=Vector3(-1.48,6.99-5.48,5.78)

# Inverse perspective keeps the simulation's breach time and HUD line exact.
func world(px:float,py:float)->Vector3:
 var k:=ZOOM+(py-480)*SLOPE
 return Vector3((px-270)/(SCALE*k),0,(py-480)/(DEPTH_SCALE*k))

# Compress only the distant approach to expose the coast. The last 150
# simulation units, strike telegraph and player movement stay one-to-one.
const NEAR_Y:=560.0
const COMPRESSION:=.28
const RUNWAY:=NEAR_Y-115.0
const FAR_SIZE:=.48
const NEAR_SIZE:=1.17
const DECK_TOP:=200
# The first visible helmet is already targetable above the launch trench.
const TRENCH_END:=260.0
const ENTRY_FEET:=115.0+(NEAR_Y-115.0)*COMPRESSION+8
const ENTRY_DROP:=.245

func approach(y:float)->float:
 var remaining:=maxf(0,NEAR_Y-y)
 return y+remaining*remaining*(COMPRESSION/RUNWAY)

# Projected size relative to a unit at the camera plane. The last stretch
# retains the existing breach silhouette and unmodified attack timing.
func depth_size(feet:float)->float:
 return lerpf(FAR_SIZE,NEAR_SIZE,clampf((feet-ENTRY_FEET)/(NEAR_Y-ENTRY_FEET),0,1))

func half_width(y:float)->float:
 # The far army fans into a narrower choke. Unit size still recedes.
 var flare:=maxf(0,(410-y)/180)
 return 133+82*flare*flare+maxf(0,y-500)*.094

func edge(y:float)->float:
 return half_width(y)+81+maxf(0,y-530)*.20

func column(y:float)->float:
 return (half_width(y)-12)/74

func screen_x(px:float,y:float)->float:
 return px-cam.position.x*SCALE*(ZOOM+(y-480)*SLOPE)

func enemy_screen(px:float,y:float)->Vector2:
 var feet:=approach(y)+8
 return Vector2(screen_x(270+(px-270)*column(feet),feet),feet-8*depth_size(feet)/NEAR_SIZE)

var lean:=0.0
var last_x:=270.0
func follow(x:float,dt:float):
 var speed:=clampf((x-last_x)/maxf(.001,dt*950),-1,1)
 lean=lerpf(lean,speed,1-exp(-dt*11))
 last_x=x
 cam.position.x=lerpf(cam.position.x,(x-270)*.085/SCALE,1-exp(-dt*10))

func strip(st:SurfaceTool,y:float,end:float,left:float,right:float,l2:float,r2:float,color:Color,h:=0.0):
 var corners:=[world(left,y),world(right,y),world(l2,end),world(r2,end)]
 for idx in [0,1,2,2,1,3]:
  st.set_normal(Vector3.UP)
  st.set_color(color)
  st.set_uv(Vector2(corners[idx].x,corners[idx].z)*.24)
  st.add_vertex(corners[idx]+Vector3.UP*h)

func surface()->SurfaceTool:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 st.set_material(mat)
 return st

var supplies:=Node3D.new()
var belts:Array[MultiMesh]=[]
var belt_rows:=PackedFloat32Array()
var active_row:=354.0

var supply_materials:Array[ShaderMaterial]=[]
func drum(st:SurfaceTool,pos:Vector3,r:float,h:float,tint:Color):
 var up:=Vector3.UP*h
 for i in 16:
  var a:=Vector3(cos(i*TAU/16),0,sin(i*TAU/16))
  var b:=a.rotated(Vector3.UP,-TAU/16)
  st.set_normal(Vector3.UP)
  st.set_color(tint)
  for v in [Vector3.ZERO,a*r,b*r]: st.add_vertex(pos+up+v)
  st.set_normal((a+b).normalized())
  for v in [a*r,b*r,a*r+up,b*r,b*r+up,a*r+up]: st.add_vertex(pos+v)

# Ground the large actors without a dynamic shadow pass over the horde.
func contact(st:SurfaceTool,center:Vector3,radius:Vector3):
 st.set_normal(Vector3.UP)
 st.set_color(Color("26324b"))
 for i in 16:
  st.add_vertex(center)
  for j in [i,i+1]:
   var angle:float=j*TAU/16
   st.add_vertex(center+Vector3(cos(angle),0,sin(angle))*radius)

func ground_actor(parent:Node3D,radius:Vector3,offset:Vector3):
 var st:=surface()
 contact(st,offset,radius)
 st.index()
 var shade:=MeshInstance3D.new()
 shade.mesh=st.commit()
 parent.add_child(shade)

const ACTIVE_PAD:=354
const PITCH:=Battle.Conveyor.PITCH
const ROWS:=Battle.Conveyor.ROWS
const ENTRY:=Battle.Conveyor.ENTRY

func supply_x(lane:int,y:float)->float:
 # Stay between the narrowing rails all the way to the horizon.
 var belt:=(half_width(y)+edge(y))*.5-11*(1-smoothstep(240,320,y))
 return 270+(lane-1)*lerpf(belt,245,smoothstep(540,718,y))

func supply_scale(row:float)->float:
 return .52+.48*smoothstep(200,350,row)

func supply_target(lane:int,row:float=active_row)->Vector2:
 var k:=ZOOM+(row-480)*SLOPE
 return Vector2(screen_x(supply_x(lane,row),row),row-50*k*supply_scale(row))

func supply_tracks():
 add_child(supplies)
 belt_rows.resize(ROWS)
 var metal:=Color("1a2338")
 var cyan:=Color("26eaff")
 for lane in [0,2]:
  var st:=surface()
  contact(st,Vector3(-.2,-.06,.11),Vector3(1.13,0,1.09))
  if lane==2:
   drum(st,Vector3.ZERO,.99,.25,metal)
   drum(st,Vector3.UP*.25,.87,1.75,Color("ee650b"))
   for height in [.43,1.42]:
    drum(st,Vector3.UP*height,.91,.11,metal)
    drum(st,Vector3.UP*(height+.11),.91,.05,Color("ffda76"))
   drum(st,Vector3.UP*1.72,.94,.17,metal)
   drum(st,Vector3.UP*2,.74,.06,Color("ffb739"))
   drum(st,Vector3.UP*2.06,.48,.05,metal)
  else:
   drum(st,Vector3.ZERO,1,.22,metal)
   drum(st,Vector3.UP*.22,.88,.08,cyan)
   drum(st,Vector3.UP*.3,.64,.04,Color("aaffff"))
   plate(st,Vector3(0,1.98,.21),Vector3(.4,.09,.03),Color("dfffff"),.4,0)
   plate(st,Vector3.UP*2.49,Vector3(.47,.5,.4),cyan,.76,0)
   plate(st,Vector3.UP*1.8,Vector3(.68,.91,.39),cyan,.55,0)
   for side in [-1,1]:
    plate(st,Vector3(side*.21,.87,0),Vector3(.29,1.12,.3),cyan,.45,side*.09)
    plate(st,Vector3(side*.45,1.76,0),Vector3(.18,.9,.2),cyan,.55,side*.17)
  st.index()
  var batch:=MultiMesh.new()
  batch.transform_format=MultiMesh.TRANSFORM_3D
  var glow:=ShaderMaterial.new()
  glow.shader=preload("res://stage/supply.gdshader")
  glow.set_shader_parameter("hologram",lane==0)
  st.set_material(glow)
  supply_materials.append(glow)
  batch.use_colors=true
  batch.use_custom_data=true
  batch.mesh=st.commit()
  batch.instance_count=ROWS
  belts.append(batch)
  var node:=MultiMeshInstance3D.new()
  node.multimesh=batch
  supplies.add_child(node)
 scroll_supplies(0)

func scroll_supplies(seconds:float,drain_time:=0.0,items:Battle.Conveyor=null):
 var counts:=[0,0]
 var nearest:=INF
 for material in supply_materials: material.set_shader_parameter("clock",seconds)
 for i in ROWS:
  var y:=Battle.Conveyor.position_at(i,seconds)
  belt_rows[i]=y
  if absf(y-ACTIVE_PAD)<nearest:
   nearest=absf(y-ACTIVE_PAD)
   active_row=belt_rows[i]
  if y<ENTRY+drain_time*Battle.Conveyor.SPEED: continue
  # Before becoming targetable, rise through the far deck. Keep the
  # actual belt clock and all targetable rows at their original positions.
  var row:float=y if y>=240 else 207+33*pow(inverse_lerp(ENTRY,240,y),2)
  var lift:=smoothstep(ENTRY,240,y)
  var basis:=Basis.IDENTITY.scaled(Vector3.ONE*supply_scale(row))
  for side in 2:
   var lane:=side*2
   var state:=Color(0,0,0,float(i)/ROWS if side==0 else 0.0)
   if items:
    var item:Battle.Conveyor.Pickup=items.tracks[lane][i]
    if item.hp<=0: continue
    # Projectors use alpha for phase. Drums encode their reward palette.
    if side==1: state.a=1.0 if item.blocked else maxf(0,-item.effect*.25)
    state.r=clampf(1-(seconds-item.hit_at)/.105,0,1)
    state.g=1-float(item.hp)/item.maximum
    state.b=1 if items.focus[lane]==item else 0
   var pos:=world(supply_x(lane,row),row)+Vector3.UP*(.1-2.15*(1-lift))
   var slot:int=counts[side]
   belts[side].set_instance_transform(slot,Transform3D(basis,pos))
   belts[side].set_instance_color(slot,Color.WHITE)
   belts[side].set_instance_custom_data(slot,state)
   counts[side]+=1
 for side in 2: belts[side].visible_instance_count=counts[side]
 supplies.visible=counts[0]+counts[1]>0

# The foreground rails move faster than the distant island plane.
func coast():
 var distance:=105.0
 var quad:=QuadMesh.new()
 var units:=distance/FOCAL
 quad.size=Vector2(570,940)*units
 var mat:=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_texture=preload("res://stage/coast.png")
 quad.material=mat
 var island:=place(quad,cam.position+cam.basis*Vector3(0,-37*units,-distance))
 island.basis=cam.basis

func deck():
 # Bake one repeatable aggregate map for all lanes. World UVs keep the
 # grain continuous at seams and stationary during steering.
 var noise:=FastNoiseLite.new()
 noise.frequency=.16
 noise.fractal_octaves=4
 var grain:=noise.get_seamless_image(256,256)
 var values:=grain.get_data()
 for i in values.size(): values[i]=int(174+values[i]*.31)
 grain.set_data(256,256,false,grain.get_format(),values)
 grain.generate_mipmaps()
 var texture:=ImageTexture.create_from_image(grain)
 var road:=surface()
 var paths:=[surface(),surface(),surface()]
 for layer in [road]+paths:
  var mat:=StandardMaterial3D.new()
  mat.albedo_texture=texture
  mat.vertex_color_use_as_albedo=true
  mat.vertex_color_is_srgb=true
  mat.roughness=1
  layer.set_material(mat)
 for i in range(DECK_TOP/20,48):
  var y:=float(i*20)
  var end:=y+20
  var a:=half_width(y)
  var b:=half_width(end)
  var outer:=edge(y)
  var far_edge:=edge(end)
  var x1:=[-outer,-a,a,outer]
  var x2:=[-far_edge,-b,b,far_edge]
  for lane in 3:
   if lane==1 and end==TRENCH_END:
    # Leave a dark opening in both states of the road. The recessed
    # silhouettes stay legible when center auto-fire lights up the lane.
    strip(road,y,end,270-a,270+a,270-b,270+b,Color("191b30"))
    strip(road,y,y+4,270-a,270+a,270-a+4,270+a-4,Color("53536b"),.03)
    strip(road,end-3,end,270-b-3,270+b+3,270-b,270+b,Color("303346"),.03)
    for n in range(-4,5):
     var x:=270+n*(a-6)/4
     strip(road,y+4,y+6,x-4,x+4,x-4,x+4,Color("ff5c32"),.04)
    continue
   var col:=Color("aea198") if lane==1 else Color("4d5367")
   strip(road,y,end,270+x1[lane],270+x1[lane+1],270+x2[lane],270+x2[lane+1],col)
   strip(paths[lane],y,end,270+x1[lane],270+x1[lane+1],270+x2[lane],270+x2[lane+1],Color("c5b5a8") if lane==1 else Color("517f94"),.008)

  for side in [-1,1]:
   var rail:float=270+side*outer
   var rail2:float=270+side*far_edge
   var line:float=270+side*a
   var line2:float=270+side*b
   var tint:=Color("59defd") if side<0 else Color("ffad38")
   # Recessed wheel tracks, sunlit steel, and inset paving joints.
   var inner:float=line-side*30
   var inner2:float=line2-side*30
   strip(road,y,end,inner-1,inner+1,inner2-1,inner2+1,Color("867f80"),.022)
   strip(road,y,end,line-9,line+9,line2-9,line2+9,Color("bbc8db"),.019)
   for inset in [18,82]:
    var seam:float=lerpf(line,rail,inset/103.0)
    var seam2:float=lerpf(line2,rail2,inset/103.0)
    strip(road,y,end,seam-2,seam+2,seam2-2,seam2+2,Color("192438"),.024)
    strip(road,y,end,seam+2,seam+3.5,seam2+2,seam2+3.5,Color("939baa"),.026)
   if i%3==0:
    strip(road,y,y+7,inner-2,inner+2,inner-2,inner+2,Color("49465b"),.032)
   var marking:float=line-side*17
   var next:float=line2-side*17
   strip(road,y,y+12,marking-5,marking+5,next-5-side*6,next+5-side*6,Color("ffbb36"),.034)
   # Recess the deck beside the tracks. Bake all trim into the road draw.
   for offset in [-1,1]:
    var lip:float=line+offset*7
    var lip2:float=line2+offset*7
    strip(road,y,end,lip-4,lip+4,lip2-4,lip2+4,Color("1b2c40"),.03)
   if i%3!=2:
    var guard:float=rail+side*10
    var guard2:float=rail2+side*10
    strip(road,y,end,guard-7,guard+7,guard2-7,guard2+7,Color("172437"),.08)
    strip(road,y,end,guard-5,guard+5,guard2-5,guard2+5,Color("acbbce"),.14)
   strip(road,y,end,rail-5,rail+5,rail2-5,rail2+5,Color("101e30"),.04)
   strip(road,y,end,rail-2,rail+2,rail2-2,rail2+2,tint,.07)
   strip(road,y,end,line-3,line+3,line2-3,line2+3,Color("142135"),.04)
   if i%2==0: strip(road,y,end,line-1.2,line+1.2,line2-1.2,line2+1.2,tint,.07)
   # Inlaid directional chevrons run along the narrower supply channels.
   if i%4==1 and y>580:
    var mid:float=(rail+line)*.5
    var mid2:float=(rail2+line2)*.5
    for sign_x in [-1,1]:
     var tip:float=mid2+sign_x*21
     strip(road,y, end-6,mid-4,mid+4,tip-4,tip+4,tint.darkened(.33),.05)
 # Evenly spaced joints in world space make the lower angle visible on the deck.
 for i in range(-24,6):
  var z:=i*2.6
  var y:=480+z*DEPTH_SCALE*ZOOM/(1-z*DEPTH_SCALE*SLOPE)
  if y<DECK_TOP or y>860 or (y>TRENCH_END-23 and y<TRENCH_END): continue
  var outer:=edge(y)
  strip(road,y+2,y+3,270-outer,270+outer,270-outer,270+outer,Color("f5e8d2"),.023)
  strip(road,y,y+clampf((ZOOM+(y-480)*SLOPE)*1.7,.6,2),270-outer,270+outer,270-outer,270+outer,Color("656577"),.025)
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
  # In a packed wave only the crown is visible. Surround the raised
  # crest with a darker helmet so adjacent units stay distinct from above.
  return armor([
   [Vector3(-.076,.119,0),Vector3(.096,.238,.155),Color("44132c")],
   [Vector3(.076,.119,0),Vector3(.096,.238,.155),Color("44132c")],
   [Vector3(0,.323,.009),Vector3(.265,.185,.24),Color("c8132a"),Color("46112a")],
   [Vector3(0,.429,.016),Vector3(.222,.085,.198),tint],
   [Vector3(-.151,.226,-.026),Vector3(.134,.20,.176),Color("ff3523")],
   [Vector3(.151,.226,-.026),Vector3(.134,.20,.176),Color("ff3523")]],facing)
 # Forward-facing cobalt riflemen. The camera sees the backpack and
 # helmet stripe on the negative Z side after the instance half-turn.
 var ink:=Color("111f43")
 var parts:=[
  [Vector3(0,.245,0),Vector3(.21,.19,.16),ink],
  [Vector3(0,.41,.023),Vector3(.205,.15,.18),tint],
  [Vector3(0,.421,-.075),Vector3(.13,.04,.022),Color("b0eeff")],
  [Vector3(0,.24,-.1),Vector3(.152,.14,.095),tint],
  [Vector3(0,.247,-.154),Vector3(.105,.05,.022),Color("ffcb49")],
  [Vector3(-.155,.307,.23),Vector3(.064,.078,.49),ink]]
 for side in [-1,1]:
  parts.append([Vector3(side*.137,.276,.015),Vector3(.087,.129,.153),tint])
  parts.append([Vector3(side*.082,.097,side*.025),Vector3(.094,.194,.119),ink])
 return armor(parts,facing)

# Extrude clipped armor plates along Z. Keep the back faces for the six
# spinning wreck pieces, and bake the assembled machine into one draw.
func plate(st:SurfaceTool,center:Vector3,size:Vector3,color:Color,cut:float,angle:float):
 var x:=size.x*.5
 var y:=size.y*.5
 var dz:=Vector3.BACK*size.z*.5
 var c:=minf(x,y)*cut
 var rim:=PackedVector3Array()
 for point in [Vector3(-x+c,-y,0),Vector3(x-c,-y,0),Vector3(x,-y+c,0),Vector3(x,y-c,0),
               Vector3(x-c,y,0),Vector3(-x+c,y,0),Vector3(-x,y-c,0),Vector3(-x,-y+c,0)]:
  rim.append(center+point.rotated(Vector3.BACK,angle))
 st.set_color(color)
 for i in 8:
  var a:=rim[i]
  var b:=rim[(i+1)%8]
  st.set_normal(Vector3.BACK)
  for v in [center+dz,b+dz,a+dz]: st.add_vertex(v)
  st.set_normal(Vector3.FORWARD)
  for v in [center-dz,a-dz,b-dz]: st.add_vertex(v)
  st.set_normal((b-a).cross(dz).normalized())
  for v in [a+dz,b+dz,b-dz,a+dz,b-dz,a-dz]: st.add_vertex(v)

func dreadnought()->ArrayMesh:
 var steel:=Color("242039")
 var dark:=Color("100f20")
 var red:=Color("cb1239")
 var hot:=Color("ff432c")
 var gold:=Color("ffad23")
 var glow:=Color("fffacd")
 var hull:=[
  [Vector3(0,.91,0),Vector3(2.1,1.12,1.03),steel,.65,0],
  [Vector3(0,1.17,.34),Vector3(1.43,.93,.86),red,.8,0],
  [Vector3(0,1.18,.79),Vector3(.83,.83,.15),dark,.6,0],
  [Vector3(0,1.18,.89),Vector3(.59,.59,.11),gold,.6,0],
  [Vector3(0,1.18,.96),Vector3(.35,.35,.08),glow,.6,0]]
 var helm:=[
  [Vector3(0,1.93,0),Vector3(1.04,.94,.96),steel,.56,0],
  [Vector3(0,2.18,.05),Vector3(1.18,.54,1.01),red,.69,0],
  [Vector3(0,1.98,.56),Vector3(1,.37,.15),dark,.87,0],
  [Vector3(0,2.31,.6),Vector3(.16,.51,.16),gold,.7,0]]
 var groups:=[hull,helm]
 for side in [-1,1]:
  var x:float=side
  helm.append_array([
   [Vector3(.57*x,2.45,0),Vector3(.16,.83,.24),gold,.77,-.45*x],
   [Vector3(.21*x,1.99,.66),Vector3(.39,.12,.06),glow,.52,.24*x]])
  groups.append([
   [Vector3(.43*x,.29,.21),Vector3(.68,.58,1.23),dark,.33,0],
   [Vector3(.43*x,.44,.65),Vector3(.55,.41,.48),red,.48,0]])
  groups.append([
   [Vector3(1.04*x,1.59,-.18),Vector3(.92,1,1.13),red,.62,-.24*x],
   [Vector3(1.15*x,1.89,-.18),Vector3(.97,.48,1.24),hot,.5,-.24*x],
   [Vector3(1.28*x,1.88,-.18),Vector3(.13,.52,1.27),gold,.3,-.24*x],
   [Vector3(1.04*x,1,.66),Vector3(.76,.76,1.17),steel,.59,0],
   [Vector3(1.04*x,1,1.13),Vector3(.82,.82,.23),red,.59,0],
   [Vector3(1.04*x,1,1.28),Vector3(.69,.69,.12),dark,.59,0],
   [Vector3(1.04*x,1,1.36),Vector3(.45,.45,.06),gold,.59,0],
   [Vector3(1.04*x,1,1.4),Vector3(.26,.26,.04),glow,.59,0]])
 var intact:=surface()
 for group in groups:
  var pivot:Vector3=group[0][0]
  var local:=surface()
  for p in group:
   plate(intact,p[0],p[1],p[2],p[3],p[4])
   plate(local,p[0]-pivot,p[1],p[2],p[3],p[4])
  local.index()
  var fragment:=place(local.commit(),Vector3.ZERO)
  fragment.hide()
  debris.append(fragment)
  pivots.append(pivot)
 intact.index()
 return intact.commit()

var joints:Array[MeshInstance3D]=[]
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
  # Scatter from the final articulated frame, including shoulder recoil.
  piece.transform=boss.transform*joints[i].transform
  piece.position+=offset*boss.scale.x
  var spin:=Basis.from_euler(Vector3(time*(2+i),time*pivot.x*4,-time*pivot.x*6))
  piece.basis=(spin*piece.basis).scaled(Vector3.ONE*(1-.98*smoothstep(.42,.9,time)))

# Shape the six rigid volumes once at mesh creation. Keep the back and
# underside hidden from the fixed camera, including at the outer rails.
func raider_vertex(id:int,v:Vector3,upper:bool)->Vector3:
 if id<2:
  v.x*=.78 if upper else 1.0
  if not upper: v.z+=.032
 elif id==2:
  if not upper: v.x*=.68 # narrow jaw
 elif id==3:
  if upper:
   v.x*=.56
   v.z*=.53
 else:
  if not upper:
   v.x*=.76
   v.z+=.056
 return v

# Front-facing plates replace the old solid visor box at equal cost.
func raider_trim(surface:SurfaceTool):
 surface.set_uv2(Vector2.ZERO)
 surface.set_normal(Vector3.BACK)
 for side in [-1,1]:
  var order:=[0,1,2,2,1,3] if side==1 else [0,2,1,2,3,1]
  var visor:=[Vector3(side*.008,.35,.14),Vector3(side*.104,.38,.14),
              Vector3(side*.008,.297,.14),Vector3(side*.088,.332,.14)]
  var chest:=[Vector3(0,.241,.122),Vector3(side*.114,.263,.122),
              Vector3(0,.142,.122),Vector3(side*.076,.177,.122)]
  surface.set_color(Color("ffec83"))
  for i in order: surface.add_vertex(visor[i])
  surface.set_color(Color("e72a33") if side==1 else Color("a00e32"))
  for i in order: surface.add_vertex(chest[i])

func armor(parts:Array,facing:int)->ArrayMesh:
 var surface:=SurfaceTool.new()
 var omit_hidden:bool="--baseline" not in OS.get_cmdline_user_args()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var cube:=BoxMesh.new()
 var a:=cube.get_mesh_arrays()
 for id in parts.size():
  var part=parts[id]
  var foot:=0
  if facing>0 and id<2: foot=1 if id==0 else -1
  elif facing<0 and id in [7,9]: foot=1 if id==7 else -1
  var arm:=0
  if facing>0 and id>=4: arm=1 if id==4 else -1
  surface.set_uv2(Vector2(foot,arm))
  for index in a[Mesh.ARRAY_INDEX]:
   # Perspective exposes both side faces. The drones never rotate or cast shadows here.
   var normal:Vector3=a[Mesh.ARRAY_NORMAL][index]
   # Imported box normals can have tiny nonzero components on flat axes.
   if omit_hidden and absf(normal.x)<.5 and normal.y<.5 and normal.z*facing<.5: continue
   var paint:Color=part[2]
   if part.size()>3 and normal.z>.5:
    paint=part[3]
   # The raised rim separates helmets even when the visor is obscured.
   if facing>0 and id==3 and normal.y<.5:
    paint=Color("950c2a") if normal.z>.5 else Color("c91529")
   surface.set_color(paint)
   surface.set_normal(normal)
   var corner:Vector3=a[Mesh.ARRAY_VERTEX][index]
   var v:Vector3=part[0]+corner*part[1]
   if facing>0: v=raider_vertex(id,v,corner.y>0)
   surface.add_vertex(v)
 if facing>0: raider_trim(surface)
 # Sun falls from camera right. Batch the footprint with each unit.
 surface.set_uv2(Vector2.ZERO)
 surface.set_color(Color("31344b"))
 surface.set_normal(Vector3.UP)
 var shadow:=[Vector3(-.42,.026,-.04),Vector3(-.11,.026,-.16),Vector3(.15,.026,.13),Vector3(-.19,.026,.2)]
 for index in [0,1,3,3,1,2]: surface.add_vertex(shadow[index]*Vector3(facing,1,facing))
 var mat:=ShaderMaterial.new()
 mat.shader=preload("res://stage/march.gdshader")
 mat.set_shader_parameter("friendly",facing<0)
 if facing>0: march=mat
 else: support=mat
 surface.set_material(mat)
 surface.index()
 return surface.commit()

func allocate(batch:MultiMesh,slot:int,n:int):
 var size:=maxi(n,batch.instance_count*2)
 batch.instance_count=size
 var data:=PackedFloat32Array()
 # Recruits carry four additional floats for individual gait animation.
 data.resize(size*(20 if slot==1 else 12))
 buffers[slot]=data

var march:ShaderMaterial
var support:ShaderMaterial
var feet:RefCounted
var spine:Node3D
var braid:Node3D
var cannon:Node3D
var spine_rest:Basis
var braid_rest:Basis
var nyx_feet:RefCounted
var nyx_spine:Node3D
var tails:Array[Node3D]=[]
var coat:Array[Node3D]=[]
var nyx_tip:Vector3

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
 env.background_color=Color("009ed0")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("bac9e1")
 env.ambient_light_energy=.72
 cam.environment=env
 coast()
 deck()
 supply_tracks()
 var red:=drone(Color("ff3129"))
 for slot in 2:
  var batch:MultiMesh=[swarm,allies][slot]
  batch.transform_format=MultiMesh.TRANSFORM_3D
  batch.use_custom_data=slot==1
  batch.use_colors=slot==1
  batch.mesh=red if slot==0 else drone(Color("1755c7"),-1)
  allocate(batch,slot,1024 if slot==0 else 256)
  batch.visible_instance_count=0
  var unit:=MultiMeshInstance3D.new()
  unit.multimesh=batch
  add_child(unit)
 boss=place(dreadnought(),Vector3.ZERO)
 # Keep the assembled mesh as a reference for parity, render the six joints.
 boss.layers=0
 for i in debris.size():
  var joint:=MeshInstance3D.new()
  joint.mesh=debris[i].mesh
  joint.position=pivots[i]
  boss.add_child(joint)
  joints.append(joint)
 hero=HERO.instantiate()
 add_child(hero)
 hero.rotation.y=PI
 var cel:=ShaderMaterial.new()
 cel.shader=preload("res://stage/cel.gdshader")
 for part in hero.find_children("*","MeshInstance3D",true,false):
  part.material_override=cel
  part.lod_bias=.35
 hero.scale*=2.36
 # The study GLB ships in a relaxed studio pose. Raise the firing arm
 # and align the plasma barrel with the road, retaining the hand pivot.
 feet=preload("res://stage/footwork.gd").new(hero)
 spine=hero.find_child("Spine",true,false)
 braid=hero.find_child("Braid",true,false)
 spine_rest=spine.basis
 braid_rest=braid.basis
 cannon=hero.find_child("Plasma cannon",true,false)
 var arm:Node3D=cannon.get_parent().get_parent().get_parent()
 arm.rotation.x=-.86
 cannon.get_parent().get_parent().rotation.x=-.79
 cannon.global_basis=Basis(Vector3.UP,PI)*Basis(Vector3.RIGHT,.05).scaled(cannon.global_basis.get_scale())
 vega_muzzle=cannon.to_global(Vector3(0,-.39,2.634))-hero.global_position
 alternate=preload("res://stage/nyx.glb").instantiate()
 alternate.scale*=1.78
 add_child(alternate)
 nyx_feet=preload("res://stage/footwork.gd").new(alternate)
 nyx_spine=alternate.find_child("Spine",true,false)
 for side in ["R","L"]:
  tails.append(nyx_spine.find_child("Tail"+side,true,false))
  coat.append(nyx_feet.hips.find_child("Coat"+side,true,false))
 nyx_tip=nyx_spine.to_global(NYX_MUZZLE)-alternate.global_position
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
 ground_actor(marker,Vector3(.69,0,.38),Vector3(-.15,-.009,.02))
 ground_actor(boss,Vector3(1.47,0,.87),Vector3(-.15,.035,.12))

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
  # Inline approach, column and depth_size in the per-raider loop.
  # Parity checks all three against the projection used by the tracers.
  var remaining:=maxf(0,NEAR_Y-y)
  var feet:=y+remaining*remaining*(COMPRESSION/RUNWAY)+8
  var offset:=feet-480
  var k:=ZOOM+offset*SLOPE
  var flare:=maxf(0,(410-feet)/180)
  var width:=121+82*flare*flare+maxf(0,feet-500)*.094
  packed[cursor]=enemy_columns[first+i]*(width/74)/(SCALE*k)
  packed[cursor+8]=offset/(DEPTH_SCALE*k)
  var size:=lerpf(FAR_SIZE,NEAR_SIZE,clampf((feet-ENTRY_FEET)/(NEAR_Y-ENTRY_FEET),0,1))/k
  # Clear the trench before the boots reach the front lip.
  # Always reset reused slots, including after a Repulse.
  packed[cursor+4]=-size*ENTRY_DROP*(1.0-smoothstep(ENTRY_FEET,TRENCH_END-3,feet)) if offset<TRENCH_END-480 else 0.0
  packed[cursor-3]=size
  packed[cursor+2]=size
  packed[cursor+7]=size
  cursor+=12
 buffers[0]=packed
 swarm.buffer=packed

func boss_target(y:float)->float:
 # Reserve room for the raised cannon, including during a Repulse.
 return approach(y)-66*smoothstep(340,572,y)

const STOMP_TIME:=.72
var boss_focus:=Vector2.ZERO

func strike_target(pilot:int)->Vector2:
 var torso:=nyx_spine if pilot==Battle.Hero.NYX else spine
 return cam.unproject_position(torso.global_position)

func cannon_screen(side:int)->Vector2:
 var arm:=joints[3 if side<0 else 5]
 return cam.unproject_position(arm.to_global(Vector3(0,-.59,1.6)))

func march_boss(b:Battle,age:float):
 # Fade out the stride before contact so both feet brace before firing.
 var walk:=smoothstep(STOMP_TIME,STOMP_TIME+.42,age)*smoothstep(0,24,Battle.LINE-b.boss_motion_y())
 var phase:=(age-STOMP_TIME)*TAU/1.16
 var sway:=sin(phase)*walk
 var load:=smoothstep(0,.8,1-b.strike_left/Battle.STRIKE_TIME) if b.strike_left>0 else 0.0
 var elapsed:=b.time-b.last_strike
 var release:=1.0-smoothstep(0,.28,elapsed)
 var recoil:=smoothstep(0,.065,elapsed)*(1.0-smoothstep(.065,.34,elapsed))
 # Carry the interrupted windup into the first frame of Repulse.
 var stagger:=0.0
 if b.interrupted_strike>0 and b.boost>0:
  var progress:=1.0-b.boost/Battle.REPULSE_TIME
  load=smoothstep(0,.8,1-b.interrupted_strike/Battle.STRIKE_TIME)*(1-smoothstep(0,.78,progress))
  stagger=sin(PI*progress)*(1-progress)
  walk*=smoothstep(.4,1,progress)
 var brace:=maxf(load,release)
 var weight:=Vector3(-.09*sway,.095*absf(sway)-.13*brace,-.15*recoil-.35*stagger)
 joints[0].position=pivots[0]+weight
 joints[1].position=pivots[1]+weight+Vector3.UP*(.033*sin(age*5)-.06*brace)
 joints[1].rotation.x=.12*brace-.15*recoil-.32*stagger
 for i in [2,4]:
  var side:=signf(pivots[i].x)
  var lift:=maxf(0,side*sway)
  var step_z:=-side*cos(phase)*walk
  joints[i].position=pivots[i]+Vector3(0,.27*lift,.12+.28*step_z)
  joints[i].rotation.x=-.19*lift
  var arm:=joints[i+1]
  arm.position=pivots[i+1]+weight+Vector3(side*.09*brace,.04*step_z,-.24*recoil)
  arm.rotation=Vector3(-.15*step_z-.29*brace-.16*recoil,-side*.09*brace+side*.34*stagger,0)

func pose_boss(b:Battle):
 # Gate the entrance on elapsed battle time. Nyx can send him back to the
 # trench later, but that must never replay the entrance or its impact.
 boss.visible=b.boss>0
 if not boss.visible: return
 var age:=b.time-Battle.BOSS_AT
 var entering:=age>=0 and age<STOMP_TIME
 var rise:=smoothstep(0,.54,age) if entering else 1.0
 var advance:=smoothstep(.16,STOMP_TIME,age) if entering else 1.0
 var anchor:=lerpf(TRENCH_END-3,boss_target(b.boss_visual_y())+53,advance)
 var size:=lerpf(1.38,1.0,smoothstep(275,540,anchor))*depth_size(anchor)/(ZOOM+(anchor-480)*SLOPE)
 var settle:=0.0
 if age>=STOMP_TIME and age<STOMP_TIME+.32:
  settle=sin(PI*(age-STOMP_TIME)/.32)
 march_boss(b,age)
 boss.position=world(270,anchor)-Vector3.UP*size*(1.24*(1-rise)+.12*settle)
 boss.rotation=Vector3(.14*(1-rise)+.09*settle,0,sin(b.time*3)*.024)
 boss.scale=Vector3.ONE*size
 # Track the visor until the chest clears the deck.
 var target:=Vector3(0,1.99,.69).lerp(Vector3(0,1.18,1),rise)
 var joint:=1 if rise<.5 else 0
 boss_focus=cam.unproject_position(joints[joint].to_global(target-pivots[joint]))

func muzzle(x:float,pilot:int)->Vector2:
 var tip:=nyx_tip if pilot==Battle.Hero.NYX else vega_muzzle
 return cam.unproject_position(world(x,731)+tip)

func sync(b:Battle,x:float,formation):
 # Sample simulation time so pausing and opening Comment freeze every pose.
 var t:=float(b.time)
 var rig:=feet if b.hero==Battle.Hero.VEGA else nyx_feet
 rig.pose(formation)
 var kick:=pow(maxf(0,b.flash/Battle.FLASH_TIME),2)
 var breath:=sin(t*3.7)
 march.set_shader_parameter("newest",b.kills+b.passed+b.threats.size()-b.head-1)
 march.set_shader_parameter("clock",t)
 support.set_shader_parameter("clock",t)
 support.set_shader_parameter("recoil",kick)
 spine.basis=Basis(Vector3.FORWARD,-lean*.21+breath*.023)*Basis(Vector3.RIGHT,breath*.034-kick*.105)*spine_rest
 braid.basis=Basis(Vector3.FORWARD,.21*lean+.13*sin(t*4.3))*braid_rest
 vega_muzzle=cannon.to_global(Vector3(0,-.39,2.634))-hero.global_position
 if b.hero==Battle.Hero.NYX:
  nyx_spine.rotation=Vector3(.03*breath-.09*kick,0,lean*.19+.023*breath)
  for i in 2:
   var wave:=sin(t*4.4+i*.7)
   tails[i].rotation=Vector3(.055*wave,0,-lean*.33+.11*wave)
   coat[i].rotation=Vector3(.055+.22*absf(lean),0,-.19*lean+.045*wave)
  nyx_tip=nyx_spine.to_global(NYX_MUZZLE)-alternate.global_position
 pose_boss(b)
 sync_swarm(b)
 allies.visible_instance_count=b.recruits
 if b.recruits and (last_formation!=formation or last_revision!=formation.revision):
  var packed:PackedFloat32Array=buffers[1]
  for i in b.recruits:
   var slot:Vector2=formation.points[i]
   var scale_factor:float=formation.size/(ZOOM+(slot.y+4-480)*SLOPE)
   var pos:=world(slot.x,slot.y+4)
   var base:=i*20
   packed[base]=-scale_factor
   packed[base+5]=scale_factor
   packed[base+10]=-scale_factor
   packed[base+3]=pos.x
   packed[base+11]=pos.z
   for channel in 4: packed[base+12+channel]=1.0
   packed[base+16]=formation.phase[i]/TAU
   packed[base+17]=formation.pace[i]
   packed[base+18]=.5+.5*formation.drift[i]
  buffers[1]=packed
  allies.buffer=packed
  last_formation=formation
  last_revision=formation.revision
 var drain:=0.0
 if b.recruits==256: drain=t-formation.belt_stop if formation.belt_stop>=0 else INF
 scroll_supplies(t,drain,b.belt)
 lit=lanes[b.aim_lane()]
 for lane in lanes: lane.visible=lane==lit
 hero.visible=b.hero==0
 alternate.visible=not hero.visible
 hero.position=world(x,731)
 alternate.position=hero.position
 marker.position=hero.position+Vector3.UP*.042
