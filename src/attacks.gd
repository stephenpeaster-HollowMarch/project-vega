extends MultiMeshInstance2D

# Draws the bosses' new attacks: missiles, beams, fire, blades, acid, drones
# and magnet rings. All of them share one mesh, one shader and one draw call.
const MOST:=40
enum Shape { GLOW, MISSILE, BEAM, SAW, SLASH, FLAMES, JET, ACID, DRONE, RING, BLAST, SMOKE, BOLT }
var batch:=MultiMesh.new()
var paint:=ShaderMaterial.new()
var used:=0
# Where the last blow landed, so its fire can burn out after the zones close.
var scars:=[]
var seen:=-10.0

func _init():
 show_behind_parent=true
 var points:=PackedVector2Array()
 var uvs:=PackedVector2Array()
 for uv in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]:
  points.append(uv)
  uvs.append(uv*.5+Vector2.ONE*.5)
 var arrays:=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=points
 arrays[Mesh.ARRAY_TEX_UV]=uvs
 var quad:=ArrayMesh.new()
 quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 batch.transform_format=MultiMesh.TRANSFORM_2D
 batch.use_colors=true
 batch.use_custom_data=true
 batch.mesh=quad
 batch.instance_count=MOST
 batch.visible_instance_count=0
 multimesh=batch
 paint.shader=preload("res://src/attacks.gdshader")
 material=paint

func _ready(): RenderingServer.canvas_item_set_custom_rect(get_canvas_item(),true,Rect2(-2000,-2000,5000,6000))

# along: half the length as a vector. across: half the width.
func put(shape:int,at:Vector2,along:Vector2,across:float,progress:float,seed_id:float,tint:Color):
 if used>=MOST or tint.a<=.01: return
 batch.set_instance_transform_2d(used,Transform2D(along,along.orthogonal().normalized()*-across,at))
 batch.set_instance_color(used,tint)
 batch.set_instance_custom_data(used,Color(shape,progress,seed_id,0))
 used+=1

const FIRE:=Color("ff7a1e")
const RED:=Color("ff2a2a")
const GREEN:=Color("7dff2e")
const VIOLET:=Color("a06bff")

func show_for(b,scene,playing:bool):
 used=0
 if playing and b.boss>0 and b.special and b.special_stage==b.stage:
  var spot:=func(x:float,y:float)->Vector2: return scene.cam.unproject_position(scene.actor_world(x,y))
  # The Dreadnought's set is painted in the stage, by siege.gd.
  if b.special_on and b.special.serial>0 and b.stage!=0: call(b.special.kind,b,scene,spot,b.special.warning() if b.special.phase==0 else -1.0,b.special.striking(),b.time-b.special_at)
 if b.time<seen or not playing: scars.clear()
 seen=b.time
 # Fires that are still burning out.
 for scar in scars:
  var age:float=b.time-scar[0]
  if age<0 or age>.62: continue
  put(Shape.BLAST,scar[1]-Vector2(0,scar[2]*.35),Vector2(scar[2],0),scar[2],age/.62,scar[3],scar[4])
  if age>.1: put(Shape.SMOKE,scar[1]-Vector2(0,scar[2]*(.5+age)),Vector2(scar[2]*.9,0),scar[2]*.9,age/.62,scar[3],Color(.25,.22,.24,.5*(1-age/.62)))
 while not scars.is_empty() and b.time-scars[0][0]>.7: scars.pop_front()
 batch.visible_instance_count=used
 visible=used>0
 paint.set_shader_parameter("clock",b.time)

func scar(at:float,spot:Vector2,size:float,tint:Color):
 if scars.size()<14: scars.append([at,spot,size,fposmod(spot.x*.137+at,1.0),tint])

var marked:=-1.0
func once(b)->bool:
 # True on the first frame of a blow.
 if marked==b.special_at: return false
 marked=b.special_at
 return true

func missiles(b,scene,spot:Callable,warn:float,strike:float,age:float):
 var home:Vector2=scene.boss_focus
 var reach:float=scene.boss_reach
 for i in b.special.zones.size():
  var zone:Dictionary=b.special.zones[i]
  var land:Vector2=spot.call(zone.center.x,zone.center.y)
  if warn>=0:
   var go:=clampf(warn*2.3-.10*i,0,1)
   if go>0 and go<1:
    # Up out of the shoulders in a fan.
    var side:=-1.0 if i%2==0 else 1.0
    var from:=home+Vector2(side*reach*.45,-reach*.5)
    var bend:=from+Vector2(side*(60+26*i),-150)
    var top:=Vector2(land.x,-120)
    path(from,bend,top,go,15,i)
   var down:=clampf((warn-.66-.012*i)/.32,0,1)
   if down>0: path(Vector2(land.x+40,-160),Vector2(land.x+14,land.y*.45),land,down*down,22,i)
 if warn<0 and once(b):
  for zone in b.special.zones: scar(b.special_at,spot.call(zone.center.x,zone.center.y),74,FIRE)

func path(from:Vector2,bend:Vector2,to:Vector2,t:float,size:float,id:int):
 var at:=from.lerp(bend,t).lerp(bend.lerp(to,t),t)
 var ahead:=minf(1,t+.02)
 var next:=from.lerp(bend,ahead).lerp(bend.lerp(to,ahead),ahead)
 var way:=(next-at).normalized() if next!=at else (to-bend).normalized()
 put(Shape.SMOKE,at-way*size*3.4,way*size*3.2,size*.9,.3,id*.37,Color(.95,.92,.9,.55))
 put(Shape.MISSILE,at-way*size*.6,way*size*2.0,size*.62,t,id*.21,Color.WHITE)

func laser(b,scene,spot:Callable,warn:float,strike:float,age:float):
 var eye:Vector2=scene.boss_focus
 if warn>=0:
  # The eye charges, and a thin line shows where it starts.
  var r:Rect2=b.special.zones[0].rect
  var start:Vector2=spot.call(b.special.LEFT,r.get_center().y)
  put(Shape.GLOW,eye,Vector2(30+70*warn,0),30+70*warn,warn,0,Color(RED,.5+.5*warn))
  put(Shape.BEAM,(eye+start)*.5,(start-eye)*.5,5,warn,.3,Color(RED,.35+.3*sin(b.time*30)))
  return
 var zone:Rect2=b.special.zones[0].rect
 var hit:Vector2=spot.call(zone.get_center().x,zone.get_center().y)
 var from:Vector2=spot.call(b.special.LEFT-10,zone.get_center().y)
 # The road burns where it has been.
 if hit.x-from.x>20: put(Shape.FLAMES,(from+hit)*.5-Vector2(0,24),Vector2((hit.x-from.x)*.5,0),30,strike,.4,Color(FIRE,.9))
 put(Shape.BEAM,(eye+hit)*.5,(hit-eye)*.5,26,strike,.7,RED)
 put(Shape.GLOW,eye,Vector2(90,0),90,0,0,Color(RED,.9))
 put(Shape.BLAST,hit-Vector2(0,20),Vector2(78,0),78,.18+.10*fposmod(b.time*9,1),fposmod(b.time*3,1),FIRE)

func wave(b,spot:Callable,strike:float,tint:Color,tall:float):
 for zone in b.special.zones:
  if not zone.has("rect"): continue
  # It rolls from the boss's feet to the bottom of the screen.
  var row:=lerpf(500,850,strike)
  var a:Vector2=spot.call(zone.rect.position.x-14,row)
  var c:Vector2=spot.call(zone.rect.end.x+14,row)
  var high:=tall*lerpf(.55,1.25,strike)
  put(Shape.FLAMES,(a+c)*.5-Vector2(0,high*.8),Vector2((c.x-a.x)*.5,0),high,strike,zone.rect.position.x*.01,tint)

func pound(b,scene,spot:Callable,warn:float,strike:float,age:float):
 var feet:Vector2=scene.cam.unproject_position(scene.world(270,scene.boss_row))
 if warn>=0:
  put(Shape.RING,feet,Vector2(60+140*fposmod(warn*3,1),0),(60+140*fposmod(warn*3,1))*.34,0,0,Color(RED,.7*warn))
  return
 if once(b): scar(b.special_at,feet,120,FIRE)
 wave(b,spot,strike,RED,96)

func scythe(b,scene,spot:Callable,warn:float,strike:float,age:float):
 if warn>=0:
  for side in [-1,1]: put(Shape.GLOW,scene.cannon_screen(side),Vector2(40+34*warn,0),40+34*warn,0,0,Color(GREEN,.8*warn))
  return
 var r:Rect2=b.special.zones[0].rect
 var middle:Vector2=spot.call(270,r.get_center().y)
 for side in [-1,1]:
  put(Shape.SLASH,middle-Vector2(0,34),Vector2(side*330,0),104,clampf(strike*1.25-(.18 if side>0 else 0.0),0,1),side*.5+.5,GREEN)

func acid(b,scene,spot:Callable,warn:float,strike:float,age:float):
 for i in b.special.zones.size():
  var zone:Dictionary=b.special.zones[i]
  var land:Vector2=spot.call(zone.center.x,zone.center.y)
  var wide:float=zone.radius*1.06*scene.STRAFE*scene.pixels(zone.center.y)
  if warn>=0:
   var go:=clampf(warn*1.5-.34-.08*i,0,1)
   if go<=0: put(Shape.GLOW,scene.boss_focus,Vector2(50*warn+14,0),50*warn+14,0,0,Color(GREEN,.6))
   elif go<1:
    var from:Vector2=scene.boss_focus
    var at:=from.lerp(land,go)-Vector2(0,sin(go*PI)*90)
    put(Shape.ACID,at,Vector2(22,0),26,.5,i*.3,GREEN)
  else:
   var grow:=smoothstep(0,.16,age)*(1-.35*smoothstep(.85,1.0,strike))
   put(Shape.ACID,land,Vector2(wide*grow,0),wide*grow*.42,strike,i*.31,GREEN)
   put(Shape.SMOKE,land-Vector2(0,40+18*sin(b.time*2+i)),Vector2(wide*.5,0),48,fposmod(b.time*.5+i*.3,1),i*.4,Color(.55,1,.3,.28))

func drones(b,scene,spot:Callable,warn:float,strike:float,age:float):
 for zone in b.special.zones:
  var land:Vector2=spot.call(zone.center.x,zone.center.y)
  var id:float=zone.center.x*.01
  if warn>=0:
   # They hover over the marks, then drop in the last moment.
   var out:=smoothstep(0,.35,warn)
   var dive:=smoothstep(.86,1.0,warn)
   var hang:=Vector2(land.x,330)+Vector2(14*sin(b.time*5+id*9),10*sin(b.time*7+id*5))
   var at:=Vector2(scene.boss_focus).lerp(hang,out).lerp(land-Vector2(0,40),dive*dive)
   var size:=lerpf(20,58,out)
   put(Shape.DRONE,at,Vector2(size,0),size,b.time,id,Color.WHITE)
 if warn<0 and once(b):
  for zone in b.special.zones: scar(b.special_at,spot.call(zone.center.x,zone.center.y),66,GREEN)
 var down:float=b.time-b.drone_down
 if down>=0 and down<.4:
  var from:Vector2=spot.call(b.stand(),b.stand_y)
  put(Shape.BLAST,Vector2(from.x,330),Vector2(60,0),60,down/.4,.3,GREEN)

func saws(b,scene,spot:Callable,warn:float,strike:float,age:float):
 for side in [-1,1]:
  var x:float=270.0+side*131
  var at:Vector2
  var size:float
  if warn>=0:
   var hand:Vector2=scene.cannon_screen(side)
   at=hand.lerp(spot.call(x,470)-Vector2(0,40),smoothstep(.7,1,warn))
   size=lerpf(20,46,warn)
  else:
   var row:=lerpf(470,880,strike)
   size=lerpf(46,104,strike)
   at=spot.call(x,row)-Vector2(0,size*.86)
   put(Shape.FLAMES,at+Vector2(0,size*.80),Vector2(size*.9,0),size*.34,strike,side*.3+.5,Color(FIRE,.95))
  put(Shape.SAW,at,Vector2(size*.62,0),size,b.time,side*.25+.5,Color("ffb02e"))

func magnet(b,scene,spot:Callable,warn:float,strike:float,age:float):
 var core:Vector2=scene.cannon_screen(1)
 var power:=warn if warn>=0 else 1.0
 put(Shape.GLOW,core,Vector2(50+60*power,0),50+60*power,0,0,Color(VIOLET,.9*power))
 for k in 4:
  var f:=1-fposmod(b.time*(.9 if warn>=0 else 1.7)+k*.25,1)
  put(Shape.RING,core.lerp(Vector2(270,690),f*.8),Vector2(40+330*f,0),(40+330*f)*.46,0,0,Color(VIOLET,power*(1-f)*.9))
 for k in (5 if warn<0 else 2):
  var to:=Vector2(70+100*k+30*sin(b.time*3+k),690+50*sin(b.time*4+k*2))
  put(Shape.BOLT,(core+to)*.5,(to-core)*.5,34,floorf(b.time*18),k*.17,Color(VIOLET,power))

func furnace(b,scene,spot:Callable,warn:float,strike:float,age:float):
 var chest:Vector2=scene.boss_focus
 var side:=signf(270.0-b.special.gap_x)
 var end:Vector2=spot.call(270+side*110,860)
 if warn>=0:
  put(Shape.GLOW,chest,Vector2(40+90*warn,0),40+90*warn,0,0,Color(FIRE,warn))
  return
 var reach:=smoothstep(0,.18,age)
 var tip:=chest.lerp(end,reach)
 var wide:float=scene.cam.unproject_position(scene.actor_world(270,790)).distance_to(scene.cam.unproject_position(scene.actor_world(270+side*175,790)))
 put(Shape.JET,(chest+tip)*.5,(tip-chest)*.5,wide*reach,strike,.2,FIRE)
 put(Shape.GLOW,chest,Vector2(120,0),120,0,0,Color(FIRE,.9))

