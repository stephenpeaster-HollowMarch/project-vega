extends RefCounted

# The Dreadnought's second round, played from film: he goes down, rises, roars
# and fights on with the sword that grew out of his broken arm. Battle time
# leads. The film waits for it, so a pause or a slow phone never lets a blow
# land before or after the picture shows it.
const Battle=preload("res://src/battle.gd")
const RATE:=24.0
# The raised pose he holds until the mark on the road runs out, and the blow.
const HOLD:={"chop":26/RATE,"sweep":28/RATE}
const BLOW:={"chop":36/RATE,"sweep":31/RATE}
const SWING:=14/RATE # how long the blade takes from one side of the road to the other
const STAMP:=.95 # seconds he paws the road before he charges
const RUSH:=.34 # how long the charge itself takes
const BACK:=1.5
var clips:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://stage/sword.json"))
var parent:Node3D
var players:={}
var fresh:={}
var quad:=MeshInstance3D.new()
var paint:=ShaderMaterial.new()
var shown:="" # what is on screen
var wanted:=""
var last:=-1.0
var held:=false
var forward:=0.0 # 0 at his place, 1 at the front line
var aside:=0.0 # metres toward the lane he strikes
# HE KEEPS HIS SHIELD ON while he strikes, and once it is broken the empty clamp
# stays on his arm (Stephen, December 30, number 116 and 126). Same lengths and
# the blow on the same picture as in the old films, so no rule changes.
static var armed:=true
const WITH_SHIELD:={"chop":"chops","sweep":"sweeps","charge":"march","wait":"guard"}
const WITH_CLAMP:={"chop":"chopc","sweep":"sweepc","charge":"chargec","wait":"waitc"}
func dressed(b,name:String)->String:
 if not armed or not b.warded: return name
 return (WITH_SHIELD if b.ward==Battle.Ward.UP else WITH_CLAMP).get(name,name)
func strikes(name:String,kind:String)->bool: return name==kind or name==WITH_SHIELD[kind] or name==WITH_CLAMP[kind]
# Chop and charge land in the middle of the troops: he lunges right into them,
# the blade lies over them, blade and bodies stand still for a blink, the nearest
# fly first, and the camera glances over so she and the blow are both in view.
# His yes with the video, December 31: "Yes, put it in". Off: the staging until then.
static var lands:=true
const STILL:={"chop":.12,"charge":.07}
const TOUCH:=31/RATE # when the blade is really in the ground
func blow_of(kind:String)->float: return TOUCH if lands and kind=="chop" else BLOW[kind]
var glance:=0.0 # 0 the camera is with her, 1 halfway to the lane he strikes
const LUNGE:=.7
# HE HAS A SOLID BODY once his shield is broken (Stephen, January 1, 185): stands, walks, sweeps, chops and charges are
# no films any more but the whole of him in movement (body.gd). Rising, the breaking shield and the kneel stay films.
# The battle carries the switch (b.solid), so old recordings look as they did. OFF until he has seen it and said yes.
var solid:=false
const BODY:=["kneel","waitc","chopc","sweepc","chargec"]
const LONG_RUSH:=.52 # his charge is a run now, not a shove
var body:RefCounted
func rush()->float: return LONG_RUSH if solid and bare else RUSH
var bare:=false # no shield on his arm
func there()->bool: return quad.visible or body!=null and body.visible()
func inks()->Array: return [paint]+(body.inks() if body else [])
const HOP:=.085 # how high he leaps in the lunge, in his heights
var hop:=0.0
const LEAP:=.24 # seconds of the lunge that goes with the sweep
const BACKS:=1.30 # when he leaps back, on the clock of step()
const HEAVY:=.45 # seconds after a blow at its own speed, then QUICK
const QUICK:=2.3
const BENT:=.30 # seconds the blade is seen in the road after a chop
const RISES_FROM:=60.5/24 # where in the film of the chop he starts to come up
const RISES_TO:=70.0/24 # and where he stands
var rate:=1.0 # how fast the film has to run now
var over:=0.0
var edge:=MeshInstance3D.new()
var edge_paint:=ShaderMaterial.new()

func _init(on:Node3D):
 parent=on
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for uv in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
  st.set_uv(uv)
  st.set_uv2(Vector2(1,0))
  st.add_vertex(Vector3(uv.x-.5,1-uv.y,0))
 # He himself in two parts, above and below the height of his soles: z tells which corners lie at the fold.
 for uv in [Vector3(0,0,0),Vector3(1,0,0),Vector3(0,.5,1),Vector3(0,.5,1),Vector3(1,0,0),Vector3(1,.5,1),Vector3(0,.5,1),Vector3(1,.5,1),Vector3(0,1,0),Vector3(0,1,0),Vector3(1,.5,1),Vector3(1,1,0)]:
  st.set_uv(Vector2(uv.x,uv.y))
  st.set_uv2(Vector2(0,uv.z))
  st.add_vertex(Vector3(uv.x-.5,1-uv.y,0))
 quad.mesh=st.commit()
 quad.custom_aabb=AABB(Vector3(-14,-2,-10),Vector3(28,24,20))
 paint.shader=preload("res://stage/sword.gdshader")
 quad.material_override=paint
 quad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 quad.hide()
 parent.add_child(quad)
 var one:=SurfaceTool.new()
 one.begin(Mesh.PRIMITIVE_TRIANGLES)
 for uv in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
  one.set_uv(uv)
  one.add_vertex(Vector3(uv.x-.5,1-uv.y,0))
 edge.mesh=one.commit()
 edge.custom_aabb=quad.custom_aabb
 edge_paint.shader=preload("res://stage/sword_edge.gdshader")
 edge_paint.render_priority=3
 edge.material_override=edge_paint
 edge.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 edge.hide()
 parent.add_child(edge)

# He stays himself when she loses, too.
static func due(b)->bool: return b.second_wind and b.stage==0 and b.boss>0 and b.result!="Bridge secured"

func active(b)->bool: return due(b) and b.bout!=Battle.Bout.GUNS

# One film at a time while he still fights with his guns, so nothing has to
# load at the moment he falls.
func prepare(b):
 if not due(b):
  if b.stage>0 or b.boss<=0 or b.time<1: drop()
  return
 for name in needed(b):
  if players.has(name): continue
  var player:=VideoStreamPlayer.new()
  player.stream=load("res://stage/sword_%s.ogv"%name)
  player.loop=name in ["wait","charge","guard","march","waitc","chargec"]
  player.volume_db=-80
  player.modulate=Color(1,1,1,0)
  player.mouse_filter=Control.MOUSE_FILTER_IGNORE
  player.size=Vector2(8,8)
  parent.add_child(player)
  players[name]=player
  fresh[name]=true
  return
 # His body is made and drawn once as a speck while he still fights with his guns, not when it is first needed.
 if b.solid and armed:
  if body==null:
   make_body()
   return
  if warmed<3 and not active(b):
   warmed+=1
   body.parent.position=parent.world(270,600)
   body.parent.scale=Vector3.ONE*.004
   body.parent.show()
   return
  if warmed==3 and not body.shown():
   warmed=4
   body.hide()
 if rehearsal<REHEARSE and not active(b): rehearse(needed(b)[0],b)

# The first picture of a film is the dear one: the player starts, the picture
# goes to the graphics chip, two programs run for the first time. So it happens
# as a speck behind the crowd while he still fights with his guns, not when he falls.
const REHEARSE:=5
var rehearsal:=0
func rehearsing()->bool: return rehearsal>0 and rehearsal<REHEARSE
func rehearse(name:String,_b):
 rehearsal+=1
 var player:VideoStreamPlayer=players[name]
 if rehearsal==1:
  fresh.erase(name)
  player.play()
 var film:Texture2D=player.get_video_texture()
 if rehearsal>=REHEARSE:
  player.stop()
  return
 if film==null: return
 for ink in [paint,edge_paint]:
  ink.set_shader_parameter("film",film)
  ink.set_shader_parameter("plain",film)
  ink.set_shader_parameter("box",Vector4(-.02,0,.04,.04))
 for card in [quad,edge]: card.position=parent.world(270,600)

var warmed:=0
func warming()->bool: return warmed>0 and warmed<4 # the bridge leaves it visible so long (found by Codex: it was hidden again at once)
func make_body():
 var place:=Node3D.new()
 parent.add_child(place)
 body=preload("res://stage/body.gd").new(place,parent.BOSS_HEIGHT,preload("res://stage/body.gd").painted("res://stage/body_skin.jpg"))
 body.hide()

# His blade lights the road, the squad and her.
func blade_light(_b,_spot):
 if not body or not body.visible(): return
 var line:Array=body.blade_line()
 parent.siege.shine(line[0],line[1],tall_now*.42,.62,Color(1,.50,.18))

func drop():
 if body: body.hide()
 quad.hide()
 edge.hide()
 shown=""
 wanted=""
 forward=0
 hop=0
 aside=0
 rehearsal=0
 if players.is_empty(): return
 # The material outlives the players. Both samplers hold the last video frame.
 paint.set_shader_parameter("film",null)
 paint.set_shader_parameter("plain",null)
 edge_paint.set_shader_parameter("film",null)
 edge_paint.set_shader_parameter("plain",null)
 for name in players: players[name].queue_free()
 players.clear()
 fresh.clear()

func length(name:String)->float: return clips[name].frames/RATE

# With the shield he rises on another film, and has four more.
const SHIELDED:=["rise2","guard","march","chop","sweep","charge","wait","lift","drop","shatter"]
const PLAIN:=["rise","wait","chop","sweep","charge"]
const SOLID:=["rise2","guard","march","chops","sweeps","shatter"] # the rest he does with his own body
const ARMED:=["rise2","guard","march","chops","sweeps","shatter","kneel","waitc","chopc","sweepc","chargec"]
func needed(b)->Array: return ((SOLID if b.solid else ARMED) if armed else SHIELDED) if b.warded else PLAIN

func behind_shield(b)->bool: return b.warded and shown in ["guard","march","chops","sweeps"]
var at_feet:=Vector3.ZERO
var tall_now:=1.0

func ward_film(b)->Array:
 var gone:float=b.down_for()
 if gone<length("rise2")-.06: return ["rise2",gone]
 if b.aiming():
  if b.shattering(): return ["shatter",b.sights-b.spot_hit]
  return ["guard",-1.0]
 if b.ward==Battle.Ward.BROKEN and not b.duels: # there the film showed it already
  var since:float=Battle.SIGHTS_OUT+b.time-b.ward_at
  if since<length("shatter")-.06: return ["shatter",since]
 if b.ward==Battle.Ward.UP and not armed:
  if b.special_on:
   if b.special.phase==b.special.Phase.WARNING and warned_for(b)<length("drop"): return ["drop",warned_for(b)]
  elif b.shield_held(): return ["march" if b.boss_y<Battle.LINE-1 else "guard",-1.0]
  elif b.raised_at()-b.time<length("lift"): return ["lift",length("lift")-(b.raised_at()-b.time)]
 return []
func warned_for(b)->float: return (b.special.warned-b.special.ticks_left)/60.0

# Which film, and where in it. A place of -1 means it simply runs.
func choose(b)->Array:
 rate=1.0
 var pick:=plain_choice(b)
 return [dressed(b,pick[0]),pick[1]]
func plain_choice(b)->Array:
 # The shield is gone: he kneels where it threw him, and gets up again. The first picture
 # waits behind the end of the duel, so he never stands there with the shield once more.
 if armed and b.beaten_back(): return ["kneel",clampf(b.time-b.ward_at,0,length("kneel")-.06)]
 if armed and b.keen and b.dueling() and b.duel.part>=b.duel.Part.BROKEN: return ["kneel",0.0]
 var gone:float=b.down_for()
 var lowered:=0.0
 if b.warded:
  var film:=ward_film(b)
  if not film.is_empty(): return film
  if b.ward==Battle.Ward.UP and not armed: lowered=length("drop")
 elif gone<length("rise")-.06: return ["rise",gone]
 var cycle=b.special
 if b.special_on and cycle and cycle.phase==cycle.Phase.WARNING:
  var left:float=cycle.ticks_left/60.0
  var been:float=maxf(0,(cycle.warned-cycle.ticks_left)/60.0-lowered)
  if cycle.kind=="charge": return ["charge" if left<STAMP else "wait",-1.0]
  if left>blow_of(cycle.kind)-HOLD[cycle.kind]:
   # With a short warning he draws back faster, he never skips pictures.
   if b.keen:
    var room:float=maxf(.2,cycle.warned/60.0-(blow_of(cycle.kind)-HOLD[cycle.kind]))
    rate=maxf(1,HOLD[cycle.kind]/room)
    return [cycle.kind,minf(been*rate,HOLD[cycle.kind])]
   return [cycle.kind,minf(been,HOLD[cycle.kind])]
  return [cycle.kind,blow_of(cycle.kind)-left]
 var since:float=b.time-b.special_at
 if cycle and b.swords() and b.special_at>b.down_at and since>=0:
  if cycle.kind=="charge":
   if since<(BACK if not b.keen else .85): return ["charge",-1.0]
  else:
   if lands and cycle.kind=="chop": since=maxf(0,since-STILL.chop)
   # The blow is seen in full, then he is up again at twice the speed.
   if b.keen and cycle.kind=="chop":
    # The film rests in the bend for seventeen pictures and rises in three. So: quickly through the rest, which
    # nobody can see, and the rise at its own pace. He is up before the next blow may begin (UPRIGHT in battle.gd).
    if since>BENT:
     var rest:float=(RISES_FROM-blow_of("chop")-BENT)/3.3
     var into:float=since-BENT
     if into<rest:
      rate=3.3
      since=BENT+into*3.3
     else:
      var up:float=(RISES_TO-RISES_FROM)/1.25
      rate=1.25 if into-rest<up else QUICK
      since=RISES_FROM-blow_of("chop")+minf(into-rest,up)*1.25+maxf(0,into-rest-up)*QUICK
   elif b.keen and since>HEAVY:
    since=HEAVY+(since-HEAVY)*QUICK
    rate=QUICK
   if blow_of(cycle.kind)+since<length(cycle.kind)-.06: return [cycle.kind,blow_of(cycle.kind)+since]
 return ["charge" if b.boss_y<Battle.LINE-1 and gone>Battle.DOWN_TIME+Battle.WALKS_AFTER else "wait",-1.0]

# How far he leaves his place, and to which side.
func step(b):
 var cycle=b.special
 solid=b.solid
 bare=b.warded and b.ward==Battle.Ward.BROKEN
 forward=0
 hop=0
 aside=0
 over=0
 glance=0
 if b.beaten_back():
  # Thrown back onto his knee: he comes sliding into his place, and there he gets up. No gliding while his feet stand.
  var hurt:float=b.time-b.ward_at
  forward=.34*pow(1-clampf(hurt/.42,0,1),3)
  return
 if not b.swords() or not cycle: return
 var since:float=b.time-b.special_at
 var warn:bool=b.special_on and cycle.phase==cycle.Phase.WARNING
 if not warn and (b.special_at<b.down_at or since>2.4): return
 var left:float=cycle.ticks_left/60.0 if warn else 0.0
 # Short warnings and a quick way back: the same path in less time.
 var long:float=cycle.warned/60.0
 var tight:=1.0 if not b.keen else clampf((long-.12)/1.1,.35,1.0)
 if b.keen and not warn: since=minf(since,HEAVY)+maxf(0,since-HEAVY)*1.8
 if not cycle.zones.is_empty() and cycle.kind!="sweep": lane=(cycle.zones[0].rect.get_center().x-270)*Battle.ACROSS
 match cycle.kind:
  "chop":
   var near:=smoothstep(.2*tight,1.0*tight,(cycle.warned-cycle.ticks_left)/60.0) if warn else 1-smoothstep(1.0,2.2,since)
   forward=.42*near
   aside=lane*near
   if lands:
    # The last step carries him into the crowd just as the blade comes down.
    forward=.42*near+.50*smoothstep(.30,.03,left) if warn else .92*(1-smoothstep(.85,1.9,since))
    # He stands while he lifts the blade, then he leaps with it, and leaps back. His feet never slide.
    if b.keen:
     var fly:float=1-clampf(left/.30,0,1) if warn else clampf((since-BACKS)/.36,0,1)
     near=fly if warn else 1-fly
     forward=.92*near
     hop=HOP*1.5*4*fly*(1-fly)
    aside=(lane+.4)*near
    over=smoothstep(.10,.0,left) if warn else 1-smoothstep(.60,.85,since)
    # Once the fire stands, blade and arm are both behind it. Before, the blade alone lay on top, without an arm.
    if b.keen and not warn: over=1-smoothstep(.05,.14,since)
    glance=smoothstep(.75,.25,left) if warn else 1-smoothstep(.75,1.5,since)
  "sweep":
   forward=LUNGE*(smoothstep(.35*tight,1.1*tight,(cycle.warned-cycle.ticks_left)/60.0) if warn else 1-smoothstep(1.0,1.9,since))
   # He stands like a rock while he draws back, and throws himself forward only with the blow:
   # sliding slowly on stiff legs looked like ice.
   # He leaps, he never slides: while he moves his feet are in the air.
   if b.keen:
    var way:float=1-clampf(left/LEAP,0,1) if warn else clampf((since-BACKS)/.36,0,1)
    forward=LUNGE*(way if warn else 1-way)
    hop=HOP*4*way*(1-way)
   # The blade lies over the troops for as long as it is down among them.
   over=0.0 if warn else smoothstep(0,.05,since)*(1-smoothstep(SWING+.25,SWING+.45,since) if not b.keen else 1-smoothstep(BACKS-.15,BACKS+.1,since))
  "charge":
   aside=lane*(1-smoothstep(rush(),STAMP,left) if warn else 1-smoothstep(.5,BACK,since))
   forward=pow(1-clampf(left/rush(),0,1),1.6)*.94 if warn else .94*(1-smoothstep(.35,BACK,since))
   if lands:
    # He ploughs on through the front rows before he stops.
    forward=pow(1-clampf(left/rush(),0,1),1.6) if warn else lerpf(1.0,1.18,smoothstep(0,.16,since))*(1-smoothstep(.6,BACK+.2,since))
    glance=smoothstep(.85,.35,left) if warn else 1-smoothstep(.75,1.5,since)
   if solid and bare and not warn:
    # His own body: he rams through, tears his head up, and leaps back in one go. No gliding.
    var fly:=clampf((since-.74)/.56,0,1)
    forward=lerpf(1.0,1.10,smoothstep(0,.16,since))*(1-smoothstep(0,1,fly))
    aside=lane*(1-smoothstep(0,1,fly))
    hop=HOP*1.5*4*fly*(1-fly)
var lane:=0.0

# at: where his feet are. tall: his height in metres.
func show(b,at:Vector3,tall:float):
 var pick:=choose(b)
 at_feet=at
 tall_now=tall
 if solid and pick[0] in BODY:
  if body==null: make_body()
  quad.hide()
  edge.hide()
  shown=""
  wanted=""
  body.show(b,at,tall,self,parent.leader())
  return
 if body: body.hide()
 if not players.has(pick[0]): return
 # In slow motion the battle clock hardly moves, the clock of the spots does.
 var frozen:bool=b.time+b.sights==last
 last=b.time+b.sights
 var player:VideoStreamPlayer=players[pick[0]]
 if wanted!=pick[0]:
  wanted=pick[0]
  if not fresh.erase(pick[0]): player.stop()
  player.play()
  player.speed_scale=1.0
 var place:float=player.stream_position
 if pick[1]<0:
  player.paused=frozen
  player.speed_scale=.34 if b.aiming() else 1.0
 else:
  if not player.is_playing(): player.play()
  player.paused=frozen and place>.03 or place>pick[1]+.03
  if pick[1]-place>.6: player.stream_position=pick[1]
  else: player.speed_scale=clampf(rate+(pick[1]-place)*(3.0 if rate==1 else 5.0),1.0,2.5 if rate==1 else 3.4)
 # The last picture stays until the new film has its first one.
 if shown!=wanted and (shown=="" or place>.03):
  if shown!="" and players.has(shown):
   var previous:VideoStreamPlayer=players[shown]
   previous.stop()
   # The handoff already rewound this loop. A pending, interrupted switch
   # never reaches this point, so it still resets on the next request.
   if previous.loop: fresh[shown]=true
  shown=wanted
 var film:Texture2D=players[shown].get_video_texture()
 if film==null: return
 paint.set_shader_parameter("film",film)
 paint.set_shader_parameter("plain",film)
 var c:Dictionary=clips[shown]
 # His soles thin out only while the dust of the blow really lies there, never before it.
 var struck:float=b.time-b.special_at
 var dusty:float=smoothstep(.0,.08,struck)*(1-smoothstep(.9,1.3,struck)) if lands and strikes(shown,"chop") and not b.special_on and not b.keen else 0.0
 paint.set_shader_parameter("dust",dusty)
 paint.set_shader_parameter("hop",hop*tall)
 paint.set_shader_parameter("box",Vector4(c.left*tall,(c.top-c.high)*tall,c.wide*tall,c.high*tall))
 paint.set_shader_parameter("burn",maxf(0,1-b.down_for()/.22)*.9)
 quad.position=at
 quad.show()
 edge.visible=over>.001
 if edge.visible:
  edge.position=at
  edge_paint.set_shader_parameter("film",film)
  edge_paint.set_shader_parameter("plain",film)
  edge_paint.set_shader_parameter("box",paint.get_shader_parameter("box")+Vector4(0,hop*tall,0,0))
  edge_paint.set_shader_parameter("over",over)
  edge_paint.set_shader_parameter("dust",1.0 if strikes(shown,"chop") else 0.0)

# HE KNEELS: dust where he comes sliding in, a glowing crack where he rams the blade into the road and leans on
# it, sparks at it, and a burst of dust as he stamps back onto his foot. Nothing ever lies in front of a limb.
const TIP:=Vector2(-.287,-.07) # places on him, in his heights from the middle of his feet
const PLANT:=Vector2(-.17,0)
const DRAWN:=1.67 # seconds: he pulls the blade out of the road
const STAMPS:=2.24 # his foot comes down (main.gd shakes the picture at the same moment)
# The lunge lands: dust to both sides of his feet, low, never over the legs.
func lunge_dust(b,_spot):
 var cycle=b.special
 if not b.keen or not cycle or cycle.kind!="sweep" or b.special_on or b.special_at<b.down_at or not there(): return
 var since:float=b.time-b.special_at
 if since<0 or since>HEAVY+(BACKS+.36-HEAVY)/1.8+.8: return
 for k in 12:
  var side:=-1.0 if k%2 else 1.0
  var far:float=.10+.05*(k/2)*(.4+.6*minf(1,since/.3))
  parent.siege.puff(at_feet+Vector3(side*(.17+far*.5)*tall_now,(.010+.006*(k%3))*tall_now,.25),tall_now*(.06+.012*(k%4)),(since-k*.010)/.62,fposmod(k*.37,1.0))
  # And once more where he lands from the leap back.
  parent.siege.puff(at_feet+Vector3(side*(.17+far*.4)*tall_now,(.010+.006*(k%3))*tall_now,.25),tall_now*(.05+.010*(k%4)),(since-(HEAVY+(BACKS+.36-HEAVY)/1.8)-k*.010)/.55,fposmod(k*.53,1.0))

var planted:=Vector3.ZERO
func kneel_dust(b,_spot):
 var own:bool=body!=null and body.visible()
 if not b.beaten_back() or not quad.visible and not own: return
 var now:float=b.time-b.ward_at
 var tall:=tall_now
 var siege=parent.siege
 # A place on the drawing, as a place on the road: lower in the picture is nearer to us.
 var road:=func(p:Vector2)->Vector3: return at_feet+Vector3(p.x*tall,0,-p.y*tall/sin(siege.TILT))
 for k in 12:
  # He slides in: the dust stays where his feet grind over the road, beside them and behind.
  var side:float=(-1.0 if k%2 else 1.0)
  siege.puff(at_feet+Vector3(side*(.30+.03*(k%5))*tall,(.02+.015*(k%3))*tall,-.3),tall*(.10+.02*(k%3)),(now-k*.030)/.8,fposmod(k*.37,1.0))
 # The leg that lies on the road has its shadow under it, until he lifts it.
 if not own: siege.lay(road.call(Vector2(-.37,.088)),tall*.62,tall*.42,Color(-1,0,.55,0),Color(1,1,1,1-smoothstep(DRAWN+.1,DRAWN+.45,now)),.05)
 var spot:Vector3=road.call(TIP+Vector2(.004,.034))
 if own:
  # where his blade really stands in the road
  if now<DRAWN-.1 or planted==Vector3.ZERO: planted=body.blade_line()[1]
  spot=Vector3(planted.x,at_feet.y,planted.z)
 var hot:=smoothstep(.1,.25,now)*(1-smoothstep(DRAWN,DRAWN+.6,now))
 var left:=smoothstep(.1,.2,now)*(1-smoothstep(DRAWN+.1,DRAWN+.5,now))
 if left>.01: siege.lay(spot,tall*.10,tall*.17,siege.picture(siege.CRATER),Color(1,1,1,left),.05)
 if hot>.01:
  var beat:=.85+.15*sin(now*31)*sin(now*19)
  siege.lay(spot,tall*.20,tall*.34,Color(-1,3,0,0),Color(1,.52,.14,.95*hot*beat),.08)
  siege.burn(spot,4.0,.7*hot*beat)
 if now<DRAWN:
  for k in 5:
   var life:=fposmod(now*1.9+k*.21,1.0)
   var way:=Vector2(sin(k*12.9+floorf(now*1.9+k*.21)*3.1),1.0)
   siege.needle(spot+Vector3(way.x*.10*life*tall,(.02+.16*life*(1-life*.7))*tall,.1),way,tall*.010,tall*.045*(1-life),Color(1,.66,.25,1-life))
 # His foot comes down: a low ring of dust round the sole, nothing in front of the leg.
 for k in 10:
  siege.puff((at_feet if not own else body.sole("Right"))+Vector3(((PLANT.x if not own else 0.0)+.030*(k-4.5))*tall,.012*tall,.25),tall*(.07+.015*(k%3)),(now-STAMPS-k*.012)/.6,fposmod(k*.43,1.0))
