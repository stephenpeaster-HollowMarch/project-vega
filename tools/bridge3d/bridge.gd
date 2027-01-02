extends Node3D

const Battle=preload("res://src/battle.gd")
var enemy_columns:=PackedFloat32Array()
const ANGLE=14.0*PI/180
const FOV=42.0
const FOCAL=480.0/tan(FOV*PI/360)
const ZOOM=.56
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
var ringed_at:=-9.0
var vega_muzzle:Vector3

# Inverse perspective keeps the simulation's breach time and HUD line exact.
func world(px:float,py:float)->Vector3:
 var k:=ZOOM+(py-480)*SLOPE
 return Vector3((px-270)/(SCALE*k),0,(py-480)/(DEPTH_SCALE*k))

# Compress only the distant approach to expose the coast. The last 150
# simulation units, strike telegraph and player movement stay one-to-one.
const NEAR_Y:=560.0
const COMPRESSION:=.28
const RUNWAY:=NEAR_Y-115.0
# Raiders keep one height in the world. The lens alone makes them tiny at
# the gate and nearly as tall as the commander at the line.
const RAIDER_CELL:=4.9
const ALLY_CELL:=4.88
# Where the baked rifle ends: across the cell, and up from the soles.
const ALLY_TIP:=[Vector2(.157,.851),Vector2(.23,.67)]
const CELL_WIDTH:=.75
# Raiders fan across this half-width, clear of both conveyors.
const WAVE_HALF:=6.1
const DECK_TOP:=220
# Where a boss first sets foot on the deck.
const TRENCH_END:=260.0
const ENTRY_FEET:=224.0
const ENTRY_WIDTH:=2.85
const OPEN_ROAD:=310.0

# Leave the fort at deck height. Rejoin the normal projection before combat.
func raider_feet(y:float)->float:
 var row:=approach(y)+8
 return row-(115+RUNWAY*COMPRESSION+8-ENTRY_FEET)*(1-smoothstep(115,205,y))

func wave_width(row:float)->float:
 return lerpf(ENTRY_WIDTH,WAVE_HALF,smoothstep(ENTRY_FEET,OPEN_ROAD,row)) if row<OPEN_ROAD else WAVE_HALF

func approach(y:float)->float:
 var remaining:=maxf(0,NEAR_Y-y)
 return y+remaining*remaining*(COMPRESSION/RUNWAY)

# Projected cell height, relative to a unit at the camera plane.
func depth_size(feet:float)->float:
 return RAIDER_CELL*(ZOOM+(feet-480)*SLOPE)

# Fixed world widths. The lens, not the phone edge, determines visibility.
const ROAD_HALF:=7.35
const BELT_WIDTH:=5.9
# Cargo rides down the middle of its belt. It has faded by the time it passes her.
const CARGO_X:=ROAD_HALF+BELT_WIDTH*.5
const STRAFE:=(ROAD_HALF+1.86)/194.0
func pixels(row:float)->float:
 return SCALE*(ZOOM+(row-480)*SLOPE)

const Tall:=preload("res://src/tall.gd")
# A place in the world on the 540 by 960 layout, whatever the screen.
func on_glass(at:Vector3)->Vector2: return cam.unproject_position(at)-Vector2(0,Tall.spare)

func half_width(y:float)->float:
 return ROAD_HALF*pixels(y)

func edge(y:float)->float:
 return (ROAD_HALF+BELT_WIDTH)*pixels(y)

func actor_world(x:float,y:float)->Vector3:
 var pos:=world(270,y)
 pos.x=(x-270)*STRAFE
 return pos

func actor_x(x:float,y:float)->float:
 return 270+((x-270)*STRAFE-cam.position.x)*pixels(y)

# Spread the first ranks over the foreground, then compress the rear
# ranks before the ability bar. Tracers use the same ground projection.
func ally_row(y:float)->float:
 var d:=y-760
 return 780+d*2.75/(1+.0225*d)

func ally_world(x:float,y:float)->Vector3:
 var pos:=world(270,ally_row(y))
 pos.x=(x-270)*.045
 return pos

func column(y:float)->float:
 return wave_width(y)*pixels(y)/74

func screen_x(px:float,y:float)->float:
 return px-cam.position.x*SCALE*(ZOOM+(y-480)*SLOPE)

func enemy_screen(px:float,y:float)->Vector2:
 var feet:=raider_feet(y)
 return Vector2(screen_x(270+(px-270)*column(feet),feet),feet-.46*SCALE*depth_size(feet))

var lean:=0.0
var last_x:=270.0
# While a finger holds the reticle the camera waits, so the reticle stays put
# and she runs across the view to line up with it.
var holding:=false
var recover:=0.0
func follow(x:float,dt:float):
 var speed:=clampf((x-last_x)/maxf(.001,dt*950),-1,1)
 lean=lerpf(lean,speed,1-exp(-dt*11))
 last_x=x
 # Bound the lead during reversals so the player never outruns the view.
 var goal:=(x-270)*STRAFE
 if sword and sword.glance>0: goal=lerpf(goal,(goal+sword.lane)*.5,sword.glance)
 recover=4.6 if holding else maxf(0,recover-dt*9)
 var slack:=maxf(1.85,recover)
 var pace:=0.0 if holding else 5.0 if recover>1.85 else 13.0
 cam.position.x=clampf(lerpf(cam.position.x,goal,1-exp(-dt*pace)),goal-slack,goal+slack)

# Offset the lens for impacts. Overlays move with it through the canvas, and
# the curve depends only on battle time, so frozen frames stay frozen.
func shake(offset:Vector2):
 jolt=Vector2(-offset.x,offset.y)/(SCALE*ZOOM)
 aim_lens()

# The camera comes close to her at the start, and to him while his weak spots
# are open: the picture narrows and slides over, she stays where she is.
var jolt:=Vector2.ZERO
var near_him:=0.0
const HIM_CLOSE:=.86
# The last boss walks out of the gate: the picture closes in on him, opens as he
# grows, and is back for the fight.
var looming:=0.0
var loom_close:=.30
var loom_spot:=Vector3.ZERO # the middle of him, and how tall he is
var loom_tall:=1.0
const LOOM_LOW:=.10
static func loom_at(b,age:float)->float: return smoothstep(-.35,-.12,age)*(1-smoothstep(.86,1.20,age)) if b.fierce and not b.go_soon and b.result=="" else 0.0
func aim_lens():
 cam.fov=rad_to_deg(2*atan(tan(deg_to_rad(FOV)*.5)*540.0/960.0*lerpf(1,.60,close_up)*lerpf(1,HIM_CLOSE,near_him)*lerpf(1,loom_close,looming)))
 var slide:=Vector2(0,-CLOSE_LOW*close_up)
 if near_him>0:
  var way:Vector3=boss.position+Vector3.UP*BOSS_HEIGHT*boss.scale.x*.44-cam.global_position
  slide+=Vector2(way.dot(cam.global_basis.x),way.dot(cam.global_basis.y))*near_him
 if looming>0:
  var way:Vector3=loom_spot-cam.global_position
  # He fills the middle, her head stays at the lower edge.
  slide+=Vector2(way.dot(cam.global_basis.x),way.dot(cam.global_basis.y)+LOOM_LOW*loom_tall)*looming
 cam.h_offset=jolt.x+slide.x
 cam.v_offset=jolt.y+slide.y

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

var tread:=ShaderMaterial.new()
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
 var belt:=CARGO_X*pixels(y)
 return 270+(lane-1)*belt

func supply_scale(row:float)->float:
 return 1.24

func supply_target(lane:int,row:float=active_row)->Vector2:
 var k:=ZOOM+(row-480)*SLOPE
 return Vector2(screen_x(supply_x(lane,row),row),row-50*k*supply_scale(row))

func supply_tracks():
 add_child(supplies)
 belt_rows.resize(ROWS)
 shelf_positions.resize(ROWS*2)
 var metal:=Color("1a2338")
 var cyan:=Color("26eaff")
 for lane in [0,2]:
  var st:=surface()
  contact(st,Vector3(-.2,-.06,.11),Vector3(1.13,0,1.09))
  if lane==2:
   drum(st,Vector3.ZERO,.99,.25,metal)
   drum(st,Vector3.UP*.25,.87,1.75,Color("ee650b"))
   for height in [.34,1.55]:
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
  # Recessed energy cell, armored pillars and a lit crown.
  var top:=2.1 if lane==2 else 2.93
  var light:=Color("ffbf42") if lane==2 else cyan
  var radius:=.91 if lane==2 else .78
  drum(st,Vector3.UP*top,radius,.18,metal)
  drum(st,Vector3.UP*(top+.18),radius*.81,.04,light)
  drum(st,Vector3.UP*(top+.22),radius*.56,.05,metal)
  for side in [-1,1]:
   var post:=Vector3(side*radius*.84,top*.5,.48)
   plate(st,post,Vector3(.18,top,.22),metal,.65,0)
   plate(st,post+Vector3.BACK*.12,Vector3(.048,top*.69,.03),light,.4,0)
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
 init_mines()
 init_slats()
 init_gems()
 init_goods()
 danger=preload("res://stage/danger.gd").new(self)
 siege=preload("res://stage/siege.gd").new(self)
 barrier=preload("res://stage/barrier.gd").new(self,STRAFE)
 scroll_supplies(0)

# The belts are chains of steel plates that really travel, at the exact pace
# of the items they carry. One mesh slides by up to one repeat and wraps.
const SLAT:=1.15
const SLAT_REPEAT:=4
var slats:=MeshInstance3D.new()

# Every pickup under the current rules is a lit machine or a cut gem from one
# sheet, one quad each, in one draw.
var goods:=MultiMesh.new()
var goods_paint:=ShaderMaterial.new()
var show_goods:=false
# Barrel, reactor, heal, skill and gems, then cages for one, a few or many soldiers.
const GOODS_TALL:=[4.7,5.1,5.0,4.6,4.0,4.3,4.6,4.9,5.7,5.0,5.6,6.5]
const CAGE:=9
const OPEN:=12
const OPEN_TIME:=1.0
const VAULT:=Color(.70,.40,1.0)
var beams:=MultiMesh.new()
var beam_paint:=ShaderMaterial.new()
var joiners:RefCounted
var coins:RefCounted
var barrier:RefCounted
var freed_at:=-1.0
const GEM_TINTS:=[Color("ff9a2b"),Color("2fe07a"),Color("3d8bff"),Color("ff63d2"),Color("f4f8ff")] # never red, red hurts
func init_goods():
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 goods_paint.shader=preload("res://stage/goods.gdshader")
 goods_paint.set_shader_parameter("sheet",preload("res://stage/goods.png"))
 goods_paint.set_shader_parameter("turns",preload("res://stage/turns.png"))
 st.set_material(goods_paint)
 for shade in [1.0,0.0]:
  for uv in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
   st.set_uv(uv)
   st.set_uv2(Vector2(shade,0))
   st.add_vertex(Vector3(uv.x-.5,1-uv.y,0))
 goods.transform_format=MultiMesh.TRANSFORM_3D
 goods.use_colors=true
 goods.use_custom_data=true
 goods.mesh=st.commit()
 goods.instance_count=ROWS*3
 goods.visible_instance_count=0
 var node:=MultiMeshInstance3D.new()
 node.multimesh=goods
 supplies.add_child(node)
 var ray:=SurfaceTool.new()
 ray.begin(Mesh.PRIMITIVE_TRIANGLES)
 beam_paint.shader=preload("res://stage/beam.gdshader")
 beam_paint.render_priority=1
 ray.set_material(beam_paint)
 for uv in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
  ray.set_uv(uv)
  ray.add_vertex(Vector3(uv.x-.5,1-uv.y,0))
 beams.transform_format=MultiMesh.TRANSFORM_3D
 beams.use_colors=true
 beams.mesh=ray.commit()
 beams.instance_count=ROWS*2
 beams.visible_instance_count=0
 var glow:=MultiMeshInstance3D.new()
 glow.multimesh=beams
 supplies.add_child(glow)
 joiners=preload("res://stage/joiners.gd").new(self,soldier_quad(1.0))
 coins=preload("res://stage/coins.gd").new(self)
 signs=preload("res://stage/signs.gd").new(self)
 brass=preload("res://stage/brass.gd").new(self)
 jet=preload("res://stage/jet.gd").new(self)
 power=Surge.new(self)

# Past here a raider got through. It did not fall.
const LAST_ROW:=706.0
const OUT_OF_REACH:=600.0
static func good_kind(item:Battle.Conveyor.Pickup,lane:int)->int:
 if item.trap: return 1 if item.deadly else 0
 if item.gem: return 4+item.tier()
 if item.effect==Battle.Conveyor.HEAL: return 2
 if item.effect==Battle.Conveyor.POWER: return 3
 return CAGE+(2 if item.effect==Battle.Conveyor.DOUBLE or item.effect>=20 else 1 if item.effect>=8 else 0)

# Screen height of a pickup standing on this row.
# Where the number floats: this many metres above the lid.
var brass:RefCounted # empty shells
# One leaves the cannon on her shoulder and flies out to the side.
var hero_pace:=0.0 # how fast she moves sideways, metres a second
var hero_from:=INF
var hero_seen:=-1.0
func measure_pace(now:float):
 if hero_from<INF and now>hero_seen and now-hero_seen<.2: hero_pace=lerpf(hero_pace,(hero.position.x-hero_from)/(now-hero_seen),.5)
 elif now!=hero_seen: hero_pace=0.0
 hero_from=hero.position.x
 hero_seen=now
func eject(when:float,seed_id:int):
 var side:=-1.0 if film.state.begins_with("left") else 1.0
 var luck:=[fposmod(seed_id*.7549,1.0),fposmod(seed_id*.5698,1.0),fposmod(seed_id*.3247,1.0)]
 var from:=Vector3(.62*side,4.15,.35)
 if film.port!=Vector2.ZERO: # measured in the drawing: the cannon up the road lies on her right shoulder both ways and throws them out of the box on its right side
  side=1.0
  from=Vector3(film.tip.x+film.port.x,film.tip.y+film.port.y,.35)
 # An empty shell keeps the speed of the one who fires it: thrown out while she runs, it flies on with her and does not fall behind at once.
 var along:=0.0 if film.port==Vector2.ZERO else clampf(hero_pace,-40.0,40.0)*.92 # measured: she runs faster than 9 metres a second, cut off there the shells fell behind and crossed her hair
 if film.port!=Vector2.ZERO: from.x+=hero_pace*clampf(when-hero_seen,0.0,.4) # it leaves a moment after the shot: where she is then, not where she was
 brass.throw(hero.position+from,Vector3(along+side*(2.3+1.9*luck[0]),4.4+2.6*luck[1],.5+1.5*luck[2]),when,seed_id)
var signs:RefCounted # the pickups' bars
# Where a pickup's foot is on its belt.
func good_foot(lane:int,row:float)->Vector3: return world(supply_x(lane,row),row)+Vector3.UP*.1
const HOLO_AT:=2.65
func holo_unit(row:float)->float: return SCALE*(ZOOM+(row-480)*SLOPE)

func holo_tint(item:Battle.Conveyor.Pickup,lane:int)->Color:
 if item.trap: return Color("ff4a3a")
 if item.gem: return GEM_TINTS[item.tier()]
 if item.effect==Battle.Conveyor.HEAL: return Color("8b919c") if item.blocked else Color("5dff9c")
 if item.effect==Battle.Conveyor.POWER: return Color("d98bff")
 if item.effect==Battle.Conveyor.DOUBLE: return Color("c79bff")
 return Color("38b8ff") if lane==0 else Color("ffb92e")

func good_height(item:Battle.Conveyor.Pickup,lane:int,row:float)->float:
 return GOODS_TALL[good_kind(item,lane)]*.95*SCALE*(ZOOM+(row-480)*SLOPE)*.97

const BASE_TALL:=.55
const CAP_TALL:=.47
const LID:=15
# The lid of a broken capsule tips off, hits the belt, hops once and lies there.
func drop_lid(slot:int,item:Battle.Conveyor.Pickup,lane:int,pos:Vector3,seconds:float):
 var age:=seconds-item.broken_at
 var tall:float=GOODS_TALL[good_kind(item,lane)]
 var fall:=clampf(age/.34,0,1)
 var hop:=clampf((age-.34)/.20,0,1)
 var high:=tall*.53*(1-fall*fall)+.55*sin(hop*PI)
 var turn:=-1.82*smoothstep(0,1,fall)+.16*sin(hop*PI)
 var size:=tall*CAP_TALL
 var side:=tall*(.02+.36*fall+.03*hop)
 # It turns about its own middle, and rests on its side.
 var spin:=Basis(Vector3.BACK,turn)
 var middle:=Vector3(side,high+lerpf(size*.5,tall*.17,fall),.5)
 goods.set_instance_transform(slot,Transform3D(spin.scaled(Vector3.ONE*size),pos+middle-spin*Vector3(0,size*.5,0)))
 goods.set_instance_color(slot,Color(VAULT if item.effect==Battle.Conveyor.DOUBLE else Color.WHITE,1-smoothstep(.62,1,age/OPEN_TIME)))
 goods.set_instance_custom_data(slot,Color(LID,0,0,0))

# Where each pickup is in the finished picture, and which of its pictures shows:
# overdrive and the black hole leave out exactly that shape.
const SHAPES:=20
# Conservative screen bounds per belt. Keep the exact mask inside either box.
static func belt_box(box:Rect2,corner:Vector2,across:Vector2,down:Vector2)->Rect2:
 var low:=corner+across.min(Vector2.ZERO)+down.min(Vector2.ZERO)
 var high:=corner+across.max(Vector2.ZERO)+down.max(Vector2.ZERO)
 if box.size.x<0: return Rect2(low,high-low)
 return box.expand(low).expand(high)

static func belt_limits(box:Rect2)->Vector4:
 if box.size.x<0: return Vector4(1,1,-1,-1)
 return Vector4(box.position.x-2,box.position.y-2,box.end.x+2,box.end.y+2)

func goods_shapes(_b:Battle)->Dictionary:
 var west_box:=Rect2(0,0,-1,-1)
 var east_box:=west_box
 var what:=PackedVector4Array()
 var turn:=PackedVector4Array()
 var from:=PackedVector4Array()
 # The nearest are the last ones.
 for i in range(goods.visible_instance_count-1,-1,-1):
  if what.size()==SHAPES: break
  var place:=goods.get_instance_transform(i)
  var state:=goods.get_instance_custom_data(i)
  var kind:=roundf(state.r)
  var east:=1.0 if place.origin.x>=0 else 0.0
  var wide:=0.0
  if kind<4: wide=GOODS_FRAME[int(kind)]
  elif kind<9: wide=227.0/300
  elif kind<12: wide=[127.0,192.0][int(east)]/256
  elif kind<15: wide=[375.0/273,405.0/531][int(east)]
  else: wide=187.0/234
  var spots:Array[Vector2]=[]
  for corner in [Vector2(-.5,1),Vector2(.5,1),Vector2(-.5,0)]:
   var up:float=corner.y
   var local:=Vector3(corner.x*wide,up*cos(ANGLE),-up*sin(ANGLE))+(cam.global_position-place.origin).normalized()*.35
   spots.append(on_glass(place*local))
  var across:=spots[1]-spots[0]
  var down:=spots[2]-spots[0]
  var size:=across.cross(down)
  if absf(size)<4: continue
  if east>0: east_box=belt_box(east_box,spots[0],across,down)
  else: west_box=belt_box(west_box,spots[0],across,down)
  what.append(Vector4(kind,state.a,goods.get_instance_color(i).a,east))
  turn.append(Vector4(down.y,-down.x,-across.y,across.x)/size)
  # One that still rises out of the belt shows only its upper part.
  var sunk:=clampf((.1-place.origin.y)/maxf(.01,place.basis.y.length()*cos(ANGLE)),0,1)
  from.append(Vector4(spots[0].x,spots[0].y,1-sunk,0))
 var count:=what.size()
 what.resize(SHAPES)
 turn.resize(SHAPES)
 from.resize(SHAPES)
 return {goods_west=belt_limits(west_box),goods_east=belt_limits(east_box),goods_what=what,goods_turn=turn,goods_from=from,goods_count=count,goods_clock=goods_paint.get_shader_parameter("clock"),goods_sheet=goods_paint.get_shader_parameter("sheet"),goods_turns=goods_paint.get_shader_parameter("turns")}
const GOODS_FRAME:=[231.0/256,278.0/256,223.0/256,232.0/256] # width of the machines beside their height

# The highest row in the picture that any danger mark reaches.
func marks_from()->float:
 var top:=2000.0
 for zone in siege.covers+danger.covers:
  top=minf(top,on_glass(Vector3(0,.2,zone[0].z-zone[1].y)).y)
 if danger.haven.visible: top=minf(top,on_glass(Vector3(0,.2,danger.room.position.y)).y)
 return top

# The one everybody is firing at, or will be in a moment: it wears an outline.
var targeted:Battle.Conveyor.Pickup
func find_target(b:Battle):
 targeted=null
 if not b.belt or b.result!="" or b.bare(): return
 var lane:int=b.aim_lane()
 if b.belt.still_chosen() and b.belt.chosen.y>=236 and b.marked<0: targeted=b.belt.chosen
 elif lane!=1: targeted=b.belt.focus[lane]

# The solid things on the belts in this picture, for the fire that meets them (jet.gd): foot, half as wide, how tall, which one.
var solids:=[]
func stock(slot:int,item:Battle.Conveyor.Pickup,lane:int,i:int,pos:Vector3,seconds:float,n:int)->int:
 var kind:=good_kind(item,lane)
 var tint:=Color.WHITE
 if item.gem: tint=GEM_TINTS[item.tier()]
 # The doubling vault is purple, the shader repaints its gold.
 var twice:=item.effect==Battle.Conveyor.DOUBLE and not item.gem and not item.trap
 if twice: tint=VAULT
 if item.blocked: tint=Color("7d8794")
 var struck:float=clampf(1-(seconds-item.hit_at)/.10,0,1)
 var size:float=GOODS_TALL[kind]*(1+.05*struck)
 # Everything stands on the belt, the middle of its foot on the middle of the lane.
 pos.z+=.16*size
 if item.hp<=0:
  # Broken open: the empty cage stands a moment, then fades.
  var gone:=(seconds-item.broken_at)/OPEN_TIME
  # The glass one leaves its foot standing, a little over half its height.
  if lane==0: size*=BASE_TALL
  goods.set_instance_transform(slot,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size*(1+.10*maxf(0,1-gone*5))),pos))
  goods.set_instance_color(slot,Color(tint if twice else Color.WHITE,1-smoothstep(.62,1,gone)))
  goods.set_instance_custom_data(slot,Color(kind-CAGE+OPEN,maxf(0,1-gone*5),0,0))
  if gone<.97: solids.append([pos,size*.36,size*.90,item]) # open, but it stands there until it is gone altogether: no fire goes through it
  return n
 goods.set_instance_transform(slot,Transform3D(Basis.IDENTITY.scaled(Vector3(size,size,size)),pos))
 if item.y<OUT_OF_REACH: solids.append([pos,size*.36,size*.90,item])
 # Past the last row a shot can reach, a pickup turns into a faint ghost.
 tint.a=lerpf(1,.13,smoothstep(OUT_OF_REACH-6,OUT_OF_REACH+22,item.y))
 goods.set_instance_color(slot,tint)
 # A heart nobody needs loses its colour: struck below zero.
 if kind==2 and item.blocked: struck=-1.0
 goods.set_instance_custom_data(slot,Color(kind+(.3 if item==targeted else 0.0),struck,1-float(item.hp)/item.maximum,float((i*7+lane)%10)/10))
 # The lid throws light up onto the number, the same for every pickup.
 beams.set_instance_transform(n,Transform3D(Basis.IDENTITY.scaled(Vector3(4.6,4.3,1)),pos+Vector3(0,size*.90*cos(ANGLE),-size*.90*sin(ANGLE))))
 beams.set_instance_color(n,Color(holo_tint(item,lane),tint.a*(1.0+.10*sin(seconds*4+i))))
 return n+1

# Score pickups: a cut golden gem over a lit pad.
var gems:=MultiMesh.new()
func init_gems():
 var st:=surface()
 contact(st,Vector3(-.2,-.06,.11),Vector3(1.2,0,1.1))
 drum(st,Vector3.ZERO,1.02,.22,Color("16181f"))
 drum(st,Vector3.UP*.22,.84,.10,Color("ffb21f"))
 var rim:=[]
 for i in 8: rim.append(Vector3(cos(i*TAU/8)*.92,1.75,sin(i*TAU/8)*.92))
 for i in 8:
  var a:Vector3=rim[i]
  var c:Vector3=rim[(i+1)%8]
  var tone:=Color("ffcf2e") if i%2==0 else Color("ff9d1a")
  var crown_a:=Vector3(a.x*.55,2.25,a.z*.55)
  var crown_c:=Vector3(c.x*.55,2.25,c.z*.55)
  for face in [[Vector3(0,.55,0),c,a,tone],[a,c,crown_a,tone.lightened(.35)],[c,crown_c,crown_a,tone.lightened(.5)],[crown_a,crown_c,Vector3(0,2.25,0),Color("fff6cf")]]:
   st.set_color(face[3])
   st.set_normal((face[2]-face[0]).cross(face[1]-face[0]).normalized())
   for k in 3: st.add_vertex(face[k])
 st.index()
 gems.transform_format=MultiMesh.TRANSFORM_3D
 gems.use_colors=true
 gems.mesh=st.commit()
 var paint:=StandardMaterial3D.new()
 paint.vertex_color_use_as_albedo=true
 paint.vertex_color_is_srgb=true
 paint.metallic=.25
 paint.roughness=.22
 paint.cull_mode=BaseMaterial3D.CULL_DISABLED
 gems.mesh.surface_set_material(0,paint)
 gems.instance_count=ROWS*2
 gems.visible_instance_count=0
 var node:=MultiMeshInstance3D.new()
 node.multimesh=gems
 supplies.add_child(node)
var slat_speed:=0.0
func init_slats():
 var paint:=ShaderMaterial.new()
 paint.shader=preload("res://stage/slat.gdshader")
 var far:=world(270,DECK_TOP+16).z
 paint.set_shader_parameter("far_edge",far)
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_material(paint)
 slat_speed=(world(270,600).z-world(270,400).z)/200.0*Battle.Conveyor.SPEED
 var wide:=2.52
 var many:=int((world(270,1160).z-far)/SLAT)+SLAT_REPEAT*2
 for side in [-1,1]:
  var lamp:=Color("35d6ff") if side<0 else Color("ffab2e")
  var mid:float=side*10.30
  for i in many:
   var z:=far+(i-SLAT_REPEAT)*SLAT
   var marked:=i%SLAT_REPEAT==0
   var steel:=Color("59616f") if i%2==0 else Color("4c5462")
   var back:=z+.10
   var front:=z+SLAT-.10
   slat_quad(st,mid-wide,mid+wide,back,front-.16,.13,.13,steel)
   # A bright lip and a dark drop give each plate its thickness.
   slat_quad(st,mid-wide,mid+wide,front-.16,front-.06,.13,.12,steel.lightened(.42))
   slat_quad(st,mid-wide,mid+wide,front-.06,front+.10,.12,.02,Color("14171f"))
   for end in [-1,1]:
    # Side links with a bolt run along both edges.
    var x:float=mid+end*(wide-.20)
    slat_quad(st,x-.17,x+.17,back+.08,front-.24,.15,.15,Color("20242e"))
    slat_quad(st,x-.07,x+.07,back+.26,front-.46,.16,.16,Color("c3cad6"))
   if marked:
    # An arrow on every fourth plate points down the road.
    for step in 5:
     var half:=1.15*(1-step/5.0)
     slat_quad(st,mid-half,mid+half,back+.10+step*.12,back+.22+step*.12,.155,.155,lamp)
 slats.mesh=st.commit()
 slats.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(slats)

func slat_quad(st:SurfaceTool,left:float,right:float,z1:float,z2:float,h1:float,h2:float,tint:Color):
 var corners:=[Vector3(left,h1,z1),Vector3(right,h1,z1),Vector3(left,h2,z2),Vector3(right,h2,z2)]
 st.set_color(tint)
 for k in [0,1,2,2,1,3]: st.add_vertex(corners[k])

# Barrels of trouble: one drum shape for both lanes.
var mines:=MultiMesh.new()
func init_mines():
 var st:=surface()
 contact(st,Vector3(-.2,-.06,.11),Vector3(1.2,0,1.1))
 var steel:=Color("16181f")
 drum(st,Vector3.ZERO,1.02,.24,steel)
 drum(st,Vector3.UP*.24,.92,2.02,Color("e0202c"))
 for h in [.52,1.72]:
  drum(st,Vector3.UP*h,.97,.30,steel)
  for k in 10:
   var turn:=k*TAU/10
   plate(st,Vector3(sin(turn)*.955,h+.15,cos(turn)*.955),Vector3(.25,.24,.10),Color("ffcf2e"),.2,0)
 drum(st,Vector3.UP*2.26,.98,.16,steel)
 drum(st,Vector3.UP*2.42,.62,.06,Color("ff5a3c"))
 drum(st,Vector3.UP*2.48,.30,.16,steel)
 st.index()
 mines.transform_format=MultiMesh.TRANSFORM_3D
 mines.use_colors=true
 mines.mesh=st.commit()
 var paint:=StandardMaterial3D.new()
 paint.vertex_color_use_as_albedo=true
 paint.vertex_color_is_srgb=true
 paint.metallic=.35
 paint.roughness=.42
 mines.mesh.surface_set_material(0,paint)
 mines.instance_count=ROWS*2
 mines.visible_instance_count=0
 var node:=MultiMeshInstance3D.new()
 node.multimesh=mines
 supplies.add_child(node)

var shelf_mask:=-1
var shelf_first:=-1
var shelf_order:=[]
var shelf_positions:=PackedVector3Array()
func scroll_supplies(seconds:float,drain_time:=0.0,items:Battle.Conveyor=null):
 var counts:=[0,0]
 var traps:=0
 var jewels:=0
 var present:=0
 var first_row:=0
 var lowest:=INF
 var nearest:=INF
 goods_paint.set_shader_parameter("clock",seconds)
 beam_paint.set_shader_parameter("clock",seconds)
 var beam_count:=0
 var stock_goods:=show_goods and items!=null
 if seconds<freed_at: freed_at=seconds
 var freed:=freed_at
 solids.clear()
 var wares:=0
 tread.set_shader_parameter("clock",seconds)
 slats.position.z=fposmod(seconds*slat_speed,SLAT*SLAT_REPEAT)
 for material in supply_materials: material.set_shader_parameter("clock",seconds)
 for i in ROWS:
  var y:=Battle.Conveyor.position_at(i,seconds)
  belt_rows[i]=y
  if absf(y-ACTIVE_PAD)<nearest:
   nearest=absf(y-ACTIVE_PAD)
   active_row=belt_rows[i]
  if y<lowest:
   lowest=y
   first_row=i
  if y<ENTRY+drain_time*Battle.Conveyor.SPEED: continue
  # Before becoming targetable, rise through the far deck. Keep the
  # actual belt clock and all targetable rows at their original positions.
  var row:float=y if y>=240 else 222+18*pow(inverse_lerp(ENTRY,240,y),2)
  var lift:=smoothstep(ENTRY,240,y)
  var basis:=Basis.IDENTITY
  if not stock_goods: basis=basis.scaled(Vector3.ONE*supply_scale(row))
  for side in 2:
   var lane:=side*2
   var item:Battle.Conveyor.Pickup=items.tracks[lane][i] if items else null
   if item and item.hp<=0:
    var since:=seconds-item.broken_at
    if not show_goods or item.trap or item.gem or since<0 or since>OPEN_TIME or good_kind(item,lane)<CAGE: continue
    var at:=world(supply_x(lane,row),row)+Vector3.UP*.1
    present|=1<<(2*i+side)
    shelf_positions[2*i+side]=at
    if item.broken_at>freed_at:
     freed=maxf(freed,item.broken_at)
     for one in joiners.free_all(item.broken_at,at,1 if lane==2 else -1,item.gave-(1 if musters and item.special>=0 and item.gave>0 else 0),item.stood,ALLIES_SHOWN): coming[one[0]]=one[1]
    continue
   var pos:=world(supply_x(lane,row),row)+Vector3.UP*(.1-3.9*(1-lift))
   if stock_goods:
    # Far to near, so nearer machines cover the ones behind.
    present|=1<<(2*i+side)
    shelf_positions[2*i+side]=pos
    continue
   if item and item.gem:
    var struck:=clampf(1-(seconds-item.hit_at)/.12,0,1)
    gems.set_instance_transform(jewels,Transform3D(basis.rotated(Vector3.UP,seconds*2.4+i).scaled(Vector3.ONE*(1+.07*struck)),pos))
    gems.set_instance_color(jewels,Color.WHITE.lerp(Color(2,1.9,1.6),struck))
    jewels+=1
    continue
   if item and item.trap:
    var beat:=.5+.5*sin(seconds*9+i)
    var struck:=clampf(1-(seconds-item.hit_at)/.12,0,1)
    mines.set_instance_transform(traps,Transform3D(basis.scaled(Vector3.ONE*(1+.05*struck)),pos))
    mines.set_instance_color(traps,Color.WHITE.lerp(Color(2.2,1.5,1.3),maxf(struck,.35*beat)))
    traps+=1
    continue
   var state:=Color(0,0,0,float(i)/ROWS if side==0 else 0.0)
   if item:
    # Projectors use alpha for phase. Drums encode their reward palette.
    if side==1: state.a=1.0 if item.blocked else maxf(0,-item.effect*.25)
    state.r=clampf(1-(seconds-item.hit_at)/.105,0,1)
    state.g=1-float(item.hp)/item.maximum
    state.b=1 if items.focus[lane]==item else 0
   var slot:int=counts[side]
   belts[side].set_instance_transform(slot,Transform3D(basis,pos))
   belts[side].set_instance_color(slot,Color.WHITE)
   belts[side].set_instance_custom_data(slot,state)
   counts[side]+=1
 # Rows move together. Their order changes only on wrap or slot changes.
 # Rebuild from the original insertion order to preserve equal-depth ties.
 if present!=shelf_mask or first_row!=shelf_first:
  shelf_mask=present
  shelf_first=first_row
  shelf_order.clear()
  for slot in ROWS*2:
   if present & (1<<slot): shelf_order.append(slot)
  shelf_order.sort_custom(func(a,b): return belt_rows[a>>1]<belt_rows[b>>1])
 for slot in shelf_order:
  var lane: int=(slot&1)*2
  var i: int=slot>>1
  var item:Battle.Conveyor.Pickup=items.tracks[lane][i]
  var pos:=shelf_positions[slot]
  beam_count=stock(wares,item,lane,i,pos,seconds,beam_count)
  wares+=1
  if item.hp<=0 and lane==0:
   drop_lid(wares,item,lane,pos,seconds)
   wares+=1
 beams.visible_instance_count=beam_count
 goods.visible_instance_count=wares
 freed_at=freed
 for side in 2: belts[side].visible_instance_count=counts[side]
 mines.visible_instance_count=traps
 gems.visible_instance_count=jewels
 supplies.visible=counts[0]+counts[1]+traps+jewels+wares>0

# The foreground rails move faster than the distant island plane.
var surf:=ShaderMaterial.new()
# The world around the gate moves (Stephen, 178): painted layers instead of one still painting.
# The old painting stays until all sheets are there, and only one is fetched per picture, so nothing stutters
# (measured by Codex, December 31).
var alive:=not OS.has_environment("STILL") # the world around the gate moves (178, his yes January 1)
const WORLD:=["sky_map:world_sky.jpg","cloud_map:world_strips.png","land_map:world_land.png","ridge_map:world_ridge.png","mist_map:world_mist.png","mill_map:world_turbine.png","left_0:world_sea_left0.png","left_1:world_sea_left1.png","right_0:world_sea_right0.png","right_1:world_sea_right1.png","coast_map:island.png"]
const SEA_DRAWN:=40
var woken:=0
var world_ink:ShaderMaterial
var horizon:MeshInstance3D
var taster:MeshInstance3D # a single point that looks at each new sheet once, so its first real picture does not stutter (Codex)
# A phone that cannot keep up gets the still painting back, and the sheets leave its memory. Once, not to and fro.
func still_world():
 if not alive: return
 alive=false
 if world_ink and surf==world_ink:
  surf=painted
  horizon.mesh.material=surf
 if is_instance_valid(taster): taster.queue_free()
 world_ink=null
var painted:ShaderMaterial
var woke_at:=-1000
var woke_frame:=-100
const WAKE_FRAMES:=5
const WAKES:=180 # milliseconds between two sheets: whoever starts at once plays while they come
func wake_world():
 # By time and by pictures: a slow device would otherwise find the time up in every picture and take all of it at once (Codex, 931).
 if woken>WORLD.size() or Time.get_ticks_msec()-woke_at<WAKES or Engine.get_process_frames()-woke_frame<WAKE_FRAMES: return
 woke_at=Time.get_ticks_msec()
 woke_frame=Engine.get_process_frames()
 if not world_ink:
  world_ink=ShaderMaterial.new()
  world_ink.shader=load("res://stage/world.gdshader")
  var dot:=QuadMesh.new()
  dot.size=Vector2(.02,.02)
  var look:=StandardMaterial3D.new()
  look.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  dot.material=look
  taster=place(dot,cam.position-cam.basis.z*30)
  return
 if woken<WORLD.size():
  var part:String=WORLD[woken]
  var sheet:Texture2D=load("res://stage/"+part.get_slice(":",1))
  world_ink.set_shader_parameter(part.get_slice(":",0),sheet)
  taster.mesh.material.albedo_texture=sheet
 else:
  taster.queue_free()
  painted=surf
  surf=world_ink
  horizon.mesh.material=surf
 woken+=1
# Everything here goes round without a seam. The speeds have no common beat, so the same picture never comes back.
func breathe(now:float):
 surf.set_shader_parameter("drift",Vector2(fposmod(now/310.0+.30,1),fposmod(now/190.0+.62,1)))
 surf.set_shader_parameter("mills",Vector3(floorf(fposmod(now*20.0,24)),floorf(fposmod(now*17.6+9,24)),floorf(fposmod(now*18.9+16,24))))
 surf.set_shader_parameter("banks",Vector4(fposmod(now/29.0,1),fposmod(now/29.0+.5,1),fposmod(now/23.0+.3,1),fposmod(now/23.0+.8,1)))
 var haze:=fposmod(now*4.0,20)
 surf.set_shader_parameter("haze",Vector3(floorf(haze),fposmod(floorf(haze)+1,20),haze-floorf(haze)))
 for side in 2:
  var wave:=fposmod(now*SEA_DRAWN/5.0+side*SEA_DRAWN*.5,SEA_DRAWN)
  surf.set_shader_parameter(["wave_left","wave_right"][side],Vector3(floorf(wave),fposmod(floorf(wave)+1,SEA_DRAWN),wave-floorf(wave)))
func coast():
 var distance:=600.0
 var quad:=QuadMesh.new()
 var units:=distance/FOCAL
 quad.size=Vector2(640,1138)*units
 surf.shader=preload("res://stage/surf.gdshader")
 surf.set_shader_parameter("coast_map",preload("res://stage/island.png"))
 quad.material=surf
 var island:=place(quad,cam.position+cam.basis*Vector3(0,-86*units,-distance))
 island.basis=cam.basis
 horizon=island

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
 var track:=surface()
 tread.shader=preload("res://stage/conveyor.gdshader")
 track.set_material(tread)
 var road:=surface()
 var paths:=[surface(),surface(),surface()]
 for layer in [road]+paths:
  var mat:=StandardMaterial3D.new()
  mat.albedo_texture=texture
  mat.vertex_color_use_as_albedo=true
  mat.vertex_color_is_srgb=true
  mat.roughness=1
  layer.set_material(mat)
 for i in range(DECK_TOP/20,58): # past the layout, for tall screens
  var y:=float(i*20)
  var end:=y+20
  var a:=half_width(y)
  var b:=half_width(end)
  var outer:=edge(y)
  var far_edge:=edge(end)
  var x1:=[-outer,-a,a,outer]
  var x2:=[-far_edge,-b,b,far_edge]
  for lane in 3:
   var col:=Color("bea99b") if lane==1 else Color("968b89")
   col=col.darkened(.4*(1-smoothstep(240,315,y)))
   strip(road,y,end,270+x1[lane],270+x1[lane+1],270+x2[lane],270+x2[lane+1],col)
   strip(paths[lane],y,end,270+x1[lane],270+x1[lane+1],270+x2[lane],270+x2[lane+1],col.lightened(.09) if lane==1 else col.lightened(.17),.008)

  for side in [-1,1]:
   var rail:float=270+side*outer
   var rail2:float=270+side*far_edge
   var line:float=270+side*a
   var line2:float=270+side*b
   var tint:=Color("59defd") if side<0 else Color("ffad38")
   # Cast curb shadows and concrete parapets, baked once into the deck.
   var u:=pixels(y)
   var v:=pixels(end)
   strip(road,y,end,rail-.48*u,rail+.14*u,rail2-.48*v,rail2+.14*v,Color("555064"),.023)
   beam(road,rail,y,rail2,end,.115,.66,Color("dcd7ce"))
   if i%2==0:
    beam(road,rail,y,lerpf(rail,rail2,.21),y+4.2,.21,.88,Color("494e61"))
    beam(road,rail,y,lerpf(rail,rail2,.21),y+4.2,.19,.95,tint)
   strip(road,y,end,line-.092*u,line+.092*u,line2-.092*v,line2+.092*v,Color("fff3d4"),.027)
   var center:float=lerpf(line,rail,.5)
   var next:float=lerpf(line2,rail2,.5)
   strip(track,y,end,center-2.74*u,center+2.74*u,next-2.74*v,next+2.74*v,Color.WHITE,.016)
   for inset in [.055,.48,.982]:
    var seam:float=lerpf(line,rail,inset)
    var seam2:float=lerpf(line2,rail2,inset)
    strip(road,y,end,seam-.05*u,seam+.05*u,seam2-.05*v,seam2+.05*v,Color("464250"),.025)
 # Equidistant expansion joints and inset amber running lights.
 for i in range(-14,9):
  var z:=i*4.8
  var y:=480+z*DEPTH_SCALE*ZOOM/(1-z*DEPTH_SCALE*SLOPE)
  if y<295 or y>945: continue
  var outer:=edge(y)
  var u:=pixels(y)
  strip(road,y,y+.035*u,270-outer,270+outer,270-outer,270+outer,Color("807376"),.021)
  for col in [-6.95,0.0,6.95]:
   var cx:float=270+u*col
   strip(road,y,y+.14*u,cx-.15*u,cx+.15*u,cx-.15*u,cx+.15*u,Color("564657"),.03)
   strip(road,y+.02*u,y+.12*u,cx-.1*u,cx+.1*u,cx-.1*u,cx+.1*u,Color("ffbe48"),.04)
 track.index()
 place(track.commit(),Vector3.ZERO)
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
   [Vector3(-.061,.151,0),Vector3(.084,.302,.128),Color("44132c")],
   [Vector3(.061,.151,0),Vector3(.084,.302,.128),Color("44132c")],
   [Vector3(0,.457,.014),Vector3(.207,.155,.201),Color("c8132a"),Color("390e24")],
   [Vector3(0,.562,.019),Vector3(.195,.085,.181),tint],
   [Vector3(-.145,.306,-.006),Vector3(.111,.218,.16),Color("ff3523")],
   [Vector3(.145,.306,-.006),Vector3(.111,.218,.16),Color("ff3523")],
   [Vector3(0,.319,0),Vector3(.21,.188,.157),Color("88132b")]],facing)
 # Forward-facing cobalt riflemen. The camera sees the backpack and
 # helmet stripe on the negative Z side after the instance half-turn.
 var ink:=Color("111f43")
 var parts:=[
  [Vector3(0,.245,0),Vector3(.175,.218,.15),ink],
  [Vector3(0,.425,.023),Vector3(.164,.155,.17),tint],
  [Vector3(0,.407,-.067),Vector3(.116,.023,.022),Color("82ccde")],
  [Vector3(0,.258,-.095),Vector3(.131,.154,.082),Color("203963")],
  [Vector3(0,.27,-.14),Vector3(.082,.022,.022),Color("ffcb49")],
  [Vector3(-.148,.327,.21),Vector3(.052,.068,.59),ink]]
 for side in [-1,1]:
  parts.append([Vector3(side*.114,.276,.015),Vector3(.087,.129,.153),tint])
  parts.append([Vector3(side*.055,.1,side*.019),Vector3(.071,.197,.082),ink])
 parts.append([Vector3(0,.502,.018),Vector3(.034,.012,.105),Color("94ddff")])
 for side in [-1,1]:
  parts.append([Vector3(side*.114,.333,.017),Vector3(.079,.027,.122),Color("799bc9")])
 # Separate greaves and boots follow the same stride as their leg.
 for side in [-1,1]:
  parts.append([Vector3(side*.055,.103,side*.019),Vector3(.078,.071,.094),tint])
  parts.append([Vector3(side*.055,.027,side*.019+.022),Vector3(.085,.054,.145),Color("13182b")])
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

# Reuse the hit history so debris, tracer contact and pause share one clock.
# Two independently tumbling halves per sampled casualty, in one draw.
const Reactions=preload("res://src/reactions.gd")
var fragments:=MultiMesh.new()

func init_fragments():
 var mesh:=surface()
 plate(mesh,Vector3.ZERO,Vector3(.18,.14,.11),Color("ca1936"),.44,0)
 plate(mesh,Vector3(0,.028,.056),Vector3(.145,.025,.01),Color("ffca62"),.25,0)
 mesh.index()
 fragments.transform_format=MultiMesh.TRANSFORM_3D
 fragments.mesh=mesh.commit()
 fragments.instance_count=Reactions.HIT_LIMIT*2
 fragments.visible_instance_count=0
 var batch:=MultiMeshInstance3D.new()
 batch.multimesh=fragments
 add_child(batch)

func scatter(hits:PackedVector4Array,now:float):
 var active:=0
 for hit in hits:
  var t:float=(now-hit.z)/Reactions.HIT_LIFE
  if t<0 or t>=1: continue
  var row:=raider_feet(hit.y)
  var origin:=world(270+(hit.x-270)*column(row),row)
  var unit:=RAIDER_CELL*.52
  var size:=unit*(1.-smoothstep(.56,1.,t))
  var variation:=sin(hit.w*2.4)
  for side in [-1.,1.]:
   var lift:float=.32*(1.-t)+(2.4+side*variation*.65)*t*(1.-t)
   var offset:=Vector3(side*(.08+.59*t),lift,-t*(.48+side*variation*.31))
   var spin:=Basis(Vector3.FORWARD,side*t*5.4)*Basis(Vector3.RIGHT,t*(6.+variation))
   fragments.set_instance_transform(active,Transform3D(spin.scaled(Vector3.ONE*size),origin+offset*unit))
   active+=1
 fragments.visible_instance_count=active

# Cut the sculpted Dreadnought into six rigid parts once at startup: hull,
# head, then each side's leg and arm. The gait, recoil and breakup drive them.
const BOSS_HEIGHT:=2.9
func dreadnought()->ArrayMesh:
 var source:Node3D=preload("res://stage/dreadnought_parts.glb").instantiate()
 var shape:MeshInstance3D=source.find_children("*","MeshInstance3D",true,false)[0]
 var arrays:=shape.mesh.surface_get_arrays(0)
 var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
 var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
 var order:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
 var low:=INF
 var high:=-INF
 for v in points:
  low=minf(low,v.y)
  high=maxf(high,v.y)
 var size:=BOSS_HEIGHT/(high-low)
 for i in points.size():
  var v:=points[i]
  points[i]=Vector3(-v.z,v.y-low,v.x)*size
  normals[i]=Vector3(-normals[i].z,normals[i].y,normals[i].x)
 var skin:BaseMaterial3D=shape.mesh.surface_get_material(0).duplicate()
 skin.normal_enabled=false
 skin.metallic=.25
 skin.metallic_texture=null
 skin.roughness=.5
 skin.roughness_texture=null
 # Drop the imported channel with the texture so the hull reuses the preloaded material shaders.
 skin.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
 skin.cull_mode=BaseMaterial3D.CULL_DISABLED
 skin.rim_enabled=true
 skin.rim=.4
 var groups:=[[],[],[],[],[],[]]
 for i in range(0,order.size(),3):
  var middle:=(points[order[i]]+points[order[i+1]]+points[order[i+2]])/3
  var side:=0 if middle.x<0 else 2
  var part:=0
  if middle.y<1.27 and absf(middle.x)>.2: part=2+side
  elif middle.y>2.16 and absf(middle.x)<.64: part=1
  elif absf(middle.x)>.62: part=3+side
  groups[part].append(i)
 pivots=PackedVector3Array([Vector3(0,1.2,0),Vector3(0,2.1,0),Vector3(-.55,1.25,0),Vector3(-.95,1.95,0),Vector3(.55,1.25,0),Vector3(.95,1.95,0)])
 var intact:=SurfaceTool.new()
 intact.begin(Mesh.PRIMITIVE_TRIANGLES)
 for part in 6:
  var local:=SurfaceTool.new()
  local.begin(Mesh.PRIMITIVE_TRIANGLES)
  for first in groups[part]:
   for k in 3:
    var id:=order[first+k]
    for st in [intact,local]:
     st.set_normal(normals[id])
     st.set_uv(uvs[id])
     st.add_vertex(points[id]-(pivots[part] if st==local else Vector3.ZERO))
  local.index()
  local.set_material(skin)
  var fragment:=place(local.commit(),Vector3.ZERO)
  fragment.hide()
  debris.append(fragment)
 intact.index()
 intact.set_material(skin)
 source.free()
 return intact.commit()

var joints:Array[MeshInstance3D]=[]
var titan:RefCounted
var sword:RefCounted
var queen:RefCounted
var hive:RefCounted
var troops:RefCounted
var lamps:=preload("res://stage/lamps.gd").new()
# Where her gun ends, in metres.
func her_muzzle(b:Battle)->Vector3: return actor_world(b.stand(),b.stand_y)+Vector3(0,3.0,-2.2)
var first_army:Texture2D
var yard:RefCounted
var parked:=0.0 # how far his drum has sunk out of the way
var debris:Array[MeshInstance3D]=[]
var pivots:=PackedVector3Array()

func breakup(time:float):
 if time<0 and (warm_frames>=0 or not debris[0].visible): return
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

# Shape the rigid volumes once at mesh creation. Keep the back and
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
 elif id==6:
  v.x*=1.08 if upper else .64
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
  var visor:=[Vector3(side*.006,.48,.12),Vector3(side*.088,.505,.12),
              Vector3(side*.006,.423,.12),Vector3(side*.078,.466,.12)]
  var chest:=[Vector3(0,.345,.084),Vector3(side*.097,.393,.084),
              Vector3(0,.256,.084),Vector3(side*.071,.301,.084)]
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
  elif facing<0 and id in [7,9,13,14,15,16]: foot=1 if id in [7,13,14] else -1
  var arm:=0
  if facing>0 and id in [4,5]: arm=1 if id==4 else -1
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
   elif id==0:
    v.x*=1.06 if corner.y>0 else .67
   elif id==1:
    # Narrow crown and angled nape for the squad helmets.
    v.x*=.71 if corner.y>0 else 1.
    v.z+=.026 if corner.y>0 else 0.
   elif id in [6,8]:
    v.x*=.89 if corner.y>0 else 1.08
    v.z-=.035 if corner.y<0 else 0.
   elif foot!=0:
    v.x*=.84 if corner.y>0 else 1.09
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
 data.resize(size*(16 if slot==1 else 12))
 buffers[slot]=data

var march:ShaderMaterial
var support:ShaderMaterial
const GLEE:=5.4 # how long they cheer
var feet:RefCounted
var spine:Node3D
var nyx_feet:RefCounted
var film:RefCounted
var nyx_film:RefCounted
# Keep the last unarmed sheet cached across weapon pickup for same-hero retries.
var retry_sheet:Texture2D
var wrecks:RefCounted
# How far up the road she stands.
var row:=731.0
# Seconds since she fell, for the last stand. Negative is off.
var fallen_for:=-1.0
var risen:=0.0
var getting_up:=false
var waited:=0.0 # how much of that time is over, 0 to 1
var stands:=0.0 # a boss does not walk on the spot meanwhile
var idle:=0.0 # how long the battle has stood still: sea, clouds and mist never do
var ward:=0.0 # while nothing can touch her after CONTINUE: blue light runs along her outline, her own colours stay
var danger:RefCounted
var siege:RefCounted
# Every spot that is about to be hit, burned into the road.
func mark_dangers(b:Battle):
 danger.begin()
 danger.low=.34 if b.solid and b.ward==b.Ward.BROKEN and b.stage==0 else 1.0
 if b.result=="" and b.boss>0 and b.special_on and (b.stage!=0 or b.swords()): mark_special(b)
 if b.result=="" and b.boss>0 and b.special_on and b.stage==0 and b.special.keen and b.special.kind=="laser": mark_hunt(b)
 if b.result=="":
  for shell in b.foes.shells:
   var f:float=clampf((b.time-shell.fired)/Battle.Foes.SHELL_TIME,0,1)
   var round:float=Battle.Foes.RADIUS*STRAFE
   danger.add(actor_world(shell.x,shell.y),Vector2(round,round*.8),f,false,b.time)
  if b.boss>0 and b.strike_left>0 and b.fierce and not b.artillery():
   var f:float=1-b.strike_left/b.strike_time
   if b.stage==Battle.Boss.DREADNOUGHT:
    var round:float=Battle.MARK_HALF*STRAFE
    danger.add(actor_world(b.mark_x,b.mark_y),Vector2(round,round*.8),f,false,b.time)
   else:
    var far:=world(270,430.0 if b.stage==Battle.Boss.HIVE_QUEEN else clampf(drum_row(b),300,612)).z
    var near:=world(270,900).z
    var half:=(near-far)*.5
    if b.stage==Battle.Boss.HIVE_QUEEN:
     # Where the rules turn from one lane into the next.
     var edges:=[-13.2,-132*STRAFE,132*STRAFE,13.2]
     var left:float=edges[b.strike_lane]
     var right:float=edges[b.strike_lane+1]
     danger.add(Vector3((left+right)*.5,0,far+half),Vector2((right-left)*.5,half),f,true,b.time)
    else:
     var gap:float=(b.gap_x-270)*STRAFE
     var open:=Battle.GAP_HALF*STRAFE-.12 # what the rules spare, and not a step more
     for band in [[-13.2,gap-open],[gap+open,13.2]]:
      if band[1]-band[0]>.3: danger.add(Vector3((band[0]+band[1])*.5,0,far+half),Vector2((band[1]-band[0])*.5,half),f,true,b.time)
 if b.result=="" and b.fierce and b.obstacle.active(b.time): mark_way(b)
 danger.finish()
 barrier.sync(b.obstacle,b.time,Battle.depth(row))

# The great laser runs after her: red is what it still has to cross, right to where it stops.
func mark_hunt(b:Battle):
 var cycle=b.special
 var go:float=0.0 if cycle.phase==cycle.Phase.WARNING else cycle.striking() if cycle.phase==cycle.Phase.ACTIVE else 1.0
 if cycle.phase==cycle.Phase.RECOVERY: return
 var ends:=[siege.hunt_x(cycle,go),siege.hunt_x(cycle,1)]
 ends[0]-=signf(ends[1]-siege.hunt_x(cycle,0))*40*Battle.ACROSS # the beam itself
 var left:float=minf(ends[0],ends[1])
 var right:float=maxf(ends[0],ends[1])
 # A hair wider than the rules at the end where it stops.
 if ends[1]>ends[0]: right+=.3
 else: left-=.3
 var top:=world(270,maxf(440.0,boss_row-10)).z
 var near:=Battle.depth(812)+4
 danger.add(Vector3((left+right)*.5,0,(top+near)*.5),Vector2((right-left)*.5,(near-top)*.5),cycle.warning() if cycle.phase==cycle.Phase.WARNING else 1.0,true,b.time)

# Where the next blow falls, and the safe place beside it.
func mark_special(b:Battle):
 var cycle=b.special
 # The Queen's big set has marks of its own, see hive.gd.
 if b.sky(): return
 var f:float=cycle.warning()
 for zone in cycle.zones:
  if zone.has("center"):
   var round:float=zone.radius*STRAFE
   danger.add(actor_world(zone.center.x,zone.center.y),Vector2(round,round*.8),f,false,b.time)
 # Red stays until the danger is over, not only until the blow lands.
 if cycle.phase!=cycle.Phase.WARNING and not (preload("res://src/palette.gd").strict and cycle.phase==cycle.Phase.ACTIVE): return
 var near:=Battle.depth(812)
 match cycle.kind:
  "chop","charge":
   var r:Rect2=cycle.zones[0].rect
   var top:=world(270,maxf(430.0,boss_row-20)).z
   danger.add(Vector3((r.get_center().x-270)*STRAFE,0,(top+near+4)*.5),Vector2(r.size.x*.5*STRAFE,(near+4-top)*.5),f,true,b.time)
  "blades","blast","ram":
   var top:=world(270,maxf(440.0,boss_row-10)).z
   for zone in cycle.zones:
    var r:Rect2=zone.rect
    danger.add(Vector3((r.get_center().x-270)*STRAFE,0,(top+near+4)*.5),Vector2(r.size.x*.5*STRAFE,(near+4-top)*.5),f,true,b.time)
  "laser","scythe","magnet","sweep":
   var r:Rect2=cycle.zones[0].rect
   var ahead:bool=cycle.safe_y<r.position.y
   var top:=Battle.depth(r.position.y-(0 if ahead else 40))
   var low:=Battle.depth(r.end.y+(24 if ahead else 0))
   danger.add(Vector3(0,0,(top+low)*.5),Vector2(13.2,(low-top)*.5),f,true,b.time)
  "pound","saws":
   var far:=world(270,430).z
   var half:=(near+4-far)*.5
   var gap:float=(cycle.gap_x-270)*STRAFE
   var open:float=(68.0 if cycle.kind=="saws" else cycle.SLOT*.5)*STRAFE
   for band in [[-13.2,gap-open],[gap+open,13.2]]:
    if band[1]-band[0]>.4: danger.add(Vector3((band[0]+band[1])*.5,0,far+half),Vector2((band[1]-band[0])*.5,half),f,true,b.time)

# The track the train is about to take. The laser gates speak for themselves.
func mark_way(b:Battle):
 var h=b.obstacle
 if not h.train: return
 var near:=Battle.depth(row)+5
 barrier.set_out(h,b.time)
 var head:=maxf(barrier.ahead.x,-58.0)
 if near-head<3: return
 var busy:float=-(h.way(b.time,0)-270)*STRAFE
 danger.add(Vector3(busy,0,(head+near)*.5),Vector2(5.0,(near-head)*.5),clampf((b.time-h.born)/4.5,.05,1),true,b.time)

# Seconds since a direct hit, for her stagger. Negative is off.
var hurt_for:=-1.0
var nyx_spine:Node3D
var nyx_tip:Vector3


func _ready():
 # Draw the far boots first even within a staggered row.
 ally_order.sort_custom(func(a,b): return ally_slot(a).y<ally_slot(b).y)
 add_child(cam)
 # The width decides the scale, so a taller screen simply sees more.
 cam.keep_aspect=Camera3D.KEEP_WIDTH
 cam.fov=rad_to_deg(2*atan(tan(deg_to_rad(FOV)*.5)*540.0/960.0))
 cam.near=2.0
 cam.position=Vector3(0,sin(ANGLE),cos(ANGLE))*FOCAL/(ZOOM*SCALE)
 cam.rotation.x=-ANGLE
 var light:=DirectionalLight3D.new()
 # Up on the left, where everybody else gets their sun from.
 light.rotation_degrees=Vector3(-44,-60,0)
 light.light_color=Color("fff1dc")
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
 fort()
 supply_tracks()
 init_fragments()
 for slot in 2:
  var batch:MultiMesh=[swarm,allies][slot]
  batch.transform_format=MultiMesh.TRANSFORM_3D
  batch.use_custom_data=slot==1
  batch.mesh=soldier(slot==1)
  allocate(batch,slot,1024 if slot==0 else ALLIES_SHOWN)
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
  # Joints only track where each piece starts when he breaks apart.
  joint.layers=0
  joint.position=pivots[i]
  boss.add_child(joint)
  joints.append(joint)
 queen=preload("res://stage/queen.gd").new(self)
 hive=preload("res://stage/hive.gd").new(self,siege,queen)
 sword=preload("res://stage/sword.gd").new(self)
 siege.guests.append(sword.kneel_dust)
 thrown=preload("res://stage/thrown.gd").new(self,HIT_SHEET,siege)
 siege.guests.append(sword.lunge_dust)
 siege.guests.append(sword.blade_light)
 titan=preload("res://stage/dreadnought.gd").new(boss,BOSS_HEIGHT,debris[0].mesh.surface_get_material(0))
 hero=Node3D.new()
 add_child(hero)
 feet=preload("res://stage/heroine.gd").new(hero)
 spine=feet.spine
 # The rig stays as the shadow caster's skeleton. The film is what shows.
 feet.model.hide()
 feet.gun.hide()
 film=preload("res://stage/film.gd").new(hero)
 vega_muzzle=film.tip
 var cel:=ShaderMaterial.new()
 cel.shader=preload("res://stage/cel.gdshader")
 alternate=Node3D.new()
 add_child(alternate)
 nyx_feet=preload("res://stage/heroine.gd").new(alternate,1)
 nyx_feet.stance=1
 nyx_spine=nyx_feet.spine
 nyx_feet.model.hide()
 nyx_feet.gun.hide()
 nyx_feet.skirt.hide()
 nyx_film=preload("res://stage/film.gd").new(alternate,"nyx")
 nyx_tip=nyx_film.tip
 var haze:=GradientTexture2D.new()
 haze.fill=GradientTexture2D.FILL_RADIAL
 haze.fill_from=Vector2(.5,.5)
 haze.fill_to=Vector2(1,.5)
 haze.width=128
 haze.height=128
 haze.gradient=Gradient.new()
 haze.gradient.offsets=PackedFloat32Array([0,.4,1])
 haze.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.45),Color(1,1,1,0)])
 drop=preload("res://stage/drop.gd").new(self,haze)
 pod=preload("res://stage/pod.gd").new(self)
 pod.tall=ALLY_CELL
 runway=preload("res://stage/runway.gd").new(self)
 init_threats()
 first_army=march.get_shader_parameter("sheet")
 wrecks=preload("res://stage/wreck.gd").new(self,first_army)
 troops=preload("res://stage/troops.gd").new(self,siege.batch.mesh)
 hornets=preload("res://stage/hornets.gd").new(self,siege.batch.mesh,mines.mesh)
 thresher=preload("res://stage/thresher.gd").new(self,BOSS_HEIGHT)
 yard=preload("res://stage/yard.gd").new(self,siege,thresher)
 var ring:=TorusMesh.new()
 ring.inner_radius=.51
 ring.outer_radius=.574
 var ring_mat:=StandardMaterial3D.new()
 ring_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 ring_mat.albedo_color=Color("ffba45")
 ring.material=ring_mat
 marker=place(ring,Vector3.ZERO)
 var plane:=PlaneMesh.new()
 plane.size=Vector2(10,10)
 plane.material=shadow_mat
 shadow_mat.shader=preload("res://stage/ground.gdshader")
 shade_plane=place(plane,Vector3.ZERO)
 # The film casts its own silhouette now.
 shade_plane.hide()
 # A soft pool under his boots and a longer one the way the sun throws it.
 boss_shade=PlaneMesh.new()
 boss_shade.size=Vector2(2,2)
 var pool:=ShaderMaterial.new()
 pool.shader=preload("res://stage/pool.gdshader")
 boss_shade.material=pool
 pool.render_priority=-1
 big_shade=place(boss_shade,Vector3.ZERO)
 big_shade.hide()

var boss_shade:PlaneMesh
var big_shade:MeshInstance3D
# Every boss stands on the same soft shadow, sized to him.
func shade_boss(b:Battle):
 big_shade.visible=b.boss>0 and boss_reach>0
 if not big_shade.visible: return
 var wide:=boss_reach/pixels(boss_row)
 var x:float=queen.body.position.x if b.stage==1 else thresher.root.position.x if b.stage==2 else boss.position.x
 var at:=world(270,boss_row)
 big_shade.position=Vector3(x+wide*.35,.05,at.z+wide*.42)
 big_shade.scale=Vector3(wide*1.45,1,wide*1.05)
 # He casts a true shadow of his own. Under him only the contact stays dark.
 if b.stage==0:
  big_shade.position=Vector3(x,.05,at.z+wide*.10)
  big_shade.scale=Vector3(wide*1.0,1,wide*.42)

var shadow_mat:=ShaderMaterial.new()
var shade_plane:MeshInstance3D

func cast_point(local:Vector3)->Vector2:
 return Vector2(local.x+.42*local.y,local.z+.53*local.y)

func ground_commander(pilot:int,rig):
 shade_plane.position=hero.position+Vector3.UP*.043
 var torso:=nyx_spine if pilot==Battle.Hero.NYX else spine
 var tip:=nyx_tip if pilot==Battle.Hero.NYX else vega_muzzle
 shadow_mat.set_shader_parameter("torso",cast_point(torso.global_position-hero.global_position))
 shadow_mat.set_shader_parameter("muzzle",cast_point(tip.lerp(torso.global_position-hero.global_position,.6)))
 for i in 2:
  var boot:Vector3=rig.legs[i].foot.global_position-hero.global_position
  shadow_mat.set_shader_parameter("left_boot" if i==0 else "right_boot",cast_point(boot))

var last_formation

# Large allies flank the commander in two wedges and leave her silhouette and
# firing lane clear. A bigger squad is denser, but only the nearest are drawn.
const ALLIES_SHOWN:=24
static func ally_slot(i:int)->Vector2:
 var pair:=i>>1
 var column:=pair%3
 var line:=pair/3
 var side:=-1.0 if i%2==0 else 1.0
 var jitter:=sin(i*7.31)
 return Vector2(side*(2.05+column*1.95+line*.12+.2*jitter),772+line*42-column*15+5*sin(i*3.7))

func ally_center(i:int)->float:
 var middle:float=last_x if last_formation==null else last_formation.centers[mini(i/6,3)]
 return (middle-270)*STRAFE

# Slot offsets depend only on the soldier index. Centers still follow the formation.
var ally_slots:=PackedVector2Array(range(ALLIES_SHOWN).map(ally_slot))

func ally_place(i:int)->Vector3:
 var slot:=ally_slots[i]
 var center:=ally_center(i)
 # Close ranks beside the rail instead of walking over it.
 var room:=ROAD_HALF+BELT_WIDTH-1.1-center*signf(slot.x)
 var pos:=world(270,slot.y)
 pos.x=center+slot.x*minf(1,room/8.2)
 return pos

# Where each soldier on show stands on the screen, and how tall.
const HIT_SHEET:=preload("res://stage/allies_hit.png")
var thrown # soldiers in the air, in the world
# A thrown soldier leaves a gap until the next in line steps up.
const REFILL:=.62
var fallen:Dictionary={}
# Nobody appears in the ranks (Stephen, December 31). A place stays empty until the
# soldier from the pack has run there. Whoever joins without a pack runs up from behind.
var coming:Dictionary={} # place: when he is there
var rising:Dictionary={} # place: when he set out
const CATCH_UP:=.85
# After CONTINUE they come from further back, out of the edge of the picture and not out of nothing.
const COMES:=1.25
const LANDS:=.08 # he is there and sets his last foot down
const FAR:=13.0
const STRIDE:=6.4 # metres he covers with two long steps: his legs go as fast as he does, slow enough to be seen
var squad_seen:=-1
var squad_time:=0.0
var squad_of
# A special soldier runs in like everybody else, and the rifleman on his spot walks back to the new place (146).
# Off until Stephen has seen it and said yes.
static var musters:=OS.has_environment("MUSTER")
const ROOM:=.62 # how long the rifleman walks
var makes_room:Dictionary={} # place: when he set out, and the place he gives up
var specials_seen:=[0,0]
func muster_in(b:Battle,t:float):
 # The places that are new in this moment.
 var free:=[]
 for i in rising: if rising[i]>=t+lingered: free.append(i)
 for kind in 2:
  var now:int=b.heavies.count[kind]
  for k in range(specials_seen[kind],now):
   var i:int=heavies.PLACES[kind][k]
   if i>=b.recruits or coming.has(i): continue
   var wait:float=.14*(k-int(specials_seen[kind]))
   var side:=signf(ally_place(i).x-hero.position.x)
   free.erase(i)
   # Everybody behind him on his side moves one place back, each a moment after the one before. Nobody crosses in front of her.
   var chain:=[i]
   for next in range(i+1,mini(b.recruits,ALLIES_SHOWN)):
    if signf(ally_place(next).x-hero.position.x)!=side or heavies.kinds.get(next,0)!=0 or makes_room.has(next) or coming.has(next): continue
    if heavies.PLACES[0].slice(0,b.heavies.count[0]).has(next) or heavies.PLACES[1].slice(0,b.heavies.count[1]).has(next): continue
    if rising.has(next) and not free.has(next): continue
    chain.append(next)
    if free.has(next): break
   for n in range(1,chain.size()): makes_room[chain[n]]=[t+wait+.045*(n-1),chain[n-1]]
   if chain.size()>1 and free.has(chain[-1]):
    free.erase(chain[-1])
    rising.erase(chain[-1])
   rising[i]=t+lingered+wait+.10
  specials_seen[kind]=now
func absent(i:int)->bool: return coming.has(i) or rising.has(i) or away(i) or rejoiced>=0 # whoever still cheers does not fire
# Torn off and nobody in his place yet. The next blow cannot take him: a group was there all at once that nobody had seen.
func away(i:int)->bool: return fallen.has(i) and squad_time>fallen[i]-REFILL-.75 and squad_time<fallen[i]+.1
func newcomers(b:Battle,t:float):
 if b!=squad_of or t<squad_time:
  coming.clear()
  rising.clear()
  squad_seen=b.recruits
  squad_of=b
  makes_room.clear()
  specials_seen=b.heavies.count.duplicate()
 squad_time=t
 for i in range(maxi(0,squad_seen),mini(b.recruits,ALLIES_SHOWN)):
  if not coming.has(i): rising[i]=t+lingered+.05*(i-squad_seen)+(.03 if getting_up else 0.0)
 if musters and b.elites: muster_in(b,t)
 for book in [coming,rising,makes_room]: for i in book.keys(): if i>=b.recruits: book.erase(i)
 squad_seen=b.recruits
func ally_spots(squad:int)->Array:
 var spots:=[]
 for i in mini(squad,ALLIES_SHOWN):
  if absent(i): continue
  var place:=ally_place(i)
  var feet:=on_glass(place)
  if feet.x<-20 or feet.x>560: continue
  spots.append([i,feet,feet.y-on_glass(place+Vector3.UP*ALLY_CELL*.97).y])
 return spots

func ally_muzzle_world(i:int)->Vector3:
 i%=ALLIES_SHOWN
 var running:=0 if last_formation==null else int(last_formation.jogging[mini(i/6,3)])
 if i<hurry.size() and hurry[i]>.5: running=1 # his rifle hangs lower while he walks
 var tip:Vector2=ALLY_TIP[running]*ALLY_CELL
 # The same lean toward the lens that crowd.gdshader gives each quad.
 # Where he really stands: whoever has stepped aside fires from there, not from the empty place (fresh review, January 1).
 return ally_place(i)+(shoved[i] if i<shoved.size() else Vector3.ZERO)+Vector3(tip.x,tip.y*cos(.2443461)+.03,-tip.y*sin(.2443461)+.116)

func ally_muzzle(i:int)->Vector2: return on_glass(ally_muzzle_world(i))

func holds_fire(pilot:int)->bool: return pilot==Battle.Hero.VEGA and film!=null and film.lifts()
func muzzle_world(x:float,pilot:int)->Vector3:
 return actor_world(x,row)+(nyx_tip if pilot==Battle.Hero.NYX else vega_muzzle)

var ally_order:=range(ALLIES_SHOWN)
# How much a soldier is in a marked danger zone, or hides it from the player by
# standing between it and the lens. From 0 to 1.
const HIDES:=15.0 # metres of road a soldier covers up the screen
func endangered(at:Vector3,sources:Array)->float:
 var most:=0.0
 for source in sources:
  for zone in source:
   var ahead:float=at.z-zone[0].z
   var way:=Vector2(maxf(0,absf(at.x-zone[0].x)-.7)/zone[1].x,maxf(0,ahead-HIDES if ahead>0 else -ahead)/zone[1].y)
   var far:float=maxf(way.x,way.y) if zone[2] else way.length()
   most=maxf(most,zone[3]*(1-smoothstep(.95,1.25,far)))
 for line in siege.paths:
  var here:=Vector2(at.x,at.z-HIDES*.5)
  var far:=here.distance_to(Geometry2D.get_closest_point_to_segment(here,Vector2(line[0].x,line[0].z),Vector2(line[1].x,line[1].z)))
  most=maxf(most,line[3]*(1-smoothstep(line[2]+.4,line[2]+1.3,far)))
 return most

# The squad sees shells coming. Whoever stands in a circle backs out of it to
# the nearest edge, is thrown back by the blast, and closes ranks afterwards.
var shoved:=PackedVector3Array()
var hurry:=PackedFloat32Array()
# However many things push at once, and even when they stop all at once: nobody is somewhere else from one picture to the
# next. Found by the look check (tests/look_soldiers.gd), January 1.
const SHOVE:=26.0 # metres in a second
var pace_of:=PackedFloat32Array() # metres a second over the road, while they make room
var was_at:=PackedFloat32Array()
var walks_now:=PackedByteArray()
var gait:=PackedFloat32Array() # how he moves now, and since when
var gait_at:=PackedFloat64Array()
var walked_at:=-1.0
var braced_at:=-1.0
func brace_squad(battle:Battle,t:float):
 shoved.resize(ALLIES_SHOWN)
 if pace_of.size()!=ALLIES_SHOWN:
  pace_of.resize(ALLIES_SHOWN)
  pace_of.fill(9.0)
  was_at.resize(ALLIES_SHOWN)
  walks_now.resize(ALLIES_SHOWN)
  gait.resize(ALLIES_SHOWN)
  gait_at.resize(ALLIES_SHOWN)
  walks_now.fill(1)
 var before:=shoved.duplicate()
 var reach:=SHOVE*(t-braced_at) if t>=braced_at and t-braced_at<.3 else INF
 braced_at=t
 hurry.resize(ALLIES_SHOWN)
 shoved.fill(Vector3.ZERO)
 hurry.fill(0.0)
 var clear:float=pod.room(battle) if pod else 0.0
 var calming:=0.0
 if battle.special and battle.special_stage==0 and battle.special.kind=="laser" and not battle.special_on and t>=battle.special_end: calming=1-smoothstep(.25,1.05,t-battle.special_end)
 if siege.threats.is_empty() and siege.scars.is_empty() and siege.alarm<=0 and calming<=0 and clear<=0:
  for i in ALLIES_SHOWN: shoved[i]=before[i].move_toward(Vector3.ZERO,reach)
  pace_of.fill(9.0)
  walks_now.fill(1)
  return
 for i in ALLIES_SHOWN:
  var at:=ally_place(i)
  var nerve:=fposmod(sin(i*12.9898)*43758.547,1.0)
  var push:=Vector3.ZERO
  for threat in siege.threats:
   var dx:float=at.x-threat[0].x
   if absf(dx)>=threat[1]*1.1: continue
   var u:=smoothstep(.12+.30*nerve,.62+.30*nerve,threat[2])
   push+=Vector3((1.0 if dx>=0 else -1.0)*(threat[1]*1.1-absf(dx))*u*.85,0,1.5*u)
   if u>.02 and u<.98: hurry[i]=1.0
  for scar in siege.scars:
   var age:float=t-scar[1]
   var dx:float=at.x-scar[0].x
   var half:float=scar[4]
   var side:=1.0 if dx>=0 else -1.0
   if age<0 or age>2.2: continue
   # Only what comes down among them or right before them. A shell that hits raiders far away made the whole squad jump.
   if absf(at.z-scar[0].z)>15.0: continue
   if absf(dx)<half*1.1:
    # Still out of the circle, then back into line.
    var k:=1-smoothstep(1.05+.35*nerve,1.75+.35*nerve,age)
    push+=Vector3(side*(half*1.1-absf(dx))*k*.85,0,1.5*k)
    if k>.02 and k<.98: hurry[i]=1.0
   var near:=1-smoothstep(half*.7,half*2.3,absf(dx))
   if near>0:
    var blow:=(1-exp(-age*18))*(1-smoothstep(.45,1.5,age))
    push+=Vector3(side*.7*near*blow,near*1.15*maxf(0,sin(PI*clampf(age/.46,0,1))),2.3*near*blow)
  if siege.alarm>0 or calming>0:
   # A beam is coming: everyone backs off a step, flinches as it passes and
   # comes forward again.
   var u:=maxf(smoothstep(.15+.35*nerve,.65+.35*nerve,siege.alarm),calming)
   push.z+=1.7*u
   if u>.02 and u<.98: hurry[i]=1.0
   if siege.beam_x<INF:
    var near:=1-smoothstep(.6,3.6,absf(at.x-siege.beam_x))
    push+=Vector3(0,.55*near,1.6*near)
  if clear>0:
   # A weapon canister comes down among them: whoever stands there steps aside, it lies free on the road (Stephen, 198).
   var step:Vector2=pod.aside(at,hero.position.x,nerve)
   push.x+=step.x
   hurry[i]=maxf(hurry[i],step.y)
  # Two circles can push from both sides. Nobody leaves the bridge.
  var most:=2.2 if clear<=0 else 3.1
  push.x=clampf(push.x,-most,most)
  push.z=minf(push.z,4.2)
  shoved[i]=before[i].move_toward(push,reach)
  # His legs walk from the first bit of the way to the last: he glid along with his feet still (fresh review, January 1).
  if clear>0 and absf(shoved[i].x-before[i].x)>.018: hurry[i]=1.0 # slower than that he would march on the spot
  # While the ranks close and the squad follows her at once, one undoes the other: his legs go by how far he really gets.
  if clear>0:
   var here:float=at.x+shoved[i].x
   pace_of[i]=lerpf(pace_of[i],absf(here-was_at[i])/maxf(t-walked_at,.001),.35) if t>walked_at and t-walked_at<.1 else 9.0
   was_at[i]=here
   # He starts to walk at two metres a second and stands again below seven tenths: no single picture of a step in between.
   if pace_of[i]>2.0: walks_now[i]=1
   elif pace_of[i]<.7: walks_now[i]=0
  else:
   pace_of[i]=9.0
   walks_now[i]=1
 walked_at=t

const Heavies:=preload("res://stage/heavies.gd")
var veil:=PackedFloat32Array() # how solid each soldier is drawn
var veiled_at:=0.0
var heavies:Heavies
func sync_allies(b:Battle,formation,t:float):
 last_formation=formation
 if not heavies:
  heavies=Heavies.new(self)
  siege.guests.append(heavies.smoke)
 heavies.muster(b)
 newcomers(b,t)
 var count:=mini(b.recruits,ALLIES_SHOWN)
 allies.visible_instance_count=count
 if count==0:
  if clear_ones: clear_ones.hide()
  support.set_shader_parameter("layer",0.0)
  heavies.sync(b,self,t) # nobody left: their beams go too, they stood on the empty bridge after Continue (Stephen, 181)
  return
 # Nobody steps into a gap while a blow goes through it: he would stand in the blade unharmed.
 if not fallen.is_empty() and b.special and b.swords():
  var blow:float=b.time+b.special.ticks_left/60.0 if b.special_on and b.special.phase==b.special.Phase.WARNING else b.special_at
  # (Not earlier: somebody who is away for longer than REFILL+.75 counts as not yet hit, and would be seen once more.)
  if b.time>blow-.7 and b.time<blow+.6:
   for i in fallen: if fallen[i]>b.time and fallen[i]<blow+.6: fallen[i]=blow+.6
 var hero_x:=hero.position.x
 var hazards:bool=not (siege.covers.is_empty() and danger.covers.is_empty() and siege.paths.is_empty())
 var sources:=[siege.covers,danger.covers] if hazards else []
 var packed:PackedFloat32Array=buffers[1]
 var base:=0
 if veil.size()!=ALLIES_SHOWN:
  veil.resize(ALLIES_SHOWN)
  veil.fill(1.0)
 var soft:=1-exp(-clampf(t+lingered-veiled_at,0,.1)*16)
 var eye:Vector3=get_viewport().get_camera_3d().global_position if pod.turned>.01 else Vector3.ZERO
 veiled_at=t+lingered
 for i in ally_order:
  if i>=count: continue
  var rank:=mini(i/6,3)
  var pos:=ally_place(i)+shoved[i]
  var here:=1.0
  var hurried:=0.0
  var paced:=0.0
  if coming.has(i):
   here=clampf((t-coming[i]+.08)/.14,0,1)
   if here>=1: coming.erase(i)
  elif rising.has(i):
   var run:float=clampf((t+lingered-rising[i])/(COMES if getting_up else CATCH_UP),0,1)
   here=float(t+lingered>=rising[i])
   hurried=float(run<1) if getting_up else 1-smoothstep(.8,1,run) # after CONTINUE he runs to his very place: standing for a picture and then one foot up again was a stumble
   var left:float=(FAR*(1-run*(1.6-.6*run)) if getting_up else 9.5*(1-run*(2-run)))
   pos.z+=left
   # They give her and her cannon room while they pass, and close up at the end.
   if getting_up and absf(pos.x-hero_x)<3.4: pos.x+=signf(pos.x-hero_x)*1.05*(1-smoothstep(.55,1.0,run))
   paced=-left/STRIDE
   if run>=1 and (not getting_up or t+lingered-rising[i]>=COMES+LANDS): rising.erase(i)
  elif makes_room.has(i):
   var walk:float=clampf((t-makes_room[i][0])/ROOM,0,1)
   hurried=sin(PI*walk)
   pos+=(ally_place(makes_room[i][1])-ally_place(i))*(1-smoothstep(0,1,walk))
   if walk>=1: makes_room.erase(i)
  packed[base]=ALLY_CELL*CELL_WIDTH
  packed[base+5]=ALLY_CELL
  packed[base+10]=ALLY_CELL
  packed[base+3]=pos.x
  packed[base+7]=pos.y
  packed[base+11]=pos.z
  packed[base+12]=maxf(formation.jogging[rank],maxf(hurry[i],hurried)) if walks_now[i] or hurried>0 else 0.0
  # Nobody takes a step for a single picture: whoever has just begun to walk or to stand does it for an eighth of a second at least.
  if (packed[base+12]>.5)!=(gait[i]>.5) and t>=gait_at[i] and t-gait_at[i]<.125: packed[base+12]=gait[i]
  elif (packed[base+12]>.5)!=(gait[i]>.5) or t<gait_at[i]:
   gait[i]=packed[base+12]
   gait_at[i]=t
  if getting_up and rising.has(i):
   var on_way:float=t+lingered-rising[i]-COMES
   packed[base+12]=-1.0 if on_way>=0 else 1+smoothstep(-.45,-.03,on_way) # over 1: how far his soft drawing has come towards the inked one of the cheer
  packed[base+13]=fposmod(formation.stride[rank]+(maxf(hurry[i],hurried)*(t+lingered)*1.7 if paced==0 else paced)+i*.37+(t+lingered)*.035*sin(i*7.31),1.0)
  packed[base+14]=i+64*int(heavies.kinds.get(i,0))
  # Allies may crowd the commander. Anyone in front of her turns see-through.
  packed[base+15]=lerpf(.26,1,smoothstep(1.1,2.1,absf(pos.x-hero_x)))
  if pod.turned>.01: packed[base+15]=minf(packed[base+15],pod.before(pos,eye)) # whoever stands in front of the weapon canister (pod.gd)
  if pod.among==3 and pod.stands_at!=Vector3.INF and pos.z>pod.stands_at.z+.05: packed[base+15]=minf(packed[base+15],lerpf(.16,1,smoothstep(1.0,1.75,absf(pos.x-pod.stands_at.x-.1))))
  var risk:=endangered(pos,sources) if hazards else 0.0
  # See-through and solid flow into each other. In one picture all rows were seen, in the next only the front one.
  veil[i]=lerpf(veil[i],minf(maxf(packed[base+15],.34 if pod.among!=3 else .16),1-.42*risk),soft)
  packed[base+15]=veil[i]*here
  if fallen.has(i):
   var back:float=(t-fallen[i])/.25
   # Still on his feet until it reaches him, gone while he is in the air.
   if back>=1 or back<-20: fallen.erase(i)
   elif back>-(REFILL+.75)/.25: packed[base+15]*=clampf(back,0,1)
  base+=16
 buffers[1]=packed
 allies.buffer=packed
 if pod.among==4: one_layer(packed,count*16)
 heavies.sync(b,self,t)

# SEE-THROUGH ONCE, NOT THREE TIMES. Whoever is see-through (in front of her, in front of a weapon canister) is taken out of the painting and painted after
# it, the nearest first, and every spot only once. Solid ones beside them keep their spots. Nothing is done while nobody is see-through.
const LAYER_SHARED:=["sheet","party","friendly","clock","recoil","glee","glee_end","lead","surge","clear_at","newest"]
var clear_ones:MultiMeshInstance3D
var clear_ink:ShaderMaterial
# Only the living: behind "full" the list still holds the last values of those who fell, and they stood on the road as glass ghosts (Codex, January 2).
func one_layer(packed:PackedFloat32Array,full:int):
 var low:=INF
 var wide:=-INF
 for i in range(15,full,16):
  if packed[i]<.97 and packed[i]>.03:
   low=minf(low,packed[i-12])
   wide=maxf(wide,packed[i-12])
 support.set_shader_parameter("layer",1.0 if low<INF else 0.0)
 if not clear_ones:
  if low==INF: return
  clear_ones=MultiMeshInstance3D.new()
  clear_ones.multimesh=MultiMesh.new()
  clear_ones.multimesh.transform_format=MultiMesh.TRANSFORM_3D
  clear_ones.multimesh.use_custom_data=true
  clear_ones.multimesh.mesh=allies.mesh
  clear_ones.multimesh.instance_count=allies.instance_count
  clear_ink=ShaderMaterial.new()
  clear_ink.shader=preload("res://stage/crowd_layer.gdshader")
  clear_ink.render_priority=2
  clear_ink.set_shader_parameter("layer",2.0)
  clear_ones.material_override=clear_ink
  clear_ones.sorting_offset=1000 # after the solid ones
  clear_ones.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  clear_ones.custom_aabb=AABB(Vector3(-60,-5,-300),Vector3(120,60,400))
  add_child(clear_ones)
 clear_ones.visible=low<INF
 if low==INF: return
 var near:=PackedFloat32Array()
 for i in range(full-16,-1,-16):
  if packed[i+15]>.03 and packed[i]!=0 and packed[i+3]>low-ALLY_CELL*.75 and packed[i+3]<wide+ALLY_CELL*.75: near.append_array(packed.slice(i,i+16))
 clear_ones.multimesh.visible_instance_count=near.size()/16
 near.resize(packed.size())
 clear_ones.multimesh.buffer=near
 for what in LAYER_SHARED:
  var value:Variant=support.get_shader_parameter(what)
  if value!=null: clear_ink.set_shader_parameter(what,value)

# INTERLOCKED, NEVER PASTED ON (Stephen, December 30). The raiders are painted far
# to near and leave no depth behind. While there is fire or a blast on the road
# they are drawn once more, only as depth, so it burns between their ranks and
# whoever stands in front of it hides it.
const SHARED:=["sheet","clock","newest","well","bulks","bulk_count","lane"]
var ranks:MultiMeshInstance3D
var ranks_ink:ShaderMaterial
func interlock(on:bool):
 if not ranks:
  if not on: return
  ranks=MultiMeshInstance3D.new()
  ranks.multimesh=swarm
  ranks_ink=ShaderMaterial.new()
  ranks_ink.shader=preload("res://stage/crowd_depth.gdshader")
  ranks_ink.render_priority=2
  ranks.material_override=ranks_ink
  ranks.sorting_offset=-1000
  ranks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  ranks.custom_aabb=AABB(Vector3(-60,-5,-300),Vector3(120,60,400))
  add_child(ranks)
 ranks.visible=on
 if not on: return
 for what in SHARED:
  var value:Variant=march.get_shader_parameter(what)
  if value!=null: ranks_ink.set_shader_parameter(what,value)

# While the light of a gate rolls over them, the squad is drawn once more, only as depth
# and every body as deep as its feet: the glass colours whoever it has passed, whole, and
# nobody who still stands in front of it (Stephen, December 31, 169).
const HERO_SHARED:=["sheet","rect","box","sway","plait","plait_at","bend"]
const SQUAD_SHARED:=["sheet","party","friendly","clock","recoil","glee","glee_end","lead"]
var rows:MultiMeshInstance3D
var rows_ink:ShaderMaterial
# The last landing step also samples party, even before the cheer starts.
var warming_rise:=false
var cheering:=false
var party_bound:=false
func bind_party(needed:bool):
 if party_bound==needed: return
 party_bound=needed
 var sheet:Texture2D=load("res://stage/allies_cheer.png") if needed else null
 support.set_shader_parameter("party",sheet)
 # Hidden gate rows keep their material and skip null uniforms in stand_apart.
 if rows_ink: rows_ink.set_shader_parameter("party",sheet)

func stand_apart(on:bool):
 if not rows:
  if not on: return
  rows=MultiMeshInstance3D.new()
  rows.multimesh=allies
  rows_ink=ShaderMaterial.new()
  rows_ink.shader=preload("res://stage/crowd_depth.gdshader")
  rows_ink.render_priority=5
  rows_ink.set_shader_parameter("upright",1.0)
  rows.material_override=rows_ink
  rows.sorting_offset=-1000
  rows.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  rows.custom_aabb=AABB(Vector3(-60,-5,-300),Vector3(120,60,400))
  add_child(rows)
 if rows.visible==on and not on: return
 for who in [film,nyx_film]:
  if not on:
   who.quad.material_overlay=null
   continue
  if not who.quad.material_overlay:
   var ink:=ShaderMaterial.new()
   ink.shader=preload("res://stage/film_depth.gdshader")
   ink.render_priority=5
   who.quad.material_overlay=ink
  for what in HERO_SHARED:
   var value:Variant=who.paint.get_shader_parameter(what)
   if value!=null: who.quad.material_overlay.set_shader_parameter(what,value)
 # As long as it comes up the road everybody of hers stands in front of it.
 for paint in gate_paints: paint.render_priority=7 if on else 0
 rows.visible=on
 if not on: return
 for what in SQUAD_SHARED:
  var value:Variant=support.get_shader_parameter(what)
  if value!=null: rows_ink.set_shader_parameter(what,value)

# One camera-facing quad per soldier, textured from the baked sheets.
func soldier_quad(top:float)->ArrayMesh:
 var st:=surface()
 # The shadow comes first, so the soldier stands on it.
 for shade in [1.0,0.0]:
  for corner in [[-.5,0],[.5,0],[-.5,top],[-.5,top],[.5,0],[.5,top]]:
   st.set_uv(Vector2(corner[0]+.5,1.0-corner[1]))
   st.set_uv2(Vector2(shade,corner[0]))
   st.add_vertex(Vector3(corner[0],corner[1],0))
 st.index()
 return st.commit()

# stage_parts.py schedules these alongside preloads. Only stage_held needs
# the original textures once the materials have their mipmapped copies.
static func staged_image(file:String)->Image:
 return load(file).get_image()

func soldier(friendly:bool)->ArrayMesh:
 var image:=staged_image("res://stage/allies.png") if friendly else staged_image("res://stage/raiders.png")
 # The raider atlas has one row. Remove only shared empty space above
 # every pose, leaving a 16-texel gutter for distant mip filtering.
 var trim:=0 if friendly else maxi(0,image.get_used_rect().position.y-16) & ~15
 var mesh:=soldier_quad(1.0-float(trim)/image.get_height())
 image.generate_mipmaps()
 var material:=ShaderMaterial.new()
 material.shader=preload("res://stage/crowd.gdshader")
 material.set_shader_parameter("sheet",ImageTexture.create_from_image(image))
 material.set_shader_parameter("friendly",friendly)
 material.render_priority=2 if friendly else 1
 if friendly:
  support=material
 else: march=material
 mesh.surface_set_material(0,material)
 return mesh

# Enemy IDs survive queue compaction. Their horizontal coordinates never
# change, so a new wave only adds columns for enemies we haven't seen yet.
func sync_swarm(b:Battle):
 var count:=b.threats.size()-b.head
 if count>swarm.instance_count: allocate(swarm,0,count)
 swarm.visible_instance_count=count
 if count==0: return
 var first:=b.first_id
 var end:=first+count
 for id in range(enemy_columns.size(),end):
  enemy_columns.append(Battle.enemy_x(id,true)-270)
 var packed:PackedFloat32Array=buffers[0]
 var cursor:=3
 var gaps:=not b.gone.is_empty()
 var repelled:=first<b.repulse_first+b.repulse_offsets.size()
 for j in count:
  var i:=count-1-j
  var y:=(b.enemy_y(i) if repelled else b.threats[b.head+i])-held_back
  # Keep the same operations as raider_feet and wave_width without per-raider calls.
  var remaining:=maxf(0,NEAR_Y-y)
  var feet:=y+remaining*remaining*(COMPRESSION/RUNWAY)+8
  if y<205: feet-=(115+RUNWAY*COMPRESSION+8-ENTRY_FEET)*(1-smoothstep(115,205,y))
  var offset:=feet-480
  var k:=ZOOM+offset*SLOPE
  packed[cursor]=enemy_columns[first+i]*(lerpf(ENTRY_WIDTH,WAVE_HALF,smoothstep(ENTRY_FEET,OPEN_ROAD,feet)) if feet<OPEN_ROAD else WAVE_HALF)/74
  packed[cursor+8]=offset/(DEPTH_SCALE*k)
  var size:=0.0 if gaps and b.gone.has(first+i) or y<115 else RAIDER_CELL
  packed[cursor+4]=0
  packed[cursor-3]=size*CELL_WIDTH
  packed[cursor+2]=size
  packed[cursor+7]=size
  cursor+=12
 buffers[0]=packed
 swarm.buffer=packed

func boss_target(y:float)->float:
 # Reserve room for the raised cannon, including during a Repulse.
 return approach(y)-66*smoothstep(340,572,y)

const STOMP_TIME:=.72
const BOSS_TOP:=146.0
const BOSS_FAR:=112.0
const BOSS_NEAR:=420.0
var boss_focus:=Vector2.ZERO

func strike_target(pilot:int)->Vector2:
 var torso:=nyx_spine if pilot==Battle.Hero.NYX else spine
 return on_glass(torso.global_position)

func cannon_screen(side:int)->Vector2:
 if thresher.root.visible: return on_glass(thresher.hand(side))
 return on_glass(queen.claw(side) if queen.body.visible else titan.cannon(side))

# What he aims at: how far he turns, how far the visor looks down, and the
# lift and kick of each cannon.
func aim_of(b:Battle)->Dictionary:
 var out:={"yaw":0.0,"bow":0.0,"lift":[0.0,0.0],"kick":[0.0,0.0]}
 if not b.special or b.special_stage!=0: return out
 var cycle=b.special
 var after:=1-smoothstep(0,.5,b.time-b.special_end) if not b.special_on else 1.0
 if after<=0: return out
 var spot:float=(b.stand()-270)*STRAFE
 match cycle.kind:
  "laser":
   var ready:=1.0
   var x:=-13.0
   if cycle.phase==cycle.Phase.WARNING: ready=smoothstep(.1,.6,cycle.warning())
   elif cycle.phase==cycle.Phase.ACTIVE: x=lerpf(-13.0,13.0,cycle.striking())
   else: x=13.0
   if cycle.keen: x=siege.hunt_x(cycle,0.0 if cycle.phase==cycle.Phase.WARNING else cycle.striking() if cycle.phase==cycle.Phase.ACTIVE else 1.0)
   out.yaw=atan2(x,actor_world(270,row).z-boss.position.z)*1.5*ready*after
   out.bow=.42*ready*after
  "twins":
   # Both arms up, each kicking a little as its beam bites.
   for i in 2:
    out.lift[i]=after*(smoothstep(0,.6,cycle.warning()) if cycle.phase==cycle.Phase.WARNING else 1.0)
    if cycle.phase==cycle.Phase.ACTIVE: out.kick[i]=.35*exp(-(b.time-b.special_at)*3)+.05*sin(b.time*40+i)
  "volley":
   out.yaw=atan2(spot,actor_world(270,row).z-boss.position.z)*after
   for i in 2: out.lift[i]=after*(smoothstep(0,.8,cycle.warning()) if cycle.phase==cycle.Phase.WARNING else 1.0)
   for shot in cycle.shots:
    var age:float=(cycle.beat-shot.fired)/60.0
    if age>=0 and age<.5: out.kick[0 if shot.side<0 else 1]=smoothstep(0,.05,age)*(1-smoothstep(.08,.5,age))
 return out

# While she gets up he waits for her: he looks from side to side, breathes and weighs his cannons.
func idle_aim()->Dictionary:
 var u:=waited*TAU
 return {"yaw":.30*sin(u*1.5)*stands,"bow":(.07+.05*sin(u*4))*stands,"lift":[(.16+.10*sin(u*3))*stands,(.16+.10*sin(u*3+1.9))*stands],"kick":[0.0,0.0]}

# Down on one knee while the missiles are up, and back on his feet after.
func kneel(b:Battle)->float:
 if not b.kneeling():
  return 1-smoothstep(0,.45,b.time-b.special_end) if b.special and b.special_stage==0 and b.special.kind=="missiles" and b.time>=b.special_end else 0.0
 var cycle=b.special
 return smoothstep(0,.42,(cycle.warned-cycle.ticks_left)/60.0) if cycle.phase==cycle.Phase.WARNING else 1.0

var boss_reach:=0.0
var boss_row:=0.0
var boss_drive:=[0.0,0.0,0.0,0.0]
func march_boss(b:Battle,age:float):
 # Fade out the stride before contact so both feet brace before firing.
 var walk:=smoothstep(STOMP_TIME,STOMP_TIME+.42,age)*smoothstep(0,24,Battle.LINE-b.boss_motion_y())*(1-stands)
 var phase:=(age-STOMP_TIME)*TAU/1.16
 var sway:=sin(phase)*walk
 var load:=smoothstep(0,.8,1-b.strike_left/b.strike_time) if b.strike_left>0 else smoothstep(0,.8,b.special_wind())
 var elapsed:=b.time-maxf(b.last_strike,b.special_at)
 var release:=1.0-smoothstep(0,.28,elapsed)
 var recoil:=smoothstep(0,.065,elapsed)*(1.0-smoothstep(.065,.34,elapsed))
 # Carry the interrupted windup into the first frame of Repulse.
 var stagger:=0.0
 if b.interrupted_strike>0 and b.boost>0:
  var progress:=1.0-b.boost/Battle.REPULSE_TIME
  load=smoothstep(0,.8,1-b.interrupted_strike/b.strike_time)*(1-smoothstep(0,.78,progress))
  stagger=sin(PI*progress)*(1-progress)
  walk*=smoothstep(.4,1,progress)
 var brace:=maxf(load,release)
 boss_drive=[walk,brace,recoil,stagger]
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

# Draw the boss and his pieces as specks behind the menu for a few frames, so
# phones build those shaders before the fight instead of at his entrance.
var warm_frames:=4
func pose_queen(b:Battle):
 var age:=b.time-b.boss_at
 var rise:=smoothstep(0,1.1,age)
 var anchor:=lerpf(TRENCH_END-3,boss_target(b.boss_visual_y())+24,rise)
 var tall:=clampf(anchor-150,96,300)
 var size:=tall/(BOSS_HEIGHT*pixels(anchor))
 var lane_x:=(b.dive_lane-1)*(ROAD_HALF+BELT_WIDTH*.5)
 # She drifts after the commander, so a dodge never leaves her off screen.
 var perch:=world(270,anchor)+Vector3(cam.position.x*.68,0,0)
 var out:=1.0
 var scream:=0.0
 if b.fierce and not b.go_soon:
  # Two lights and a hum deep in the tunnel. She glides out low over the road,
  # hangs still, shoots up, throws her arms wide and screams.
  age+=between
  var beats:Array=Tunes.STEPS[1]
  var looked:=(age-Tunes.SLOW_FROM)*Tunes.SLOWNESS
  out=.10*smoothstep(0,beats[0],looked)+.52*smoothstep(beats[0]-.25,beats[1]-.35,looked)+.38*smoothstep(beats[1],beats[2],looked)
  var road:=from_gate(anchor,tall,out,.92)
  anchor=road.row
  size=road.size
  var dip:=smoothstep(beats[0]-.2,beats[0]+.5,looked)*(1-smoothstep(beats[1]-.1,beats[2]-.25,looked))
  var leap:=smoothstep(beats[1],beats[2]-.2,looked)*(1-smoothstep(beats[2]+.5,beats[2]+1.6,looked))
  perch=road.at+Vector3(cam.position.x*.68*road.deep+sin(looked*2.3)*.35*size*(1-out),(.55*leap-.30*dip)*size,0)
  scream=smoothstep(beats[2]-.15,beats[2]+.15,looked)*(1-smoothstep(beats[2]+1.25,beats[2]+1.75,looked))
  rise=1.0
  queen.paint.set_shader_parameter("dark",1-road.light)
  loom_on(b,age,perch+Vector3.UP*.35*size,size,out)
 else: queen.paint.set_shader_parameter("dark",0.0)
 queen.strike_at=world(270,690)+Vector3(lane_x,0,0)
 queen.pose(b,perch,size*lerpf(.5,1,rise),lane_x,3.4)
 if scream>0: queen.cry(scream,b.time+between)
 # Her dive takes over half the deck, whatever the row.
 hive.carry(b,size*lerpf(.5,1,rise),func(row:float)->float: return 300.0/(hive.SPAN*pixels(row)))
 boss_reach=.62*size*BOSS_HEIGHT*pixels(anchor)
 boss_row=anchor
 boss_focus=on_glass(queen.focus)

# Each boss leaves in its own way: armor flies apart, the Queen spirals down.
func fell(b:Battle,time:float):
 var last:=Knockout.body_time(time)
 # A fallen boss shudders on the spot until the burst.
 var jolt:=Knockout.shudder(time if time>=0 else b.time-b.cleared_at)
 if b.stage==0:
  breakup(last)
  if last>=0: rattle(jolt)
  return
 var since:=Knockout.body_time(b.time-b.cleared_at)
 breakup(since if since<.9 and b.stage==1 else -1.0)
 if b.stage==1 and since>=0 and since<.9: rattle(jolt)
 if b.stage==1:
  if last>=0:
   queen.fall(last)
   queen.body.position+=Vector3(jolt.x,jolt.y,0)*.25
 else:
  queen.fall(since if since<.95 else -1.0)
  if since>=0 and since<.95: queen.body.position+=Vector3(jolt.x,jolt.y,0)*.25
  if last>=0:
   thresher.fall(last)
   thresher.root.position+=Vector3(jolt.x,jolt.y,0)*.25

const Knockout=preload("res://src/knockout.gd")
func rattle(jolt:Vector2):
 for piece in debris: piece.position+=Vector3(jolt.x,jolt.y,0)*.25

var thresher:RefCounted
const DRUM_HOLD:=88.0

# The drum waits at his feet, then crosses to her row exactly on the strike.
func drum_row(b:Battle)->float:
 var held:=minf(boss_row+DRUM_HOLD,640.0)
 if b.strike_left<=0: return held
 return lerpf(held,731,pow(1-minf(1,b.strike_left/Battle.ROLL_TIME),1.35))

var between:=0.0 # slow motion: how far the next battle tick is on its way
# He walks out of the gate as the soldiers do, only slower (Stephen, December 31).
# Five heavy steps from the dark of the tunnel to his place, then he roars.
const Tunes:=preload("res://src/tunes.gd")
const TUNNEL_ROW:=212.0
const SILL_ROW:=226.0 # nearer than this the road carries him, before it the painted tunnel
const TUNNEL_TALL:=27.0 # on screen, fits the opening
func strides(steps:Array,looked:float)->float:
 # How many steps are done. A foot comes down, the weight settles, on he goes.
 var done:=0.0
 var from:float=steps[0]-.9
 for at in steps:
  var u:=clampf((looked-from)/(at-from),0,1)
  done+=lerpf(u,smoothstep(0,1,u),.6)
  from=at
 return done

# Out of the tunnel to the place `anchor`, where he is `tall` on the screen. out runs
# from 0 to 1. Deep in the tunnel he is lifted onto its painted floor.
func from_gate(anchor:float,tall:float,out:float,narrow:=1.0)->Dictionary:
 var row:=lerpf(TUNNEL_ROW,anchor,out)
 var deep:=maxf(0,SILL_ROW-row)
 var high:=lerpf(TUNNEL_TALL*narrow,tall,pow(out,1.25))
 return {"row":row,"size":high/(BOSS_HEIGHT*pixels(row+deep)),"at":world(270,row+deep)+Vector3(0,deep/pixels(row+deep),0),
  "deep":smoothstep(SILL_ROW,TRENCH_END,row),"light":smoothstep(.22,.55,out),"stoop":1-smoothstep(.38,.70,out)}

# The picture closes in on whoever comes out.
func loom_on(b:Battle,age:float,at:Vector3,size:float,out:float):
 var loom:=loom_at(b,age)
 if loom==0 and looming==0: return
 loom_close=lerpf(.25,.46,out)
 loom_spot=at+Vector3.UP*BOSS_HEIGHT*size*.45
 loom_tall=BOSS_HEIGHT*size
 looming=loom
 aim_lens()

func pose_thresher(b:Battle):
 var age:=b.time-b.boss_at+between
 var rise:=smoothstep(0,.9,age)
 var anchor:=lerpf(TRENCH_END-3,boss_target(b.boss_visual_y())+10,rise)
 var tall:=clampf(anchor-148,96,300)
 var walk:=smoothstep(.6,1.1,age)*smoothstep(0,24,Battle.LINE-b.boss_motion_y())
 var paces:=age
 var steps:Array=Tunes.STEPS[2]
 var out:=1.0 # how far he is on his way out of the gate
 var road:Dictionary
 if b.fierce and not b.go_soon:
  var looked:=(age-Tunes.SLOW_FROM)*Tunes.SLOWNESS
  var done:=strides(steps,looked)
  out=clampf(done/steps.size(),0,1)
  road=from_gate(anchor,tall,out)
  anchor=road.row
  rise=1.0
  # The clip has four steps, a foot lands at an eighth of it.
  paces=(.125+.25*(done-1)+maxf(0,age-Tunes.SLOW_TO)/thresher.CYCLE)*thresher.CYCLE
  if age<Tunes.SLOW_TO: walk=1-.75*smoothstep(steps[-1]+.1,steps[-1]+.7,looked)
  else: walk=lerpf(.25,1.0,smoothstep(0,.4,age-Tunes.SLOW_TO))*smoothstep(0,24,Battle.LINE-b.boss_motion_y())
 var size:float=road.size if road else tall/(BOSS_HEIGHT*pixels(anchor))
 var since:=b.time-b.last_strike
 var wind:=0.0
 var throw:=0.0
 if b.strike_left>0:
  if b.rolling(): throw=sin(PI*clampf((Battle.ROLL_TIME-b.strike_left)/.8,0,1))
  else: wind=smoothstep(.55,1,1-(b.strike_left-Battle.ROLL_TIME)/(b.strike_time-Battle.ROLL_TIME))
 elif b.special_on:
  wind=smoothstep(.2,.9,b.special_wind())
  throw=sin(PI*(1-b.special_blow()))*b.special_blow()
 var stagger:=0.0
 if b.interrupted_strike>0 and b.boost>0: stagger=sin(PI*(1-b.boost/Battle.REPULSE_TIME))
 boss_row=anchor
 # He leans toward her side of the deck, so a dodge keeps him in view.
 var place:Vector3=road.at+Vector3(cam.position.x*.62*road.deep,0,0) if road else world(270,anchor)+Vector3(cam.position.x*.62,0,0)
 var way:Dictionary=yard.path(b,place,actor_world)
 if way.has("throw"): throw=maxf(throw,way.throw)
 if b.works() and b.special_on: wind=0.0
 if way.has("run"): walk=1.0
 walk*=1-stands
 thresher.pose(paces*absf(way.get("run",1.0)),way.get("at",place),size*way.get("size",1.0),rise,walk,wind,throw,stagger)
 if out<1:
  thresher.emerge(road.stoop,road.light)
 else: thresher.emerge(0,1)
 if road and age<Tunes.SLOW_TO+.1:
  # He stands, throws his arms wide and roars.
  var roar:float=(age-Tunes.SLOW_FROM)*Tunes.SLOWNESS-steps[-1]
  thresher.act("open",smoothstep(.15,.75,roar)*(1-smoothstep(1.45,1.95,roar)))
 if way.has("act"): thresher.act(way.act,way.u,way.get("scrape",0.0))
 boss_reach=.62*size*BOSS_HEIGHT*pixels(anchor)
 loom_on(b,age,place,size,out)
 boss_focus=on_glass(thresher.focus())
 var row:=drum_row(b)
 var spin:=row*.06+b.time*(9.0*wind+2.4*walk)
 var gap:float=(b.gap_x-270)*STRAFE
 var half:=Battle.GAP_HALF*STRAFE+.55
 var lift:=0.0
 if since<.42 and b.last_strike>b.boss_at:
  # The last drum rumbles on past the camera.
  row=lerpf(731,1010,since/.42)
  spin=row*.06
  gap=(b.last_gap-270)*STRAFE
 elif since<1.0 and b.last_strike>b.boss_at: lift=-4.6*(1-smoothstep(.42,1.0,since))
 elif b.strike_left<=0: half=0.0
 # Between two throws of the drum he needs both hands and a clear road.
 if b.works() and (b.special_on or not way.is_empty()): lift=-5.5
 thresher.roll(world(270,row),spin,gap,half,lift-5.0*(1-(rise if not road else smoothstep(.95,1.4,age))))

func prewarm():
 if warm_frames<0: return
 warm_frames-=1
 var showing:=warm_frames>=0
 queen.body.visible=showing
 queen.body.position=world(270,600)
 queen.body.scale=Vector3.ONE*.002
 boss.visible=showing
 boss.position=world(270,600)
 boss.scale=Vector3.ONE*.002
 for piece in debris:
  piece.visible=showing
  piece.transform=boss.transform
 if showing: thresher.roll(world(270,600),0,0,0,0)
 else: thresher.hide()
 thresher.drum_node.scale=Vector3.ONE*(.002 if showing else 1.0)
 for thing in [thresher.root,walkers[0].root,runners[0].root,gates[0],wall.root]:
  thing.visible=showing
  thing.position=world(270,600)
  thing.scale=Vector3.ONE*(.002 if showing else 1.0)

# A new battle starts with the plain camera, wherever the last one left it. Its
# clock starts again too, so nothing here may wait for a time of the old one.
var seen_battle:=0
func plain_lens(b:Battle):
 if looming>0 and b.boss<=0:
  looming=0 # he is gone, the picture goes back to its place
  aim_lens()
 if b.get_instance_id()==seen_battle: return
 seen_battle=b.get_instance_id()
 near_him=0
 from_close=0
 left_him=-10.0
 looming=0
 recover=0
 holding=false
 jolt=Vector2.ZERO
 if sword: sword.glance=0
 aim_lens()

func pose_boss(b:Battle):
 plain_lens(b)
 sword.prepare(b)
 if not sword.active(b):
  sword.quad.visible=sword.rehearsing()
  if sword.body and not sword.warming(): sword.body.hide()
  stand_before(false)
  sword.edge.visible=sword.rehearsing()
 # Gate the entrance on elapsed battle time. Nyx can send him back to the
 # trench later, but that must never replay the entrance or its impact.
 queen.body.visible=b.stage==1 and (b.boss>0 or Tunes.looms(b))
 if b.stage==2 and (b.boss>0 or Tunes.looms(b)):
  boss.visible=false
  pose_thresher(b)
  return
 if warm_frames<0: thresher.hide()
 if queen.body.visible:
  boss.visible=false
  pose_queen(b)
  return
 boss.visible=b.boss>0 or b.stage==0 and Tunes.looms(b)
 if not boss.visible:
  # He is gone and the camera with him.
  if near_him>0:
   near_him=0
   from_close=0
   aim_lens()
  prewarm()
  return
 var age:=b.time-b.boss_at
 var entering:=age>=0 and age<STOMP_TIME
 var rise:=smoothstep(0,.54,age) if entering else 1.0
 var advance:=smoothstep(.16,STOMP_TIME,age) if entering else 1.0
 var anchor:=lerpf(TRENCH_END-3,boss_target(b.boss_visual_y())+53,advance)
 # Set the height on screen directly. His horns stay below the health bar
 # while each step toward the squad makes him larger.
 var size:=clampf(anchor-BOSS_TOP,BOSS_FAR,BOSS_NEAR)/(BOSS_HEIGHT*pixels(anchor))
 var settle:=0.0
 if age>=STOMP_TIME and age<STOMP_TIME+.32:
  settle=sin(PI*(age-STOMP_TIME)/.32)
 march_boss(b,age)
 boss.position=world(270,anchor)-Vector3.UP*size*(1.24*(1-rise)+.12*settle)
 boss.rotation=Vector3(.14*(1-rise)+.09*settle,0,sin(b.time*3)*.024)
 var paces:=age
 var lift:=0.0
 var gate:Dictionary
 if b.fierce and not b.go_soon and b.stage==0:
  # He walks out of the gate like the soldiers, plants himself and raises both cannons.
  age+=between
  var steps:Array=Tunes.STEPS[0]
  var looked:=(age-Tunes.SLOW_FROM)*Tunes.SLOWNESS
  var done:=strides(steps,looked)
  var out:=clampf(done/steps.size(),0,1)
  var there:=boss_target(b.boss_visual_y())+53
  gate=from_gate(there,clampf(there-BOSS_TOP,BOSS_FAR,BOSS_NEAR),out)
  anchor=gate.row
  size=gate.size
  rise=1.0
  paces=(.125+.25*(done-1)+maxf(0,age-Tunes.SLOW_TO)/titan.CYCLE)*titan.CYCLE
  boss_drive[0]=(1-.8*smoothstep(steps[-1]+.1,steps[-1]+.7,looked)) if age<Tunes.SLOW_TO else lerpf(.2,1.0,smoothstep(0,.4,age-Tunes.SLOW_TO))*smoothstep(0,24,Battle.LINE-b.boss_motion_y())
  boss_drive[0]*=1-stands
  lift=smoothstep(steps[-1]+.25,steps[-1]+.8,looked)*(1-smoothstep(steps[-1]+1.5,steps[-1]+2.1,looked))
  boss.position=gate.at
  boss.rotation=Vector3(0,0,0)
  loom_on(b,age,gate.at,size,out)
 boss.scale=Vector3.ONE*size
 if sword.active(b):
  # The rest of the bridge keeps asking where he is, so the hidden body moves
  # along with the film.
  sword.step(b)
  anchor=lerpf(anchor,FRONT_ROW,sword.forward)
  size=clampf(anchor-BOSS_TOP,BOSS_FAR,BOSS_NEAR+90*sword.forward)/(BOSS_HEIGHT*pixels(anchor))
  boss.position=world(270,anchor)+Vector3(sword.aside,0,0)
  boss.rotation=Vector3.ZERO
  boss.scale=Vector3.ONE*size
  sword.paint.set_shader_parameter("surge",surge)
  sword.show(b,boss.position,BOSS_HEIGHT*size)
  if sword.there(): boss.visible=false
  stand_before(sword.body!=null and sword.body.visible())
  boss_reach=.62*size*BOSS_HEIGHT*pixels(anchor)
  boss_row=anchor
  boss_focus=on_glass(boss.position+Vector3.UP*size*BOSS_HEIGHT*.60)
  if before:
   boss_focus=on_glass(sword.body.chest())
   # How fast he moves on the glass: a round is aimed at where he will be when it gets there.
   var gone:float=b.time-focus_at
   boss_runs=boss_runs.lerp((boss_focus-focus_was)/gone,.5).limit_length(1400) if gone>.001 and gone<.1 else Vector2.ZERO
   focus_was=boss_focus
   focus_at=b.time
  else: boss_runs=Vector2.ZERO
  land_sword(b)
  var behind:bool=sword.behind_shield(b)
  if b.warded:
   if not spots: spots=Spots.new(self)
   # In and out in real seconds, on the clock of the spots.
   var close:=smoothstep(0,.75,b.sights) if b.aiming() else 0.0
   if b.aiming() and b.cracks>=b.spots().size(): close=1.0 if b.last_round() else 1-smoothstep(.2,b.SIGHTS_OUT,b.sights-b.spot_hit)
   if b.time<left_him: from_close=0.0 # the menu turned the clock back
   if not b.aiming(): close=(1-smoothstep(0,.55,b.time-left_him))*from_close
   else:
    left_him=b.time
    from_close=close
   if close!=near_him or close>0:
    near_him=close
    aim_lens()
    boss_focus=on_glass(boss.position+Vector3.UP*size*BOSS_HEIGHT*.60)
   if behind and b.warding(): boss_focus=on_glass(Spots.on_him(boss.position,BOSS_HEIGHT*size,Vector2(560,560)))
   if before: boss_focus=on_glass(sword.body.chest())
   spots.sync(b,boss.position,BOSS_HEIGHT*size,behind,lamps)
  return
 boss_reach=.62*size*BOSS_HEIGHT*pixels(anchor)
 boss_row=anchor
 titan.pose(paces,boss_drive[0],boss_drive[1],boss_drive[2],boss_drive[3],kneel(b),idle_aim() if stands>0 else aim_of(b) if lift<=0 else {"yaw":0.0,"bow":-.22*lift,"lift":[1.25*lift,1.25*lift],"kick":[0.0,0.0]})
 if gate: titan.emerge(gate.stoop,gate.light)
 # Track the visor until the chest clears the deck.
 boss_focus=on_glass(titan.place_of("Head") if rise<.5 else titan.chest())

const FRONT_ROW:=706.0
# While he is a solid body: he at the back, the fire of his blows before him, and she before both, always.
const BEFORE:=3.4
var before:=false
func stand_before(on:bool):
 siege.nearer=2.5 if on else 0.0
 siege.to_eye=get_viewport().get_camera_3d().global_position if on else Vector3.ZERO
 if on==before: return
 before=on
 for who in [film,nyx_film]: who.paint.set_shader_parameter("nearer",BEFORE if on else 0.0)
func leader()->Vector3: return (hero if hero.visible else alternate).global_position
const Sword:=preload("res://stage/sword.gd")
const Spots:=preload("res://stage/spots.gd")
var spots:Spots
var left_him:=-10.0
var from_close:=0.0
# Which weak spot is under a finger, or -1. The lit one is easy to hit.
func on_shield(u:float,v:float)->Vector2: return on_glass(Spots.on_him(boss.position,BOSS_HEIGHT*boss.scale.x,Vector2(lerpf(430,700,u),lerpf(330,860,v))))
func spot_on_glass(spot:int)->Vector2: return on_glass(Spots.on_him(boss.position,BOSS_HEIGHT*boss.scale.x,Spots.PLACE[spot]))
func spot_at(b:Battle,at:Vector2)->int:
 var open:int=b.open_spot()
 if open<0 or not spots: return -1
 var tall:float=BOSS_HEIGHT*boss.scale.x
 var middle:=on_glass(Spots.on_him(boss.position,tall,Spots.PLACE[open]))
 var rim:=on_glass(Spots.on_him(boss.position,tall,Spots.PLACE[open]+Vector2(Spots.SIZE*846.7,0)))
 return open if at.distance_to(middle)<=maxf(58,rim.x-middle.x+22) else -1
# What his blows do to the road.
var sword_blow:=-10.0
var boss_runs:=Vector2.ZERO
var focus_was:=Vector2.ZERO
var focus_at:=-1.0
var sword_down:=-10.0
func land_sword(b:Battle):
 if b.down_at!=sword_down:
  # His arm goes up in flames as he goes down.
  sword_down=b.down_at
  var size:=boss.scale.x
  for k in 4: siege.burst(boss.position+Vector3((-.62+.12*k)*size,(1.25+.22*(k%2))*size,1.0),b.down_at+k*.07,size*(1.5-.2*k))
 if b.special_at==sword_blow or b.special_at<b.down_at or not b.special: return
 sword_blow=b.special_at
 match b.special.kind:
  "chop":
   if before:
    # The road bursts where the point really goes in.
    var point:Vector3=sword.body.blade_line()[1]
    siege.burst(Vector3(point.x,.2,point.z),b.special_at,3.6)
   for k in 4: siege.scar(actor_world(270+sword.lane/Battle.ACROSS,690+k*34.0),b.special_at+k*.035,3.4-.3*k)
  "charge":
   for k in 3: siege.scar(actor_world(270+sword.lane/Battle.ACROSS+(k-1)*46,735+absf(k-1)*14),b.special_at+k*.04,3.2)
  "sweep":
   # The blade burns a line across the road, just as fast as it goes by.
   for k in 9: siege.scar(actor_world(44+k*56.5,712+10*sin(PI*k/8.0)),b.special_at+b.mows().x+b.mows().y*k/8.0,.75)

# Squad killers, gates and the barricade.
const Stalker=preload("res://stage/stalker.gd")
const Foes=Battle.Foes
var icons:Texture2D=preload("res://stage/power_icons.png")
# Made ahead: asking the graphics card for the coloured ones froze the opening of the gates.
var icons_gray:Texture2D=preload("res://stage/power_icons_gray.png")
var walkers:Array[Stalker]=[]
var runners:Array[Stalker]=[]
var gates:Array[Node3D]=[]
var gate_paints:Array[ShaderMaterial]=[]
var wall:RefCounted

func panel(size:Vector2,paint:ShaderMaterial)->MeshInstance3D:
 var quad:=QuadMesh.new()
 quad.size=size
 var node:=MeshInstance3D.new()
 node.mesh=quad
 paint.shader=preload("res://stage/gate.gdshader")
 node.material_override=paint
 return node

const BURST:=preload("res://stage/puffs_toon.png") # round, for hits in the air and on armour
var BLASTS:Texture2D:
 get: return siege.art
const GATE_HIGH:=9.0
func init_threats():
 for i in 3: walkers.append(Stalker.new(self,preload("res://stage/walker.glb"),"walk",WALKER_TALL))
 for i in 4: runners.append(Stalker.new(self,preload("res://stage/runner.glb"),"run",5.2))
 var widths:=[BELT_WIDTH,ROAD_HALF*2,BELT_WIDTH]
 for i in 3:
  var gate:=Node3D.new()
  add_child(gate)
  var paint:=ShaderMaterial.new()
  # After her and the squad once it reaches them (stand_apart), so that whoever stands
  # behind the glass takes its colour.
  paint.render_priority=0
  var face:=panel(Vector2(widths[i]-.5,GATE_HIGH),paint)
  face.position.y=GATE_HIGH*.5
  gate.add_child(face)
  var filter:=MeshInstance3D.new()
  filter.mesh=face.mesh
  var ink:=ShaderMaterial.new()
  ink.shader=preload("res://stage/gate_filter.gdshader")
  ink.render_priority=6
  filter.material_override=ink
  filter.position=face.position
  filter.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  gate.add_child(filter)
  gate_filters.append(ink)
  gate_panes.append([face,filter])
  var st:=surface()
  for side in [-1,1]:
   var post:=Vector3(side*(widths[i]*.5-.15),GATE_HIGH*.5,0)
   plate(st,post,Vector3(.62,GATE_HIGH+.6,.6),Color("20293e"),.7,0)
   plate(st,post+Vector3.BACK*.34,Vector3(.16,GATE_HIGH*.86,.06),Color.WHITE,.4,0)
  plate(st,Vector3.UP*(GATE_HIGH+.2),Vector3(widths[i],.6,.6),Color("20293e"),.5,0)
  st.index()
  var frame:=MeshInstance3D.new()
  frame.mesh=st.commit()
  gate.add_child(frame)
  gate_frames.append(frame)
  gate.hide()
  gates.append(gate)
  gate_paints.append(paint)
 wall=preload("res://stage/wall.gd").new(self,ROAD_HALF)
 wall.light.set_shader_parameter("paint",preload("res://stage/wall_glass.jpg"))

# Tall enough to stand clear above the horde from the back of the road.
const WALKER_TALL:=14.0
func foe_world(x:float,y:float)->Vector3:
 var feet:=raider_feet(y)
 var spot:=world(270,feet)
 spot.x=(x-270)*wave_width(feet)/74
 return spot

func foe_screen(foe)->Vector2:
 return on_glass(foe_world(foe.x,foe.y)+Vector3.UP*foe_height(foe,false))

# Metres above the road: the middle of the body for a target ring, or the head.
func foe_height(foe,head:bool)->float:
 if troops.plays(troops.dressed): return troops.height(foe,head)
 if foe.kind==Foes.Kind.WALKER: return WALKER_TALL*(1.05 if head else .66)
 return 6.0 if head else 2.9

var lit_foe:=-1
var lit_power:=0.0
var hornets
func hornet_screen(b:Battle,i:int)->Vector2:
 var p:Vector3=hornets.body(b,i)
 return on_glass(actor_world(p.x,p.y)+Vector3.UP*p.z)

func sync_threats(b:Battle):
 var used:=[0,0]
 troops.dress(b.stage,march,wrecks.paint,first_army)
 troops.held_back=held_back
 troops.waited=lingered
 troops.sync(b,func(x:float,y:float)->Vector3: return foe_world(x,y-held_back),func(foe)->Color: return Color(1,.72,.22,.34*lit_power) if foe.id==lit_foe else Color(1,.22,.10,.20+.12*sin(b.time*12)) if foe.id==b.marked else Color(0,0,0,0))
 var bulks:PackedVector4Array=troops.bulks(b,func(x:float,y:float)->Vector3: return foe_world(x,y-held_back),3.0)
 march.set_shader_parameter("bulk_count",bulks.size())
 bulks.resize(4)
 march.set_shader_parameter("bulks",bulks)
 for foe in ([] if troops.plays(b.stage) else b.foes.active):
  var pool:Array[Stalker]=walkers if foe.kind==Foes.Kind.WALKER else runners
  if used[foe.kind]>=pool.size() or foe.y-held_back<115: continue
  var actor:Stalker=pool[used[foe.kind]]
  used[foe.kind]+=1
  actor.root.show()
  var age:float=b.time-foe.born
  actor.root.position=foe_world(foe.x,foe.y-held_back)-Vector3.UP*actor.height*(1-smoothstep(0,.7,age))
  var flash:=clampf(1-(b.time-foe.hit_at)/.1,0,1)*.6
  if foe.kind==Foes.Kind.WALKER:
   var march_on:=1-smoothstep(Foes.HOLD_Y-14,Foes.HOLD_Y,foe.y-held_back)
   var since:float=b.time-(foe.fire_at-Foes.RELOAD*b.tune.pace)
   var kick:=clampf(1-since/.45,0,1) if since>=0 and foe.fire_at-foe.born>4 else 0.0
   # A marked walker burns red. In a lesson it shines gold.
   var shine:=Color(0,0,0,0)
   if foe.id==lit_foe: shine=Color(1,.72,.22,.34*lit_power)
   elif foe.id==b.marked: shine=Color(1,.22,.10,.13+.09*sin(b.time*12))
   actor.pose((age+lingered)/1.25,march_on,flash,shine,kick)
  else:
   # The charge blinks faster as it nears the squad.
   var beat:=pow(.5+.5*sin(age*(9+foe.y*.03)),3)
   actor.pose((age+lingered)/.62,1,flash,Color(1,.25,.05,.55*beat),0)
 for i in range(used[0],walkers.size()): walkers[i].root.hide()
 for i in range(used[1],runners.size()): runners[i].root.hide()
 var showing:=not b.powers.offers.is_empty() and b.since_row()>=Battle.GATE_FROM-GATES_COME
 if showing:
  unfold(b)
  stand_apart(b.gate_progress()>.9)
  for frame in gate_frames: frame.position.y=0
  pane_size(1,0)
  gate_hers=clampi(b.lane,0,2)
 if not showing: roll_on(b)
 for i in 3:
  if not showing: break
  gates[i].visible=true
  gate_paints[i].set_shader_parameter("tint",Battle.Powers.LIST[b.powers.offers[i]].tint if b.can_pay(i) else Color("9599a6"))
  gate_paints[i].set_shader_parameter("clock",b.time)
  gate_glow[i]=lerpf(.42,1,gate_lit[i])*(.34 if not b.can_pay(i) else 1.25 if i==b.lane else .62)
  # The last steps before her it grows thin, or its bright foot swallows her boots.
  gate_paints[i].set_shader_parameter("strength",gate_glow[i]*lerpf(1,.42,smoothstep(.86,1,b.gate_progress())))
  gate_filters[i].set_shader_parameter("tint",gate_paints[i].get_shader_parameter("tint"))
  gate_filters[i].set_shader_parameter("deep",0.0)
  gates_were=b.time
 wall.sync(foe_world(270,Battle.Powers.WALL_Y+6),b.powers.wall/maxf(1,Battle.Powers.WALL_HP*b.powers.count(Battle.Powers.BARRICADE)),wall_hits(b),b.time)

# Where raiders push against the barricade: place, height, force and how far the
# wave of light around each blow has run.
func wall_hits(b:Battle)->PackedVector4Array:
 var hits:=PackedVector4Array()
 if b.powers.wall<=0: return hits
 for i in range(b.head,mini(b.threats.size(),b.head+40)):
  if b.threats[i]<Battle.Powers.WALL_Y-26: break
  var id:int=b.first_id+i-b.head
  if b.gone.has(id): continue
  var spot:=foe_world(b.enemy_x(id,true),Battle.Powers.WALL_Y)
  var beat:=fposmod(b.time*1.7+id*.618,1.0)
  hits.append(Vector4(spot.x,spot.y+1.6+.5*sin(id*2.4),1.0-.5*beat,beat))
  if hits.size()==6: break
 return hits

# They go right through it (Stephen, December 31, 169: "you should see them normally until
# they are passing through and then on the other side the natural light of the color of
# gate they are behind would apply a filter"). The gates do not stop at her: they roll on
# over her and the whole squad and out past the camera. Whoever is behind the glass is
# seen through it, in its colour, row after row.
var gate_glow:=[1.0,1.0,1.0]
var gate_filters:Array[ShaderMaterial]=[]
var gate_frames:Array[MeshInstance3D]=[]
var gate_panes:=[]
var gate_hers:=1 # the one she goes through
# After her gate has let her through its light spreads over the whole width, and the two
# others go out: whoever goes with her stands in one colour, and no edge cuts a soldier.
func pane_size(tall:float,spread:float):
 for i in 3:
  var side:=(i-1)*(ROAD_HALF+BELT_WIDTH*.5)
  var wide:float=ROAD_HALF*2 if i==1 else BELT_WIDTH
  for pane in gate_panes[i]:
   pane.scale=Vector3(lerpf(1,90.0/wide,spread) if i==gate_hers else 1.0,tall,1)
   pane.position=Vector3(-side*spread if i==gate_hers else 0.0,GATE_HIGH*.5*tall,0)
   pane.visible=i==gate_hers or spread<.5
var gates_were:=-10.0 # the last moment they stood before her
const GATES_OUT:=1.8
func roll_on(b:Battle):
 var gone:float=b.time-gates_were
 var on:bool=gone>=0 and gone<GATES_OUT and b.result==""
 var from:float=world(270,742).z
 var z:=from+8.0*gone+6.5*gone*gone
 var near:=cam.global_position.z
 on=on and z<near-.6
 stand_apart(on)
 # Close to the lens it has to be taller, or she looks out over its top edge.
 if on: pane_size(1+2.4*smoothstep(0,.45,gone),smoothstep(.02,.24,gone))
 for i in 3:
  gates[i].visible=on
  if not on: continue
  var side:=i-1
  # The frame lifts off and lets her through, only its coloured light rolls on: no post
  # and no beam ever goes through her or a soldier.
  gate_frames[i].position.y=GATE_HIGH*1.7*smoothstep(0,.30,gone)
  gates[i].transform=Transform3D(Basis(),Vector3(side*(ROAD_HALF+BELT_WIDTH*.5),0,z))
  gate_paints[i].set_shader_parameter("clock",b.time)
  gate_paints[i].set_shader_parameter("strength",gate_glow[i]*lerpf(.42,.14,smoothstep(0,.25,gone))*(1-smoothstep(near-6,near-1,z)))
  gate_filters[i].set_shader_parameter("deep",.72*smoothstep(0,.22,gone)*(1-smoothstep(near-6,near-1,z)))

func gate_row(b:Battle)->float: return lerpf(262,742,pow(b.gate_progress(),1.7))

# The gates of a new round come out of the tunnel (Stephen, December 31: they stood there
# from one picture to the next). The middle one is as wide as the opening, the two others
# hang on it by hinges, folded in behind it. On the road they swing out over the belts,
# then the glass comes on, one after the other, and with it the prices.
const GATES_COME:=1.3 # so long before the choice begins they set out
const GATES_THERE:=.5 # and so long after it they stand as the rules have it
var gate_lit:=[1.0,1.0,1.0]
var gate_seen:=262.0 # the row they are drawn at
func unfold(b:Battle):
 var span:=GATES_COME+GATES_THERE
 var u:=clampf((b.since_row()-Battle.GATE_FROM+GATES_COME)/span,0,1)
 var size:=1.0
 var lift:=0.0
 var open:=1.0
 gate_seen=gate_row(b)
 if u<1:
  var far:float=barrier.DEEP_ROW
  var there:=GATES_THERE/(Battle.GATE_AT-Battle.GATE_FROM)
  var end:=lerpf(262,742,pow(there,1.7))
  var speed:=480*1.7*pow(there,.7)/(Battle.GATE_AT-Battle.GATE_FROM)*span
  gate_seen=far*(2*u*u*u-3*u*u+1)+(end-far)*1.2*(u*u*u-2*u*u+u)+end*(3*u*u-2*u*u*u)+speed*(u*u*u-u*u)
  size=lerpf(.72,1,smoothstep(SILL_ROW,end,gate_seen))
  var sunk:=maxf(0,SILL_ROW-gate_seen)
  lift=sunk/pixels(gate_seen+sunk)
  # A heavy hinge: it gets going slowly and stops without bouncing.
  open=smoothstep(.40,.80,u)
 var at:=world(270,maxf(gate_seen,SILL_ROW))+Vector3.UP*lift
 for i in 3:
  gate_lit[i]=1.0 if u>=1 else smoothstep(0,.09,u-[.86,.77,.90][i])
  var side:=i-1
  var fold:=PI*(1-open)*side
  var hinge:=Vector3(side*ROAD_HALF,0,-.75*(1-open) if side else 0.0)
  var half:=Vector3(side*BELT_WIDTH*.5,0,0)
  var turn:=Basis(Vector3.UP,fold)
  gates[i].transform=Transform3D(turn.scaled(Vector3.ONE*size),at+(hinge+turn*half)*size)

func muzzle(x:float,pilot:int)->Vector2:
 var tip:=nyx_tip if pilot==Battle.Hero.NYX else vega_muzzle
 return on_glass(actor_world(x,row)+tip)

# Everything that blows up: filmed fire that stands on the road, in the light and
# the order of the world.
func blow_up(b:Battle):
 for event in b.foes.blasts:
  var age:float=b.time-event.at
  # His own sword comes first: it stands in the road for a moment, then the fire goes up around it.
  if before and event.kind==0 and b.special and b.special.kind=="chop" and absf(event.at-b.special_at)<.3: age-=.17
  if age<0 or age>1.2: continue
  var turned:=int(event.at*10)%2==1
  # On the road the two kinds take turns, at a boss it is always the round one.
  var low:bool=int(event.at*7)%2==1 and (b.boss<=0 or event.y>b.boss_y+70)
  match event.kind:
   0: siege.blast(actor_world(event.x,event.y),12.5,age,turned,low)
   1: siege.blast(foe_world(event.x,event.y),12.0,age,turned,low)
   2,3: siege.blast(foe_world(event.x,event.y),9.5 if event.kind==2 else 8.0,age,turned,low)
   4,5:
    var lane:=0 if event.x<200 else 2
    var spot:=world(supply_x(lane,event.y),event.y)
    siege.blast(spot,15.0 if event.kind==4 else 23.0,age,turned)
    if event.kind==5: siege.blast(spot+Vector3.UP*3.5,15.0,age-.10,not turned)
 siege.batch.visible_instance_count=siege.used
 siege.node.visible=siege.used>0

var jet:RefCounted
const Surge:=preload("res://stage/surge.gd")
var power:Surge
var no_storm:=false # only in the speed test
# Seconds since a troop milestone, for her little jump. Negative is off.
var hop:=-1.0
# Light of a new power on her and the squad.
var surge:=Color(0,0,0,0)
# Seconds since the last boss fell, for the victory spin. Negative is off.
var runway:RefCounted
var drop
var pod:RefCounted
var row_was:=0.0
var close_up:=0.0
const CLOSE_LOW:=3.3
var cheer:=-1.0
# After CONTINUE the battle waits until she stands and her troops are there and cheer (Stephen, January 1, 191).
# lingered: how long it has waited in all, so that they breathe, run and cheer while its clock stands still.
var lingered:=0.0
# How far behind their places the enemies are drawn while it waits, in units of the road: they march up again at their own
# pace and are exactly where they were when the battle goes on. Nobody runs on the spot, nobody is a statue.
var held_back:=0.0
var rejoiced:=-1.0
const REJOICE:=1.87 # three pumps, the rifle to the shoulder, and he flows into his drawing for the battle; when the battle goes on, everybody aims again
var eager:=false # they run in to cheer: whoever is there already has his arm half up and does not aim first
func rejoice():
 rejoiced=lingered+squad_time
 eager=false
# After a boss, in seconds, for her and for the troops around her.
var proud:=-1.0
var after:=0
func get_ready(who:int): (film if who==0 else nyx_film).get_ready()
const RIG_PACE:=.049
var posed_at:=-10.0
var posed_for:=-1
func sync(b:Battle,x:float,formation):
 # Sample simulation time so pausing and opening Comment freeze every pose.
 var t:=float(b.time)
 var rig:=feet if b.hero==Battle.Hero.VEGA else nyx_feet
 row=formation.row
 hero.position=actor_world(x,row)
 alternate.position=hero.position
 var beaten:bool=b.hushed() or b.result!="" or b.stage>0 and b.time-b.cleared_at<1
 var kick:=0.0 if beaten else pow(maxf(0,b.flash/Battle.FLASH_TIME),2)
 # The hidden skeleton only steers the soft shadow under her, so it need not
 # move on every frame.
 if absf(t-posed_at)>=RIG_PACE or posed_for!=b.hero:
  posed_at=t
  posed_for=b.hero
  rig.pose(formation,t,kick,lean)
 march.set_shader_parameter("newest",b.first_id+b.threats.size()-b.head-1)
 if alive: wake_world()
 if alive and woken>WORLD.size(): breathe(t+idle)
 else: surf.set_shader_parameter("clock",t)
 march.set_shader_parameter("clock",t+lingered)
 support.set_shader_parameter("clock",t+lingered)
 support.set_shader_parameter("recoil",kick)
 var joy:=t+lingered-rejoiced if rejoiced>=0 else 0.0 if eager else -1.0
 # The cheer after a boss goes first, for as long as it lasts. (proud runs on through the whole next wave.)
 var still_proud:bool=proud>=0 and (after==2 or proud<GLEE)
 if joy>=REJOICE or still_proud:
  rejoiced=-1.0
  eager=false
  joy=-1.0
 cheering=getting_up or still_proud or joy>=0
 bind_party(cheering or (warming_rise and party_bound))
 support.set_shader_parameter("glee",proud if still_proud else joy)
 support.set_shader_parameter("glee_end",1e6 if after==2 else REJOICE if joy>=0 else GLEE)
 support.set_shader_parameter("surge",surge)
 support.set_shader_parameter("lead",Vector2(hero.position.x,3.4 if b.hero==Battle.Hero.NYX else 0.0))
 var climbing:=clampf(absf(row-row_was)*.6,0,1)
 row_was=row
 for each in [film,nyx_film]:
  each.bare=b.bare()
  each.entrance=b.prologue if b.entering() else -1.0
  each.walk_in=b.WALK_IN
  each.proud=proud
  each.after=after
  each.stride=climbing
 # The camera comes in for her pose and goes back when she is yours.
 var pose_for:float=b.prologue-b.WALK_IN if b.entering() else -1.0
 var want:=smoothstep(-.35,.30,pose_for)*(1-smoothstep(b.POSE_TIME-.45,b.POSE_TIME,pose_for)) if b.entering() else 0.0
 if want!=close_up:
  close_up=want
  aim_lens()
 runway.sync(b,self)
 pod.sync(b,self,hero.position+Vector3.UP*2.9)
 drop.sync(b,actor_world(Battle.WEAPON_SPOT.x,Battle.WEAPON_SPOT.y),hero.position+Vector3.UP*3.2)
 var hers:=surge
 film.paint.set_shader_parameter("surge",hers)
 film.paint.set_shader_parameter("ward",ward)
 nyx_film.paint.set_shader_parameter("ward",ward)
 film.hop=hop
 nyx_film.paint.set_shader_parameter("surge",hers)
 nyx_film.hop=hop
 film.rising=getting_up
 film.risen=risen
 nyx_film.rising=getting_up
 nyx_film.risen=risen
 if b.hero==Battle.Hero.VEGA:
  film.pose(t+lingered+maxf(0,cheer if b.result!="" else 0.0),formation.effort,lean,kick,cheer,fallen_for,hurt_for)
  vega_muzzle=film.tip
  if film.bare: retry_sheet=film.bare_sheet
 else:
  nyx_film.pose(t+lingered+maxf(0,cheer if b.result!="" else 0.0),formation.effort,lean,kick,cheer,fallen_for,hurt_for)
  nyx_tip=nyx_film.tip
  if nyx_film.bare: retry_sheet=nyx_film.bare_sheet
 # No defeat: she blinks while nothing can touch her.
 for each in [film,nyx_film]:
  each.quad.visible=not b.shielded or b.spared_until>=b.time or fposmod(t*7,1)<.62
  each.cast_on()
 sync_threats(b)
 light_fort(b)
 # The battle stands still while she gets up, he does not: he breathes, looks and sways. His clock swings out and comes back
 # to the same place, so nothing jumps when the battle goes on.
 var real:float=b.time
 if getting_up and b.boss>0: b.time+=1.6*(.5-.5*cos(TAU*clampf(waited,0,1)))
 stands=smoothstep(0,.07,waited)*(1-smoothstep(.93,1,waited)) if getting_up else 0.0
 pose_boss(b)
 b.time=real
 shade_boss(b)
 siege.lights_clock(b.time)
 hornets.sync(b,actor_world,siege)
 if titan: siege.sync(b,actor_world,titan,boss.scale.x)
 barrier.burn(siege,b.time)
 blow_up(b)
 jet.sync(b,self,muzzle_world(hero.position.x/STRAFE+270,b.hero))
 siege.blasting=maxi(0,siege.blasting-1)
 interlock(jet.burning() or siege.blasting>0)
 if thresher: thresher.burn(siege,b.time)
 coins.sync(b,self,hero.position+Vector3.UP*3.1)
 if power: power.sync(b,self,her_muzzle(b))
 if power and no_storm:
  for layer in [power.behind,power.before,power.floor_marks]: layer.visible_instance_count=0
 lamps.sync(b,self,her_muzzle(b))
 measure_pace(b.time)
 brass.tick(b.time)
 siege.light_up([march,support]+([clear_ink] if clear_ink else [])+[film.paint,nyx_film.paint,goods_paint,barrier.paint]+barrier.steel+([thresher.paint] if thresher else [])+coins.inks()+brass.inks+troops.inks+hornets.inks()+(sword.inks() if sword else []))
 brace_squad(b,t)
 var hole:=world(270,b.WELL_ROW)
 march.set_shader_parameter("well",Vector4(hole.x,5.2,hole.z,preload("res://src/well.gd").opening(b)))
 march.set_shader_parameter("weak",1-smoothstep(b.WEAK_TIME-.6,b.WEAK_TIME,b.time-b.blast_at) if b.weak() else 0.0)
 wrecks.scan(b,buffers[0],world(270,LAST_ROW).z)
 # The battle clock stops when she falls. The wreckage still settles.
 if fallen_for>0 and not getting_up: wrecks.paint.set_shader_parameter("clock",t+fallen_for)
 sync_swarm(b)
 var drain:=0.0
 if b.full(): drain=t-formation.belt_stop if formation.belt_stop>=0 else INF
 show_goods=b.fierce
 find_target(b)
 scroll_supplies(t,drain,b.belt)
 sync_allies(b,formation,t)
 joiners.sync(t,ally_place)
 mark_dangers(b)
 # In a boss fight the floor says it plainly: green is safe, red is not.
 var marks:=[]
 if b.fierce and b.boss>0 and b.result=="": marks=siege.covers+danger.covers
 var near_left:Vector3=actor_world(formation.MIN_X,formation.ROW_TOP)
 var far_right:Vector3=actor_world(formation.MAX_X,formation.ROW_LOW)
 var top:=near_left.z-1.0
 # Where whole lanes are struck, the free lane is painted as far up the road.
 for zone in marks:
  if zone[2] and zone[1].y>8: top=minf(top,zone[0].z-zone[1].y)
 danger.shelter(marks,Rect2(near_left.x-1.2,top,far_right.x-near_left.x+2.4,far_right.z+1.4-top),b.time,siege.paths if marks.size()>0 else [])
 lit=lanes[b.aim_lane()]
 for lane in lanes: lane.visible=lane==lit
 hero.visible=b.hero==0
 alternate.visible=not hero.visible
 marker.position=hero.position+Vector3.UP*.042
 var ringed:bool=fallen_for<.4 and not getting_up
 if ringed and not marker.visible: ringed_at=t+lingered
 marker.visible=ringed
 marker.scale=Vector3.ONE*smoothstep(-.05,.25,t+lingered-ringed_at) # it opens, it is not there all at once
 # Each commander stands in a ring of her own colour.
 marker.mesh.material.albedo_color=Color("b98cff") if b.hero==Battle.Hero.NYX else Color("ffba45")

# Distances for the facade are specified in projected pixels at its base.
# The war fortress they come out of. Its opening is as wide as the road.
# The cliffs beside it run out into the sea (Stephen, December 31, 166: "Yes, build it like
# this"). The fortress keeps its size and place: it takes up this much of the painting.
const FORT_SHARE:=Vector2(.642906,.692606)
const FORT_TALL:=640.0/1493
const FORT_SILL:=.140504+.9345*FORT_SHARE.y # how far down the painting its threshold lies
const FORT_MOUTH:=.2425*FORT_SHARE.x # share of the painting that is the opening
var fortress:=ShaderMaterial.new()
var fort_half:=1.0 # half as wide as its opening, in metres
func fort():
 var u:=1.0/(SCALE*(ZOOM-255*SLOPE))
 var wide:=half_width(225)*2*u*1.06/FORT_MOUTH
 fort_half=wide*FORT_MOUTH*.5
 var quad:=QuadMesh.new()
 quad.size=Vector2(wide,wide*FORT_TALL)
 fortress.shader=preload("res://stage/fortress.gdshader")
 fortress.set_shader_parameter("paint",preload("res://stage/gate.png"))
 fortress.render_priority=-1
 quad.material=fortress
 var node:=place(quad,world(270,225)+Vector3(0,wide*FORT_TALL*(FORT_SILL-.5),0))
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# It lights up when a runner sets out or a boss is about to come.
func light_fort(b:Battle):
 var alarm:=smoothstep(0,1.5,b.boss_countdown()) if b.boss<=0 else 1-smoothstep(1.5,3.5,b.time-b.boss_at)
 for foe in b.foes.active:
  if foe.kind==Battle.Foes.Kind.RUNNER: alarm=maxf(alarm,1-smoothstep(1.1,1.9,b.time-foe.born))
 fortress.set_shader_parameter("clock",fposmod(b.time,600.0))
 var fire:Vector2=barrier.fire(b.obstacle,b.time)
 fortress.set_shader_parameter("furnace",Vector2(fire.x/fort_half,fire.y))
 fortress.set_shader_parameter("alarm",clampf(maxf(maxf(alarm,fire.y*.6),.7*barrier.inside if b.obstacle.active(b.time) and not b.obstacle.train else 0.0),0,1))

func beam(st:SurfaceTool,x:float,y:float,x2:float,y2:float,w:float,h:float,c:Color):
 var a:=world(x,y)
 var b:=world(x2,y2)
 var up:=Vector3.UP*h
 var r:=Vector3.RIGHT*w
 for face in [[a-r,b-r,b-r+up,a-r+up,c.darkened(.45)],[a+r,a+r+up,b+r+up,b+r,c.darkened(.22)],[a-r+up,b-r+up,b+r+up,a+r+up,c],[b-r,b+r,b+r+up,b-r+up,c.darkened(.32)]]:
  st.set_normal(Vector3.UP)
  st.set_color(face[4])
  for i in [0,1,2,0,2,3,2,1,0,3,2,0]:
   st.set_uv(Vector2.ZERO)
   st.add_vertex(face[i])
