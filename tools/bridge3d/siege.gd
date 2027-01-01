extends RefCounted

# Draws the Dreadnought's artillery in one batch. Everything follows battle
# time, so a paused or replayed tick always shows the same picture.
const Battle=preload("res://src/battle.gd")
const MOST:=360
const SHEET:=2048.0
const MISSILE:=Rect2(2,1540,144,397)
const POD:=Rect2(152,1540,294,385)
const CRATER:=Rect2(452,1540,472,262)
const PUFF:=Rect2(930,1540,340,317)
const TILT:=.2443461
const UP:=Vector3(0,.970296,-.241922) # up the picture plane
const LENS:=Vector3(0,.241922,.970296) # toward the camera
const RED:=Color(1.0,.13,.10)
const FALL:=.62 # seconds a missile takes to come down
const BURN:=1.25 # seconds a blast takes to burn out
const SCAR:=3.2 # seconds a crater stays
# How long each of the twenty painted blast frames is held.
const PACE:=[.012,.012,.016,.02,.025,.04,.05,.05,.05,.05,.06,.06,.07,.08,.09,.09,.10,.10,.12,.12]
# Explosions drawn like the rest of the game (tools/art/toon_fire.py).
# His pick, December 31: the round burst, mixed with a wide ground blast. The
# ground blast has a flat foot, so it only ever stands on the road, never on a
# boss or in the air.
# Beams in ink and flat colour. Off until Stephen has seen them.
static var cel:=false
static var plasma:=true # his laser like his sword (133): Stephen's yes January 1, 10:41 AM
# Drawn smoke and dust. Off until he has said yes.
static var smoke:=false
var art:Texture2D=preload("res://stage/siege.png")
var batch:=MultiMesh.new()
var paint:=ShaderMaterial.new()
var node:=MultiMeshInstance3D.new()
var used:=0
# Rings and shadows lie on the road under everyone. Troops in the way turn
# see-through instead.
const RINGS:=96
var rings:=MultiMesh.new()
var ring_node:=MultiMeshInstance3D.new()
var ringed:=0
var scars:=[]
var seen:=-10.0
var noted:=-10.0

func _init(parent:Node3D):
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for uv in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
  st.set_uv(uv)
  st.add_vertex(Vector3(uv.x-.5,.5-uv.y,0))
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_colors=true
 batch.use_custom_data=true
 batch.mesh=st.commit()
 batch.instance_count=MOST
 batch.visible_instance_count=0
 paint.shader=preload("res://stage/siege.gdshader")
 paint.set_shader_parameter("sheet",art)
 paint.set_shader_parameter("low",preload("res://stage/siege_low.png"))
 paint.set_shader_parameter("cel",1.0 if cel else 0.0)
 paint.set_shader_parameter("plasma",1.0 if plasma else 0.0)
 if cel: paint.set_shader_parameter("power",load("res://stage/power.png"))
 paint.render_priority=2
 node.multimesh=batch
 node.material_override=paint
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.custom_aabb=AABB(Vector3(-60,-5,-120),Vector3(120,80,180))
 parent.add_child(node)
 rings.transform_format=MultiMesh.TRANSFORM_3D
 rings.use_colors=true
 rings.use_custom_data=true
 rings.mesh=batch.mesh
 rings.instance_count=RINGS
 rings.visible_instance_count=0
 var ink:=ShaderMaterial.new()
 ink.shader=paint.shader
 ink.set_shader_parameter("sheet",art)
 ink.set_shader_parameter("cel",1.0 if cel else 0.0)
 ink.set_shader_parameter("plasma",1.0 if plasma else 0.0)
 ring_ink=ink
 ink.render_priority=-1
 ring_node.multimesh=rings
 ring_node.material_override=ink
 ring_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ring_node.custom_aabb=node.custom_aabb
 parent.add_child(ring_node)

# Every mark on the road this frame: middle, half size, is it a strip, how
# solid it is. Troops standing in one turn see-through.
var covers:=[]
# Shells on their way: middle, half width, seconds since the mark appeared.
var threats:=[]
func cover(at:Vector3,half:Vector2,strip:bool,strength:float): covers.append([at,half,strip,strength])

# The marks flash, slowly at first and faster as the blow comes closer, but
# never more than three times a second.
static func beat(gone:float,total:float)->float:
 if gone<=0: return 1.0
 var turns:=1.3*gone+.8*gone*gone/maxf(total,.1)
 return .5+.5*cos(TAU*turns)

func mark(at:Vector3,wide:float,deep:float,cut:Color,tint:Color):
 if ringed>=RINGS or tint.a<=.01: return
 rings.set_instance_transform(ringed,Transform3D(Basis(Vector3(wide,0,0),Vector3(0,0,-deep),Vector3.UP),Vector3(at.x,.24,at.z)))
 rings.set_instance_color(ringed,tint)
 rings.set_instance_custom_data(ringed,cut)
 ringed+=1

func place(basis:Basis,at:Vector3,cut:Color,tint:Color):
 if used>=MOST or tint.a<=.01: return
 batch.set_instance_transform(used,Transform3D(basis,at))
 batch.set_instance_color(used,tint)
 batch.set_instance_custom_data(used,cut)
 used+=1

static func picture(r:Rect2)->Color: return Color(r.position.x/SHEET,r.position.y/SHEET,r.size.x/SHEET,r.size.y/SHEET)

# Flat on the road.
func lay(at:Vector3,wide:float,deep:float,cut:Color,tint:Color,lift:=.06):
 place(Basis(Vector3(wide,0,0),Vector3(0,0,-deep),Vector3.UP),Vector3(at.x,lift,at.z),cut,tint)

# Facing the lens, turned by angle in the picture plane.
func stand(at:Vector3,wide:float,tall:float,angle:float,cut:Color,tint:Color):
 var right:=Vector3.RIGHT*cos(angle)+UP*sin(angle)
 var up:=UP*cos(angle)-Vector3.RIGHT*sin(angle)
 place(Basis(right*wide,up*tall,LENS),at,cut,tint)

# way: where the nose points. long: its length in metres.
func missile(at:Vector3,way:Vector3,long:float,clock:float,id:float):
 var flat:=Vector2(way.x,way.dot(UP)).normalized()
 var angle:=flat.angle()+PI/2
 var back:=-(Vector3.RIGHT*flat.x+UP*flat.y)
 stand(at+back*long*.78,long*.46,long*.95,angle,Color(-1,2,clock,id),Color.WHITE)
 stand(at,long*MISSILE.size.x/MISSILE.size.y,long,angle,picture(MISSILE),Color.WHITE)

func puff(at:Vector3,wide:float,age:float,seed_id:float,tint:=Color(1,1,1)):
 if age<0 or age>1: return
 if not smoke:
  tint.a=.85*(1-smoothstep(.35,1,age))
  stand(at,wide*(.55+.75*age),wide*(.55+.75*age),seed_id*TAU+age*.5,picture(PUFF),tint)
  return
 # Drawn in four ages: it opens up and breaks apart, it never turns to glass.
 var dark:=tint.get_luminance()<.5
 var k:=0 if age<.12 else 1 if age<.45 else 2 if age<.74 else 3
 var size:=wide*(.62+.75*sqrt(age))
 stand(at,size*(-1.0 if fposmod(seed_id*7.0,1.0)>.5 else 1.0),size,(fposmod(seed_id*3.0,1.0)-.5)*1.1+age*.35,picture(Rect2(1270+k*192,1792 if dark else 1600,192,192)),Color.WHITE if dark else tint)

func frame_at(age:float)->int:
 if age<0: return PACE.size()
 var t:=age
 for k in PACE.size():
  t-=PACE[k]
  if t<0: return k
 return PACE.size()

var nearer:=0.0 # metres toward the camera
var to_eye:=Vector3.ZERO
var blasting:=0 # frames until the last blast is surely gone
func blast(at:Vector3,wide:float,age:float,mirror:bool,low:=false):
 var k:=frame_at(age)
 if k>=PACE.size(): return
 blasting=3
 var cell:=Color((k%5)*384.0/SHEET,floorf(k/5.0)*384.0/SHEET,384.0/SHEET,384.0/SHEET)
 # A height below zero tells the shader to look at the other sheet.
 if low: cell=Color((k%5)*.2,floorf(k/5.0)*.25,.2,-.25)
 var grow:=lerpf(.74,1.0,smoothstep(0,.09,age))
 # The ground blast stands on the road with its flat foot. The round one hangs
 # just above it, so the road never cuts it flat.
 var tall:=wide*grow
 if nearer>0:
  # Against a solid body the fire stands before all of him: moved along the line of sight, so it looks the same.
  var eye:=to_eye-at
  at+=eye.normalized()*nearer
  tall*=1-nearer/eye.length()
 # The smoke thins early, so the road can be read again.
 stand(at+UP*tall*(.38 if low else MIDDLE),(-tall if mirror else tall),tall,0,cell,Color(1,1,1,(1-.7*smoothstep(.55,1.05,age))*(1.0 if nearer<=0 else 1-.9*smoothstep(.40,.72,age))))

# What burns this frame: place on the road, reach and strength. The squad, the
# commander and the raiders are lit by it.
const FIRES:=8
const MIDDLE:=.52 # how high the round burst hangs, in its own widths
# The laser for the squad's nerves: how alarmed they are, where the beam is.
var alarm:=0.0
var beam_x:=INF
var fires:=PackedVector4Array()
var green:=0.0 # the Queen's own colour
var tints:=PackedVector3Array()
const FLAME:=Color(1.0,.32,.10)
const ACID:=Color(.26,.95,.12)
# Green means safe (docs/color-rules.md), so what comes from the Queen may not be.
# 0 as it was, 1 crimson (Stephen's pick, December 30), 2 violet. The red mark
# stays on the road until the danger is over.
static var venom:=1
static func acid()->Color: return [ACID,Color(1.0,.10,.12),Color(.62,.20,1.0)][venom]
static func venom_bright()->Color: return [Color(.75,1,.50),Color(1,.62,.42),Color(.90,.66,1)][venom]
func burn(at:Vector3,reach:float,strength:float,tint:=Color(0,0,0,0)): shine(at+UP*1.2,at+UP*1.2,reach,strength,tint)
# A line of light from one end to the other, for the beams.
func shine(from:Vector3,to:Vector3,reach:float,strength:float,tint:=Color(0,0,0,0)):
 if strength<=.02 or fires.size()>=FIRES*2: return
 if tint.a<=0: tint=acid() if green>.5 else FLAME
 tints.append(Vector3(tint.r,tint.g,tint.b))
 fires.append(Vector4(from.x,from.y,from.z,reach))
 fires.append(Vector4(to.x,to.y,to.z,strength))

func light_up(paints:Array):
 rings.visible_instance_count=ringed
 ring_node.visible=ringed>0
 var out:=fires.duplicate()
 out.resize(FIRES*2)
 var paint_box:=tints.duplicate()
 paint_box.resize(FIRES)
 for ink in paints:
  ink.set_shader_parameter("lamps",out)
  ink.set_shader_parameter("lamp_count",fires.size()/2)
  ink.set_shader_parameter("lamp_tints",paint_box)

# How brightly a spot in the picture is lit, for what is drawn over the scene.
var hue_at:=FLAME # the colour of the last answer
func glow_at(at:Vector3)->float:
 var sum:=0.0
 var mixed:=Vector3.ZERO
 for i in range(0,fires.size(),2):
  var start:=fires[i]
  var end:=fires[i+1]
  var a:=Vector3(start.x,start.y,start.z)
  var b:=Vector3(end.x,end.y,end.z)
  var far:=at.distance_squared_to(Geometry3D.get_closest_point_to_segment(at,a,b))/(start.w*start.w)
  var much:=end.w/(1+1.3*far+1.4*far*far)
  sum+=much
  mixed+=tints[i/2]*much
 if sum>.0001: hue_at=Color(mixed.x/sum,mixed.y/sum,mixed.z/sum)
 return minf(sum,2.2)

# A round pool of light on the road, under everybody's feet.
func shed(at:Vector3,wide:float,tint:Color):
 if ringed>=RINGS or tint.a<=.02: return
 rings.set_instance_transform(ringed,Transform3D(Basis(Vector3(wide,0,0),Vector3(0,0,-wide*.92),Vector3.UP),Vector3(at.x,.19,at.z)))
 rings.set_instance_color(ringed,tint)
 rings.set_instance_custom_data(ringed,Color(-1,3,0,0))
 ringed+=1

# Light that falls on the road beside a beam: strongest right under it.
func spill(from:Vector3,to:Vector3,wide:float,strength:float):
 if ringed>=RINGS or strength<=.01: return
 var a:=Vector3(from.x,0,from.z)
 var b:=Vector3(to.x,0,to.z)
 var along:=b-a
 var out:=along.normalized()*wide*.5
 a-=out
 b+=out
 var side:=Vector3(-along.z,0,along.x).normalized()
 rings.set_instance_transform(ringed,Transform3D(Basis(side*wide,b-a,Vector3.UP),Vector3((a.x+b.x)*.5,.20,(a.z+b.z)*.5)))
 rings.set_instance_color(ringed,Color(1,.34,.10,minf(strength,1)))
 rings.set_instance_custom_data(ringed,Color(-1,12,wide/(b-a).length(),0))
 ringed+=1

# Rolls along the road from under the blast, and dark smoke over it.
func dust(at:Vector3,wide:float,age:float,id:float,front:bool,cold:=false):
 for j in 12:
  var way:=Vector2.from_angle(TAU*(j+.35*sin(id*9+j*2.1))/12.0)
  if (way.y>.05)!=front: continue
  var out:float=wide*(.30+(.62+.22*sin(j*1.7+id))*(1-exp(-age*4.6)))
  puff(at+Vector3(way.x*out,.35+.55*age,way.y*out*.9+(1.6 if front else .2)),wide*(.50 if front else .40),age/(1.15+.25*sin(j*2.7)),fposmod(id+j*.31,1),Color(.90,.82,.72))
 if front or cold: return
 for j in 4:
  var late:=age-.16-.07*j
  if late>0: puff(at+UP*wide*(1.05+.55*late+.16*j)+Vector3(sin(j*2.4+id*5)*wide*.42,0,.6),wide*.66,late/1.25,fposmod(id+j*.43,1),Color(.25,.21,.21))

# Fire in the air, with no crater under it: place, time and width.
var bursts:=[]
func burst(at:Vector3,when:float,wide:float):
 if bursts.size()>=12: bursts.pop_front()
 bursts.append([at,when,wide])

# half: how far from its middle the squad had to clear.
# cold: a blow without fire, only broken road, dust and a green flash.
# bare: only the crater, dust and light, whoever calls draws the fire himself.
func scar(at:Vector3,when:float,wide:float,half:=-1.0,cold:=false,bare:=false):
 if scars.size()>=24: scars.pop_front()
 scars.append([at,when,wide,scars.size()%2==1,half if half>0 else wide*.5,cold,bare])

# spot turns a battle place into metres. titan: his body. grown: how large he
# stands.
var ring_ink:ShaderMaterial
var guests:=[] # the other two bosses add their marks here
func lights_clock(now:float):
 for ink in [ring_ink,paint]: ink.set_shader_parameter("clock",fposmod(now,300.0))

func sync(b:Battle,spot:Callable,titan,grown:float):
 used=0
 ringed=0
 covers.clear()
 paths.clear()
 fires.clear()
 tints.clear()
 threats.clear()
 green=1.0 if b.sky() else 0.0
 alarm=0.0
 beam_x=INF
 if b.time<seen:
  scars.clear()
  sear.clear()
  trail.clear()
 seen=b.time
 while not scars.is_empty() and b.time-scars[0][1]>SCAR: scars.pop_front()
 for s in scars:
  var age:float=b.time-s[1]
  if age<0: continue
  lay(s[0],s[2]*1.02,s[2]*.86,picture(CRATER),Color(1,1,1,1-smoothstep(SCAR-.9,SCAR,age)),.05)
  lay(s[0],s[2]*2.0,s[2]*1.9,Color(-1,3,0,0),(Color(acid(),.95*(1-smoothstep(.10,1.1,age))) if green>.5 else Color(1,.86,.62,.55*(1-smoothstep(.02,.35,age)))) if s[5] else Color(1,.50,.16,.95*(1-smoothstep(.05,.75,age))),.07)
  burn(s[0],s[2]*1.5,1.7*exp(-age*3.0)*smoothstep(0,.03,age+.012))
 if b.boss>0 and b.special_on and b.stage==0:
  match b.special.kind:
   "missiles": rain(b,spot,[titan.pod(-1),titan.pod(1)],grown)
   "laser": sweep(b,titan.eye(),grown)
   "volley": volley(b,spot,titan,grown)
   "twins": twins(b,spot,titan,grown)
 if b.artillery(): single(b,spot,titan,grown)
 for guest in guests: guest.call(b,spot)
 if plasma: thinning(b)
 scorch(b)
 cinders(b)
 # Far blasts first, so the near ones cover them.
 for s in scars:
  # The bite of the impact: a short warm glow on the spot, never the screen.
  var age:float=b.time-s[1]
  if age>=0 and age<.22: stand(s[0]+UP*s[2]*.5+Vector3(0,0,1),s[2]*3.4,s[2]*3.4,0,Color(-1,3,0,0),(Color(venom_bright(),1-age/.22) if green>.5 else Color(1,.93,.80,(.8 if nearer<=0 else .22)*(1-age/.22))) if s[5] else Color(1,.80,.46,1-age/.22))
 for s in scars:
  if b.time>=s[1]: dust(s[0],s[2],b.time-s[1],fposmod(s[0].x*.37,1.0),false,s[5])
 for s in scars:
  if not s[5] and not s[6]: blast(s[0]+Vector3(0,0,1.2),s[2]*2.0,b.time-s[1],s[3],fposmod(s[0].x*1.7,1.0)>.5)
  if b.time>=s[1]: dust(s[0],s[2],b.time-s[1],fposmod(s[0].x*.37,1.0),true)
 while not bursts.is_empty() and b.time-bursts[0][1]>2: bursts.pop_front()
 for s in bursts: if b.time>=s[1]: blast(s[0]-UP*s[2]*MIDDLE,s[2],b.time-s[1],fposmod(s[0].x,.2)>.1)
 batch.visible_instance_count=used
 node.visible=used>0
 rings.visible_instance_count=ringed
 ring_node.visible=ringed>0

func rain(b:Battle,spot:Callable,pods:Array,grown:float):
 var cycle=b.special
 var n:int=cycle.zones.size()
 if cycle.phase!=cycle.Phase.WARNING:
  # Still deadly while they land.
  if cycle.phase==cycle.Phase.ACTIVE:
   for zone in cycle.zones: cover(spot.call(zone.center.x,zone.center.y),Vector2(zone.radius*b.ACROSS,zone.radius*b.ACROSS*.8),false,1.0)
  if noted!=b.special_at and cycle.phase==cycle.Phase.ACTIVE:
   noted=b.special_at
   for zone in cycle.zones: scar(spot.call(zone.center.x,zone.center.y),b.special_at+absf(zone.center.x-270)*.0002,zone.radius*b.ACROSS*2)
  return
 var gone:float=(cycle.warned-cycle.ticks_left)/60.0
 var left:float=cycle.ticks_left/60.0
 var open:=smoothstep(.30,.55,gone)*smoothstep(.0,.35,left)
 for i in n:
  var zone:Dictionary=cycle.zones[i]
  var land:Vector3=spot.call(zone.center.x,zone.center.y)
  var wide:float=zone.radius*b.ACROSS*2
  # The mark is there from the moment his missile leaves the rack.
  var fired:float=.60+.09*i
  var ready:=clampf((gone-fired)/maxf(.1,gone+left-fired),0,1)
  var pop:=smoothstep(fired-.05,fired+.14,gone)
  # The green floor spares every circle from the start, also the ones still to come.
  if pop<=.02 and gone>.55: cover(land,Vector2(wide*.5,wide*.4),false,.02)
  if pop>0:
   var bounce:=lerpf(1.35,1.0,pop)
   mark(land,wide*bounce,wide*.8*bounce,Color(-1,1,ready,beat(gone-fired,gone+left-fired)),Color(RED,pop))
   if pop>.02: cover(land,Vector2(wide*.5,wide*.4),false,pop)
   threats.append([land,wide*.5,gone-fired])
   mark(land,wide*.9,wide*.72,Color(-1,0,smoothstep(.35,1,ready),0),Color(1,1,1,pop))
  # Up out of the shoulder.
  var side:int=i%2
  var home:Vector3=pods[side]
  var out:=(-1.0 if side==0 else 1.0)*(.10+.07*i)
  var climb:=func(t:float)->Vector3: return home+Vector3(out*t*9,t*t*34+t*9,0)*grown*.42
  var age:=gone-fired
  if age>=0:
   for j in 9:
    var born:=j*.055
    var old:=age-born
    if old>=0: puff(climb.call(born),grown*(.85+.05*j),old/1.15,fposmod(i*.37+j*.61,1))
   if age<.75: missile(climb.call(age),climb.call(age+.02)-climb.call(age),grown*1.15,b.time,i*.13)
 for i in n:
  # And down on the mark, leaning in from his side of the road.
  var zone:Dictionary=cycle.zones[i]
  var land:Vector3=spot.call(zone.center.x,zone.center.y)
  var t:=1-left/FALL
  if t<0: continue
  var from:=land+Vector3(-land.x*.35,21,-7)
  var path:=func(u:float)->Vector3: return from.lerp(land,u)
  for j in range(6,0,-1):
   var u:=t-j*.075
   if u>0: puff(path.call(u)-Vector3(0,0,.4),1.3,clampf(j/7.0,0,1),fposmod(i*.29+j*.17,1))
  missile(path.call(t)-Vector3(0,0,.35),land-from,3.1,b.time,i*.13)
  burn(land,5.0,.55*t*t)

# A beam or a tracer between two points, turned so its flat side meets the lens.
func beam(from:Vector3,to:Vector3,wide:float,clock:float,tint:Color):
 var along:=from-to
 var side:=along.cross(LENS).normalized()
 place(Basis(side*wide,along,LENS),(from+to)*.5,Color(-1,4,clock,0),tint)

const EDGE:=13.2
# Where the hunting laser is, in metres, from 0 at the rail on her side to 1 where it stops.
func hunt_x(cycle,go:float)->float:
 var from:=-EDGE if cycle.hunt_from<270 else EDGE
 return lerpf(from,(cycle.hunt_to-270)*Battle.ACROSS,go)
func sweep(b:Battle,eye:Vector3,grown:float):
 var cycle=b.special
 if cycle.zones.is_empty(): return
 var r:Rect2=cycle.zones[0].rect
 var ahead:bool=cycle.safe_y<r.position.y
 var top:=Battle.depth(r.position.y-(0 if ahead else 40))
 var low:=Battle.depth(r.end.y+(24 if ahead else 8))
 var middle:=Vector3(0,0,(top+low)*.5)
 var clock:=fposmod(b.time,60.0)
 var from:=-EDGE
 var to:=EDGE
 var spot:=middle # where it bites
 if cycle.keen:
  # It runs after her across the whole depth of the road and bites on her row.
  from=hunt_x(cycle,0)
  to=hunt_x(cycle,1)
  top=Battle.depth(cycle.TOP-34)
  low=Battle.depth(cycle.TOP+cycle.HEIGHT+26)
  middle=Vector3((from+to)*.5,0,(top+low)*.5)
  spot=Vector3(0,0,Battle.depth(clampf(b.stand_y,cycle.TOP+30,cycle.TOP+cycle.HEIGHT-24)))
 var span:=absf(to-from)
 if cycle.phase==cycle.Phase.WARNING:
  var f:float=cycle.warning()
  var gone:float=(cycle.warned-cycle.ticks_left)/60.0
  if not cycle.keen: mark(middle,span,low-top,Color(-1,5,f,clock),Color(RED,smoothstep(0,.12,f)*lerpf(.62,1,beat(gone,cycle.warned/60.0))))
  if not cycle.keen: cover(middle,Vector2(span*.5,(low-top)*.5),true,smoothstep(0,.12,f))
  alarm=gone
  gather(b,eye,grown,f,gone,cycle.ticks_left/60.0)
  return
 var go:float=cycle.striking()
 var since:float=b.time-b.special_at
 var x:=lerpf(from,to,go)
 var hit:=Vector3(x,.1,spot.z)
 if not cycle.keen: mark(middle,span,low-top,Color(-1,5,1,clock),Color(RED,.55*(1-go)))
 if not cycle.keen: cover(middle,Vector2(span*.5,(low-top)*.5),true,1-go)
 alarm=9.0
 beam_x=x
 sear=[middle,low-top,go,b.time,from,to]
 # The road bursts open where it has just been.
 var seconds:float=1.3
 for k in 13:
  var at:=lerpf(from,to,(k+.5)/13)
  var age:=(go-(k+.5)/13)*seconds
  if age<0: continue
  lay(Vector3(at,0,middle.z),5,(low-top)*(1.2 if not cycle.keen else 1.0),Color(-1,3,0,0),Color(1,.40,.10,.55*(1-smoothstep(.3,1.0,age))),.07)
  blast(Vector3(at,0,spot.z+.8),5.6+1.0*sin(k*2.4),age*1.15,k%2==1,k%3!=0)
 # The unleash: far too wide for a moment, then a thick shaking column.
 var surge:=1.0+(.9 if not plasma else .30)*exp(-since*8.0)
 var shake:=1.0+.10*sin(b.time*61)+.06*sin(b.time*97)
 var wide:=grown*2.3*surge*shake
 if not plasma: place_beam(eye,hit+Vector3(0,0,1.2),wide*1.05,Color(1,1,1,1))
 shine(eye,hit,11.0,2.6*minf(surge,1.5))
 burn(hit,7.0,1.6)
 spill(eye.lerp(hit,.30),hit,24,.80*minf(surge,1.3))
 # His whole visor flares, with a long streak of light across it.
 var flare:=grown*(2.9+3.6*exp(-since*7.0))
 stand(eye,flare*(1.0 if not plasma else .80),flare*(1.0 if not plasma else .80),0,Color(-1,7,1,0),Color.WHITE)
 if not cel and not plasma: stand(eye,flare*.20,flare*3.4,PI*.5,Color(-1,3,0,0),Color(1,.80,.70,1))
 # One ring of pressure leaves him as it fires.
 if since<.4 and not plasma:
  var out:=since/.4
  for k in 20:
   var way:=Vector2.from_angle(k*TAU/20)
   needle(eye+Vector3(way.x,way.y*.8,.3)*grown*(1.5+10*sqrt(out)),way,grown*.5,grown*3.2,Color(1,.40,.20,1-out))
 if plasma:
  lay(hit+Vector3(0,0,.3),11,7,Color(-1,3,0,0),Color(1,.46,.14,.7),.09)
  stroke(eye,hit,wide*1.05,1.0)
  ended=[[eye,hit,wide*1.05,b.time]]
 else:
  stand(hit+UP*.9,10,10,0,Color(-1,3,0,0),Color(1,.50,.18,.95))
  stand(hit+UP*.6,4.4,4.4,0,Color(-1,3,0,0),Color(1,.97,.86,1))
 # White-hot splinters spray out of the cut.
 for k in 18:
  var life:=fposmod(b.time*2.3+k*.0556*7,1.0)
  var way:=sin(k*12.9)*7.5
  var up:=(5.0+4.0*absf(sin(k*4.7)))*4*life*(1-life)*.45
  needle(hit+Vector3(way*life,up+.3,1.2),Vector2(way,(5.0+4.0*absf(sin(k*4.7)))*1.8*(1-2*life)).normalized(),.26,1.7*(1-life)+.4,Color(1,.72,.30,1-life*.6))

# He breathes in light: motes stream to the visor from all sides, faster and
# faster, then for a blink it all goes dark.
func gather(b:Battle,eye:Vector3,grown:float,f:float,gone:float,left:float):
 var hush:=1-smoothstep(.10,.20,left) # the held breath before the blow
 var full:=f*f*(1-.75*hush)
 var throb:=1+(.14*sin(gone*lerpf(9,46,f)) if not plasma else 0.0)
 for k in 34 if not plasma else 30:
  var pace:=lerpf(.7,2.1,f)
  var life:=fposmod(gone*pace+k*(.61803 if not plasma else .75488),1.0) # plasma: from every side at once, not in a spiral
  # The drawn ones stream in from both sides and from above, evenly spread. From below they would stand on the road like stakes.
  var way:=Vector2.from_angle(k*2.39996 if not plasma else lerpf(-.38,PI+.38,fposmod(k*.61803,1.0)))
  var far:=grown*(8.5+4.0*absf(sin(k*7.3)))*pow(1-life,1.6)
  if plasma: far*=1-hush # the held breath: all that is still on its way flies in
  var at:=eye+Vector3(way.x*far,way.y*far*.75,.4)
  var strong:=smoothstep(.0,.25,life)*smoothstep(0,.18,f)*(1-hush if not plasma else 1-smoothstep(.75,.98,hush))
  # Drawn out along the way in, like a streak.
  needle(at,-way,grown*(.34 if not plasma else .36),grown*(lerpf(1.0,3.0,1-life) if not plasma else lerpf(.8,1.5,1-life)),Color(1,lerpf(.25,.62,life),lerpf(.12,.30,life),strong))
 # Rings close in on the visor, one for each pulse of the sound.
 for beat in PULSES:
  var age:float=beat-left
  if age<0 or age>.30 or plasma: continue
  var r:=grown*lerpf(7.0,1.2,age/.30)
  for k in 16:
   var way:=Vector2.from_angle(k*TAU/16+beat)
   needle(eye+Vector3(way.x*r,way.y*r*.8,.3),Vector2(-way.y,way.x),grown*.30,r*.40,Color(1,.42,.22,age/.30))
 var glow:=grown*lerpf(.7,3.5,full)*throb
 if plasma:
  # The star in his visor swells with every pulse of the sound instead of rings round him.
  var swell:=0.0
  for beat in PULSES: if beat>=left and beat-left<.22: swell=maxf(swell,sin(PI*sqrt((beat-left)/.22)))
  glow*=1+.30*swell
 if not plasma: stand(eye,glow*.10,glow*2.6*(1-hush),PI*.5,Color(-1,3,0,0),Color(1,.75,.65,f))
 stand(eye,glow*(1.0 if not plasma else .95),glow*(1.0 if not plasma else .95),0,Color(-1,7,.35+.65*f,0),Color(1,1,1,smoothstep(0,.12,f)))
 burn(Vector3(eye.x,0,eye.z+5),6+6*f,.9*full)

# Seconds before the blow at which the charge pulses, closer and closer.
const PULSES:=[1.95,1.55,1.2,.92,.70,.52,.38]
# A thin bright dart, its head leading the way it flies in the picture.
func needle(at:Vector3,way:Vector2,wide:float,long:float,tint:Color,drop:=true): # drop: one of his laser's, not of the sword
 stand(at,wide,long,way.angle()-PI*.5,Color(-1,8,1.0 if drop else 0.0,0),tint)
# One stroke of plasma: the splash on the road, over it the beam that ends open inside it. Seen from the lens it
# ends level with the road, whatever slant it comes in at.
func stroke(from:Vector3,to:Vector3,wide:float,splash:float):
 if wide<=.02: return
 var way:=(from-to).normalized()
 var right:=(from-to).cross(LENS).normalized()
 var slant:=clampf(right.dot(UP)/maxf(way.dot(UP),.05),-1.6,1.6)
 if splash>0: stand(to+UP*wide*splash*.03,wide*1.62*splash,wide*.56*splash,0,Color(-1,7,.45,1),Color.WHITE)
 var low_end:=to-way*(absf(slant)+.2)*wide*.5
 place(Basis(right*wide,from-low_end,LENS),(from+low_end)*.5,Color(-1,9,from.distance_to(low_end)/(wide*2.4),slant),Color(1.0 if wide<1.6 else 0.0,1,1,1))
# A beam that has just ended thins out instead of vanishing: from, to, width, when.
var ended:=[]
const THIN:=.17
func thinning(b:Battle):
 for l in ended:
  var age:float=b.time-l[3]
  if age<=0 or age>THIN: continue
  var left:=1-age/THIN
  stand(l[0],l[2]*1.2*left,l[2]*1.2*left,0,Color(-1,7,1,0),Color.WHITE)
  stroke(l[0],l[1],l[2]*left*left,1+.5*(1-left))
  # Its light on the road and on everybody dies with it, not before it.
  shine(l[0],l[1],11.0,2.6*left)
  burn(l[1],7.0,1.6*left)
  spill(l[0].lerp(l[1],.30),l[1],24,.80*left)
  lay(l[1]+Vector3(0,0,.3),11,7,Color(-1,3,0,0),Color(1,.46,.14,.7*left),.09)
 ended=ended.filter(func(l): return b.time>=l[3] and b.time-l[3]<=THIN)
func place_beam(from:Vector3,to:Vector3,wide:float,tint:Color):
 var along:=from-to
 # The drawn one carries its coils and licks outside the beam, so it is wider.
 if cel: wide*=1.25
 var tiles:=maxf(1.0,roundf(along.length()/(wide*2.4)))
 place(Basis(along.cross(LENS).normalized()*wide,along,LENS),(from+to)*.5,Color(-1,9,tiles,0.0 if wide>4 else 1.0),tint)
# The strip the last beam cut: middle, depth, how far it got, when.
var sear:=[]
const COOL:=4.2
func scorch(b:Battle):
 if sear.is_empty(): return
 var age:float=b.time-sear[3]
 if age<0 or age>COOL:
  sear.clear()
  return
 mark(sear[0],sear[5]-sear[4],sear[1]*1.12,Color(-1,6,sear[2] if age<.05 else 1.0,age),Color.WHITE)

# Two beams, one from each arm. Each bites where its circle flashed and then
# wanders, dragging a burning trail behind it.
const STEP:=.7 # metres between two marks of the trail
const EMBER:=2.8
var trail:=[] # place, when, which arm
func twins(b:Battle,spot:Callable,titan,grown:float):
 var cycle=b.special
 var warming:bool=cycle.phase==cycle.Phase.WARNING
 if not warming and cycle.phase!=cycle.Phase.ACTIVE: return
 var f:float=cycle.warning()
 var left:float=cycle.ticks_left/60.0
 var gone:float=(cycle.warned-cycle.ticks_left)/60.0
 var since:float=b.time-b.special_at
 var order:=range(cycle.zones.size()) # the nearer beam lies in front of the farther one
 if plasma: order.sort_custom(func(u,v): return spot.call(cycle.zones[u].center.x,cycle.zones[u].center.y).z<spot.call(cycle.zones[v].center.x,cycle.zones[v].center.y).z)
 for i in order:
  var zone:Dictionary=cycle.zones[i]
  var land:Vector3=spot.call(zone.center.x,zone.center.y)
  var wide:float=zone.radius*b.ACROSS*2
  var arm:Vector3=titan.cannon(zone.arm)
  var under:PackedVector2Array=cycle.under(zone,b)
  var clear:=Vector3(under[1].x,0,under[1].y)
  if warming:
   var pop:=smoothstep(.05,.22,gone)
   var bounce:=lerpf(1.35,1.0,pop)
   path(land,clear,maxf(.02,pop*lerpf(.7,1.0,beat(gone,cycle.warned/60.0))),beat(gone,cycle.warned/60.0))
   mark(land,wide*bounce,wide*.8*bounce,Color(-1,1,f,beat(gone,cycle.warned/60.0)),Color(RED,pop))
   cover(land,Vector2(wide*.5,wide*.4),false,maxf(.02,pop))
   threats.append([land,wide*.5,gone])
   var ball:=grown*lerpf(.25,1.15,f*f)*(1+.12*sin(gone*lerpf(12,50,f)))
   for k in 12:
    var life:=fposmod(gone*lerpf(.9,2.4,f)+k*.61803,1.0)
    var way:=Vector2.from_angle(k*2.39996+i)
    var far:=grown*3.6*pow(1-life,1.5)
    needle(arm+Vector3(way.x*far,way.y*far*.8,.5),-way,grown*.20,grown*1.3*(1-life*.6),Color(1,lerpf(.3,.65,life),.2,smoothstep(0,.25,life)*smoothstep(0,.15,f)))
   stand(arm+Vector3(0,0,.5),ball,ball,0,Color(-1,7,0,0),Color(1,1,1,smoothstep(0,.12,f)))
   # A thread of light finds the spot just before the blow.
   if left<.35 and plasma: stroke(arm,land+UP*.1,.10*grown*smoothstep(.35,.22,left)*(1+.5*sin(left*60)),1.6)
   elif left<.35: place_beam(arm,land+UP*.1,.16*grown,Color(1,1,1,.5+.5*sin(left*90)))
   continue
  var ending:=smoothstep(0,.22,left)
  path(land,clear,maxf(.02,ending),1.0)
  mark(land,wide,wide*.8,Color(-1,1,1,1),Color(RED,ending))
  cover(land,Vector2(wide*.5,wide*.4),false,1.0)
  threats.append([land,wide*.5,since+2.0])
  var last:=Vector3(INF,0,0)
  for k in range(trail.size()-1,-1,-1):
   if trail[k][2]==i:
    last=trail[k][0]
    break
  if last.x==INF or last.distance_to(land)>STEP:
   trail.append([land,b.time,i])
  var thick:=grown*.36*(1+(1.2 if not plasma else .35)*exp(-since*10))*(1+.10*sin(b.time*67+i))*ending
  if not plasma: place_beam(arm,land+Vector3(0,.1,.35),thick,Color.WHITE)
  var ball:=grown*(.80+.9*exp(-since*9))*ending
  stand(arm+Vector3(0,0,.5),ball,ball,0,Color(-1,7,0,0),Color.WHITE)
  if plasma:
   lay(land,3.6,2.6,Color(-1,3,0,0),Color(1,.46,.14,.7*ending),.09)
   stroke(arm+Vector3(0,0,.5),land+Vector3(0,.1,.2),thick*1.25,1.0)
  else:
   stand(land+UP*.5,3.0,3.0,0,Color(-1,3,0,0),Color(1,.55,.2,.95*ending))
   stand(land+UP*.4,1.3,1.3,0,Color(-1,3,0,0),Color(1,.97,.88,ending))
  for k in 9:
   var life:=fposmod(b.time*2.6+k*.37+i*.2,1.0)
   var way:=sin(k*12.9+i*5)*4.4
   needle(land+Vector3(way*life,.4+7*life*(1-life),.8),Vector2(way,7*(1-2*life)).normalized(),.18,1.2*(1-life)+.3,Color(1,.72,.30,1-life*.6))
  shine(arm,land,5.0,1.7*ending)
  burn(land,4.0,1.1*ending)
  spill(arm.lerp(land,.5),land,10,.62*ending)
# The deadly road under a beam: from the bite up to where she could walk below.
var paths:=[] # from, to, half width, strength
const PATH_HALF:=1.0
func path(from:Vector3,to:Vector3,strength:float,flash:float):
 paths.append([from,to,PATH_HALF,strength])
 if ringed>=RINGS or strength<=.01: return
 var along:=to-from
 var side:=Vector3(-along.z,0,along.x).normalized()
 var middle:=(from+to)*.5
 rings.set_instance_transform(ringed,Transform3D(Basis(side*PATH_HALF*2,along,Vector3.UP),Vector3(middle.x,.225,middle.z)))
 rings.set_instance_color(ringed,Color(RED,strength))
 rings.set_instance_custom_data(ringed,Color(-1,11,along.length(),flash))
 ringed+=1

func cinders(b:Battle):
 while not trail.is_empty() and b.time-trail[0][1]>EMBER: trail.pop_front()
 for k in trail.size():
  var age:float=b.time-trail[k][1]
  var at:Vector3=trail[k][0]
  mark(at,1.9,1.5,Color(-1,10,age,fposmod(k*.37+trail[k][1],1.0)),Color.WHITE)
  # Small flames lick up behind the beam.
  if k%3==0 and age<1.1: blast(at+Vector3(0,0,.4),1.3+.35*sin(k*2.4),age*1.1,k%2==1,true)

func volley(b:Battle,spot:Callable,titan,grown:float):
 var cycle=b.special
 for i in cycle.shots.size():
  var shot:Dictionary=cycle.shots[i]
  var land:Vector3=spot.call(shot.center.x,shot.center.y)
  var wide:float=shot.radius*b.ACROSS*2
  if shot.blown>=0:
   if shot.blown>noted:
    noted=shot.blown
    scar(land,shot.blown,wide*.86,wide*.5)
   continue
  var age:float=(cycle.beat-shot.fired)/60.0
  var flight:float=(shot.lands-shot.fired)/60.0
  var t:=clampf(age/flight,0,1)
  var pop:=smoothstep(0,.12,age)
  mark(land,wide*lerpf(1.35,1,pop),wide*.8*lerpf(1.35,1,pop),Color(-1,1,t,beat(age,flight)),Color(RED,pop))
  cover(land,Vector2(wide*.5,wide*.4),false,pop)
  threats.append([land,wide*.5,age])
  mark(land,wide*.8,wide*.64,Color(-1,0,smoothstep(.3,1,t),0),Color(1,1,1,pop))
  var mouth:Vector3=titan.cannon(shot.side)
  shell(mouth,land,age,t,grown,b.time,i)
  burn(land,5.0,.5*smoothstep(.6,1,t))

# Fired from the muzzle, up in a high arc and down on its mark.
func shell(mouth:Vector3,land:Vector3,age:float,t:float,grown:float,clock:float,i:int):
 if age<.30:
  # The muzzle blast, and smoke that hangs on the barrel.
  var f:=1-age/.30
  stand(mouth,grown*3.4*f,grown*3.4*f,0,Color(-1,3,0,0),Color(1,.72,.30,f))
  blast(mouth-UP*grown*.35,grown*1.8,age*1.2,i%2==0)
 for j in 4: puff(mouth+UP*(age*.9+.12*j)*grown,grown*(.7+.12*j),(age-.05*j)/1.0,fposmod(i*.31+j*.23,1),Color(.86,.86,.9))
 var arc:=func(u:float)->Vector3: return mouth.lerp(land,u)+Vector3.UP*sin(PI*u)*15.0
 for j in range(5,0,-1):
  var u:=t-j*.045
  if u>0: puff(arc.call(u),1.0,clampf(j/5.5,0,1),fposmod(i*.29+j*.17,1))
 missile(arc.call(t),arc.call(minf(1,t+.02))-arc.call(maxf(0,t-.02)),lerpf(1.4*grown,2.8,t),clock,i*.13)

# His plain shot between the big moves speaks the same language.
const AIR:=1.35
var fired_last:=-10.0
func single(b:Battle,spot:Callable,titan,grown:float):
 if b.last_strike>fired_last and b.last_strike>b.boss_at:
  if b.time-b.last_strike<.3: scar(spot.call(b.last_mark,b.mark_y),b.last_strike,4.4,b.MARK_HALF*b.ACROSS)
 fired_last=b.last_strike
 if b.boss<=0 or b.strike_left<=0 or b.special_on: return
 var land:Vector3=spot.call(b.mark_x,b.mark_y)
 var wide:float=b.MARK_HALF*b.ACROSS*2
 var gone:float=b.strike_time-b.strike_left
 var pop:=smoothstep(0,.14,gone)
 mark(land,wide*lerpf(1.35,1,pop),wide*.8*lerpf(1.35,1,pop),Color(-1,1,1-b.strike_left/b.strike_time,beat(gone,b.strike_time)),Color(RED,pop))
 cover(land,Vector2(wide*.5,wide*.4),false,pop)
 threats.append([land,wide*.5,gone])
 var age:float=AIR-b.strike_left
 if age<0: return
 mark(land,wide*.7,wide*.56,Color(-1,0,smoothstep(.2,1,age/AIR),0),Color(1,1,1,smoothstep(0,.2,age)))
 shell(titan.cannon(1 if b.strikes_made%2 else -1),land,age,age/AIR,grown,b.time,b.strikes_made)
