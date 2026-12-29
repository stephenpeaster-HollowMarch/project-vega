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
var art:Texture2D=preload("res://stage/siege.png")
var batch:=MultiMesh.new()
var paint:=ShaderMaterial.new()
var node:=MultiMeshInstance3D.new()
var used:=0
# Rings and shadows lie on the road under everyone. Troops in the way turn
# see-through instead.
const RINGS:=16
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
 tint.a=.85*(1-smoothstep(.35,1,age))
 stand(at,wide*(.55+.75*age),wide*(.55+.75*age),seed_id*TAU+age*.5,picture(PUFF),tint)

func frame_at(age:float)->int:
 if age<0: return PACE.size()
 var t:=age
 for k in PACE.size():
  t-=PACE[k]
  if t<0: return k
 return PACE.size()

func blast(at:Vector3,wide:float,age:float,mirror:bool):
 var k:=frame_at(age)
 if k>=PACE.size(): return
 var cell:=Color((k%5)*384.0/SHEET,floorf(k/5.0)*384.0/SHEET,384.0/SHEET,384.0/SHEET)
 var grow:=lerpf(.74,1.0,smoothstep(0,.09,age))
 # The fire stands on the road, its foot fades into the dust.
 var tall:=wide*grow
 # The smoke thins early, so the road can be read again.
 stand(at+UP*tall*.38,(-tall if mirror else tall),tall,0,cell,Color(1,1,1,1-.7*smoothstep(.55,1.05,age)))

# What burns this frame: place on the road, reach and strength. The squad, the
# commander and the raiders are lit by it.
const FIRES:=8
# The laser for the squad's nerves: how alarmed they are, where the beam is.
var alarm:=0.0
var beam_x:=INF
var fires:=PackedVector4Array()
func burn(at:Vector3,reach:float,strength:float):
 if strength>.02 and fires.size()<FIRES: fires.append(Vector4(at.x,at.z,reach,strength))

func lights()->PackedVector4Array:
 var out:=fires.duplicate()
 while out.size()<FIRES: out.append(Vector4(0,0,1,0))
 return out

# Rolls along the road from under the blast, and dark smoke over it.
func dust(at:Vector3,wide:float,age:float,id:float,front:bool):
 for j in 12:
  var way:=Vector2.from_angle(TAU*(j+.35*sin(id*9+j*2.1))/12.0)
  if (way.y>.05)!=front: continue
  var out:float=wide*(.30+(.62+.22*sin(j*1.7+id))*(1-exp(-age*4.6)))
  puff(at+Vector3(way.x*out,.35+.55*age,way.y*out*.9+(1.6 if front else .2)),wide*(.50 if front else .40),age/(1.15+.25*sin(j*2.7)),fposmod(id+j*.31,1),Color(.90,.82,.72))
 if front: return
 for j in 4:
  var late:=age-.16-.07*j
  if late>0: puff(at+UP*wide*(1.05+.55*late+.16*j)+Vector3(sin(j*2.4+id*5)*wide*.42,0,.6),wide*.66,late/1.25,fposmod(id+j*.43,1),Color(.25,.21,.21))

# half: how far from its middle the squad had to clear.
func scar(at:Vector3,when:float,wide:float,half:=-1.0):
 if scars.size()>=24: scars.pop_front()
 scars.append([at,when,wide,scars.size()%2==1,half if half>0 else wide*.5])

# spot turns a battle place into metres. titan: his body. grown: how large he
# stands.
var ring_ink:ShaderMaterial
func lights_clock(now:float): ring_ink.set_shader_parameter("clock",now)

func sync(b:Battle,spot:Callable,titan,grown:float):
 used=0
 ringed=0
 covers.clear()
 fires.clear()
 threats.clear()
 alarm=0.0
 beam_x=INF
 if b.time<seen: scars.clear()
 seen=b.time
 while not scars.is_empty() and b.time-scars[0][1]>SCAR: scars.pop_front()
 for s in scars:
  var age:float=b.time-s[1]
  if age<0: continue
  lay(s[0],s[2]*1.02,s[2]*.86,picture(CRATER),Color(1,1,1,1-smoothstep(SCAR-.9,SCAR,age)),.05)
  lay(s[0],s[2]*2.0,s[2]*1.9,Color(-1,3,0,0),Color(1,.50,.16,.95*(1-smoothstep(.05,.75,age))),.07)
  burn(s[0],s[2]*1.5,1.7*exp(-age*3.0)*smoothstep(0,.03,age+.012))
 if b.boss>0 and b.special_on and b.stage==0:
  match b.special.kind:
   "missiles": rain(b,spot,[titan.pod(-1),titan.pod(1)],grown)
   "laser": sweep(b,titan.eye(),grown)
   "volley": volley(b,spot,titan,grown)
 if b.artillery(): single(b,spot,titan,grown)
 # Far blasts first, so the near ones cover them.
 for s in scars:
  # The bite of the impact: a short warm glow on the spot, never the screen.
  var age:float=b.time-s[1]
  if age>=0 and age<.22: stand(s[0]+UP*s[2]*.5+Vector3(0,0,1),s[2]*3.4,s[2]*3.4,0,Color(-1,3,0,0),Color(1,.80,.46,1-age/.22))
 for s in scars:
  if b.time>=s[1]: dust(s[0],s[2],b.time-s[1],fposmod(s[0].x*.37,1.0),false)
 for s in scars:
  blast(s[0]+Vector3(0,0,1.2),s[2]*2.0,b.time-s[1],s[3])
  if b.time>=s[1]: dust(s[0],s[2],b.time-s[1],fposmod(s[0].x*.37,1.0),true)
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
func sweep(b:Battle,eye:Vector3,grown:float):
 var cycle=b.special
 if cycle.zones.is_empty(): return
 var r:Rect2=cycle.zones[0].rect
 var ahead:bool=cycle.safe_y<r.position.y
 var top:=Battle.depth(r.position.y-(0 if ahead else 40))
 var low:=Battle.depth(r.end.y+(24 if ahead else 8))
 var middle:=Vector3(0,0,(top+low)*.5)
 var clock:=fposmod(b.time,60.0)
 if cycle.phase==cycle.Phase.WARNING:
  var f:float=cycle.warning()
  var gone:float=(cycle.warned-cycle.ticks_left)/60.0
  mark(middle,EDGE*2,low-top,Color(-1,5,f,clock),Color(RED,smoothstep(0,.12,f)*lerpf(.62,1,beat(gone,cycle.warned/60.0))))
  cover(middle,Vector2(EDGE,(low-top)*.5),true,smoothstep(0,.12,f))
  alarm=gone
  # The visor gathers light until it is almost white.
  var glow:=grown*lerpf(.3,3.2,f*f)*(1+.10*sin(b.time*38))
  stand(eye,glow*1.5,glow*1.5,0,Color(-1,3,0,0),Color(1,.10,.06,.35+.6*f))
  stand(eye,glow*.55,glow*.55,0,Color(-1,3,0,0),Color(1,.86,.78,f))
  return
 var go:float=cycle.striking()
 var x:=lerpf(-EDGE,EDGE,go)
 var hit:=Vector3(x,.1,middle.z)
 mark(middle,EDGE*2,low-top,Color(-1,5,1,clock),Color(RED,.55*(1-go)))
 cover(middle,Vector2(EDGE,(low-top)*.5),true,1-go)
 alarm=9.0
 beam_x=x
 # The road burns where it has been.
 var seconds:float=1.3
 for k in 13:
  var at:=-EDGE+EDGE*2*(k+.5)/13
  var age:=(go-(k+.5)/13)*seconds
  if age<0: continue
  lay(Vector3(at,0,middle.z),2.8,(low-top)*.55,Color(-1,0,1,0),Color(1,1,1,.8),.05)
  lay(Vector3(at,0,middle.z),5,(low-top)*1.2,Color(-1,3,0,0),Color(1,.40,.10,.55*(1-smoothstep(.3,1.0,age))),.07)
  blast(Vector3(at,0,middle.z+.8),4.6+.8*sin(k*2.4),age*1.15,k%2==1)
 beam(eye,hit,1.15*grown,clock,RED)
 burn(hit,7.0,1.3)
 stand(eye,grown*4.2,grown*4.2,0,Color(-1,3,0,0),Color(1,.16,.10,.9))
 stand(eye,grown*1.5,grown*1.5,0,Color(-1,3,0,0),Color(1,.92,.86,1))
 stand(hit+UP*.6,6.5,6.5,0,Color(-1,3,0,0),Color(1,.62,.25,.9))
 stand(hit+UP*.5,2.6,2.6,0,Color(-1,3,0,0),Color(1,.97,.86,1))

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
