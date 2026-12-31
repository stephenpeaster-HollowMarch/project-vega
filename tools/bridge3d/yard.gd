extends RefCounted

# The Thresher's big set. Twin saws: he holds them out spinning, throws them and
# they roll down two lanes, cutting the road. Furnace blast: his belly opens and
# half the deck burns. Bull charge: he scrapes the ground, runs his lane down,
# rams the road and walks back to his post.
const Battle:=preload("res://src/battle.gd")
const Siege:=preload("res://stage/siege.gd")
const MOST:=48
const THROW:=.46 # seconds before the blow at which the saws leave his hands
const ROLL_ON:=.55 # and how long they roll on behind her
const RADIUS:=2.7
const LAYERS:=5
const NEAR:=.74 # he would fill the whole screen up close
const RUN:=.50 # seconds he needs to reach her
const STUCK:=.62
const HOME:=1.95
const DIES:=.7 # how long the fire takes to go out
var siege
var thresher
var batch:=MultiMesh.new()
var node:=MultiMeshInstance3D.new()
var steel:=MultiMesh.new()
var steel_node:=MultiMeshInstance3D.new()
var used:=0
var plates:=0
var cuts:=[{},{}] # the glowing groove of each saw: from, to, when
var rolling:=[] # lanes of the last throw
var thrown_at:=-10.0
# His furnace breathes the same drawn fire as her fire upgrade (stage/jet.gd).
# Off until Stephen has seen it.
static var drawn:=true
var furnace:RefCounted
var world:Node3D
var flames:=[] # middle, half width, when it began, when it ended
var rammed:=Vector3.ZERO
var ram_at:=-10.0
var noted:=-10.0
var seen:=-10.0
var cleared:=false
var post:=Vector3.ZERO

func _init(parent:Node3D,effects,boss):
 siege=effects
 thresher=boss
 world=parent
 if drawn: furnace=preload("res://stage/jet.gd").new(parent)
 siege.guests.append(perform)
 var ink:=ShaderMaterial.new()
 ink.shader=preload("res://stage/hive.gdshader")
 ink.set_shader_parameter("sheet",preload("res://stage/yard.png"))
 ink.render_priority=1
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_colors=true
 batch.use_custom_data=true
 batch.mesh=siege.batch.mesh
 batch.instance_count=MOST
 batch.visible_instance_count=0
 node.multimesh=batch
 node.material_override=ink
 var skin:=ShaderMaterial.new()
 skin.shader=preload("res://stage/blade.gdshader")
 skin.set_shader_parameter("sheet",preload("res://stage/yard.png"))
 steel.transform_format=MultiMesh.TRANSFORM_3D
 steel.use_custom_data=true
 steel.mesh=siege.batch.mesh
 steel.instance_count=LAYERS*2
 steel.visible_instance_count=0
 steel_node.multimesh=steel
 steel_node.material_override=skin
 for thing in [node,steel_node]:
  thing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  thing.custom_aabb=siege.node.custom_aabb
  parent.add_child(thing)

static func cell(x:float,y:float,w:float,h:float)->Color: return Color((x+2)/2048,(y+2)/1024,(w-4)/2048,(h-4)/1024)
static func fire(i:int)->Color: return cell((i%6)*320,(i/6)*184,320,184)
static func jet(i:int)->Color: return cell(i*200,368,200,230)
static func sparks(i:int)->Color: return cell(i*200,598,200,174)

func card(at:Vector3,wide:float,tall:float,angle:float,cut:Color,tint:=Color.WHITE):
 if used>=MOST or tint.a<=.01: return
 var right:=Vector3.RIGHT*cos(angle)+Siege.UP*sin(angle)
 var up:=Siege.UP*cos(angle)-Vector3.RIGHT*sin(angle)
 batch.set_instance_transform(used,Transform3D(Basis(right*wide,up*tall,Siege.LENS),at))
 batch.set_instance_color(used,tint)
 batch.set_instance_custom_data(used,cut)
 used+=1

# A real disc: painted on both sides, five sheets thick. axle is its axis.
func blade(at:Vector3,axle:Vector3,radius:float,spin:float):
 if plates+LAYERS>steel.instance_count: return
 axle=axle.normalized()
 var right:=Vector3.UP.cross(axle).normalized()
 var up:=axle.cross(right)
 var a:=right*cos(spin)+up*sin(spin)
 var b:=up*cos(spin)-right*sin(spin)
 for k in LAYERS:
  var off:=(k/(LAYERS-1.0)-.5)*radius*.11
  steel.set_instance_transform(plates,Transform3D(Basis(a*radius*2,b*radius*2,axle),at+axle*off))
  steel.set_instance_custom_data(plates,Color(1.0 if k==0 or k==LAYERS-1 else .35,spin,0,0))
  plates+=1

func spray(at:Vector3,size:float,now:float,id:int,tint:=Color.WHITE,angle:=0.0):
 card(at+Siege.UP*size*.34*cos(angle)+Vector3(0,0,.3),size*200/174,size,angle,sparks(int(now*22+id*3)%8),tint)

func perform(b:Battle,spot:Callable):
 if b.time<seen:
  cuts=[{},{}]
  rolling.clear()
  flames.clear()
  ram_at=-10.0
 seen=b.time
 # Clear the previous frame once when leaving the yard. Keep tracking
 # time outside it so a replay restart still resets the attack history.
 var active:=b.stage==2 and b.yard
 if not active and cleared: return
 cleared=not active
 if furnace: furnace.begin()
 used=0
 plates=0
 if active:
  var cycle=b.special
  if b.works() and b.boss>0 and cycle and b.special_stage==2 and b.special_on and cycle.serial>0:
   var gone:float=(cycle.warned-cycle.ticks_left)/60.0
   var left:float=cycle.ticks_left/60.0
   var waits:bool=cycle.phase==cycle.Phase.WARNING
   match cycle.kind:
    "blades": hold(b,gone,left,waits)
    "blast": stoke(b,spot,gone,left,waits)
    "ram": scrape(b,gone,left,waits)
  roll(b,spot)
  burn(b,spot)
  for cut in cuts:
   if cut.is_empty() or b.time-cut.when>1.8: continue
   var cool:float=1-(b.time-cut.when)/1.8
   siege.spill(cut.from,cut.to,2.2,cool)
   siege.spill(cut.from,cut.to,.7,cool*cool)
 if furnace: furnace.finish()
 batch.visible_instance_count=used
 node.visible=used>0
 steel.visible_instance_count=plates
 steel_node.visible=plates>0

# Held out to both sides, faster and faster, throwing sparks.
func hold(b:Battle,gone:float,left:float,waits:bool):
 if not waits: return
 var grow:=smoothstep(.12,.62,gone)
 if grow<=0: return
 var turn:=b.time*lerpf(5,26,smoothstep(.2,1.6,gone))
 if left<=THROW:
  if thrown_at<b.time-1.5:
   thrown_at=b.time-(THROW-left)
   rolling=[]
   for zone in b.special.zones: rolling.append(zone.rect.get_center().x)
   rolling.sort()
  return
 for side in [-1,1]:
  var hand:Vector3=thresher.hand(side)
  var r:=RADIUS*grow
  var at:=hand+Vector3(side*r*.55,0,.5)
  blade(at,Vector3(side*.28,.10,1),r,-side*turn)
  if gone>.7: spray(at+Vector3(side*r*.55,-r*.72,.2),r*1.5,b.time,side+1,Color(1,1,1,smoothstep(.7,1.1,gone)*.85),-side*.8)

# From his hands down to the road, over her row and on past the lens.
func roll(b:Battle,spot:Callable):
 var age:float=b.time-thrown_at
 var active:float=b.special.YARD[0].active/60.0 if b.special else .7
 var total:=THROW+active+ROLL_ON
 if age<0 or age>total or rolling.size()<2: return
 for i in 2:
  var side:=-1 if i==0 else 1
  var x:float=rolling[i]
  # The rows must match the rules: the first row at the blow, the last as it ends.
  var row:float=lerpf(470,628,age/THROW) if age<THROW else lerpf(628,790,(age-THROW)/active) if age<THROW+active else lerpf(790,985,(age-THROW-active)/ROLL_ON)
  var ground:Vector3=spot.call(x,row)
  var fly:=smoothstep(0,.6,age/THROW)
  var hand:Vector3=thresher.hand(side)+Vector3(side*1.4,0,.5)
  var at:=hand.lerp(ground+Vector3(0,RADIUS*.84,0),fly)
  var axle:=Vector3(side*.28,.10,1).lerp(Vector3(1,.05*side,.36*side),fly)
  blade(at,axle,RADIUS,(age*24+i)*(1.0))
  if fly>=.98:
   var foot:=ground+Vector3(0,.15,.2)
   spray(foot,5.6,b.time,i,Color.WHITE,0)
   siege.stand(foot,3.0,2.2,0,Color(-1,3,0,0),Color(1,.75,.35,.9))
   siege.burn(ground,4.5,.9)
   if cuts[i].is_empty() or cuts[i].thrown!=thrown_at: cuts[i]={"from":ground,"thrown":thrown_at}
   cuts[i].to=ground
   cuts[i].when=b.time

# The belly glows, gulps air, and lets go.
func stoke(b:Battle,spot:Callable,gone:float,left:float,waits:bool):
 var belly:Vector3=thresher.focus()+Vector3(0,-.6,.8)
 var zone:Dictionary=b.special.zones[0] if b.special.zones.size() else {}
 if zone.is_empty(): return
 var middle:float=zone.rect.get_center().x
 if waits:
  var f:=clampf(gone/(gone+left),0,1)
  siege.gather(b,belly,.85,f,gone,left)
  # Smoke and flames out of his pipes.
  for k in 6:
   var t:=fposmod(gone*1.3+k/6.0,1)
   for side in [-1,1]: siege.puff(belly+Vector3(side*1.5+side*t*.8,3.6+4.5*t,-.6),1.1+1.6*t,t,fposmod(k*.31+side*.2,1),Color(.30,.26,.25))
  return
 var age:float=b.time-b.special_at
 if noted!=b.special_at:
  noted=b.special_at
  flames=[middle,zone.rect.size.x*.5,b.special_at,b.special_at+b.special.YARD[1].active/60.0]
 var out:=smoothstep(0,.16,age)*smoothstep(0,.14,left)
 var target:Vector3=spot.call(middle,735)+Vector3(0,1.0,0)
 siege.stand(belly,4.5*out,4.5*out,0,Color(-1,3,0,0),Color(1,.8,.4,1))
 siege.shine(belly,target,9,1.5*out)
 if furnace:
  furnace.pour(world,belly,target-Vector3(0,.4,0),age,left,b.time)
  return
 var tip:=belly.lerp(target,maxf(.15,smoothstep(0,.16,age)))
 var v:=tip-belly
 var flat:=Vector2(v.x,v.dot(Siege.UP))
 var angle:=flat.angle()+PI/2
 var long:=flat.length()*1.16
 # Nearer to the lens than the road under it, so nothing cuts the jet off.
 card((belly+tip)*.5+Vector3(0,0,1.5),long*.80*(.6+.4*out),long,angle,jet(int(b.time*20)%8),Color(1,1,1,out))

func burn(b:Battle,spot:Callable):
 if flames.size()<4: return
 var age:float=b.time-flames[2]
 var over:float=b.time-flames[3]
 if age<0 or over>DIES: return
 var dies:=smoothstep(0,DIES,over)
 var half:float=flames[1]
 if furnace: lick(b,spot,half)
 # Far rows first. The fire runs from under him towards the lens.
 for r in (0 if furnace else 4):
  var row:=[610.0,672.0,734.0,800.0][r] as float
  var lit:=smoothstep(0,.18,age-.05*r)
  if lit<=0: continue
  for k in 3:
   var x:float=flames[0]+(k-1)*half*.62+(half*.18 if r%2 else -half*.10)
   var at:Vector3=spot.call(clampf(x,flames[0]-half*.66,flames[0]+half*.66),row)
   var wide:=half*b.ACROSS*1.45
   var tall:=wide*184/320*(1.25+.18*sin(k*2.4+r))*lit*(1-dies)
   card(at+Siege.UP*tall*.49+Vector3(0,0,.1*k),(-wide if (k+r)%2 else wide),tall,0,fire(int(b.time*15+k*5+r*3)%12),Color(1,1,1,1-dies*dies))
 for r in 2: siege.burn(spot.call(flames[0],660+r*100),half*b.ACROSS*1.3,1.5*lerpf(1,0,dies))
 for k in 3:
  var t:=fposmod(b.time*.8+k/3.0,1)
  if age>.35: siege.puff(spot.call(flames[0]+(k-1)*half*.5,640)+Siege.UP*(5.0+6.0*t),2.6+2.2*t,.25+.75*t,fposmod(k*.37,1),Color(.34,.29,.28))

# Tongues of fire all over the burning strip, each its own.
func lick(b:Battle,spot:Callable,half:float):
 var first:=floorf(b.time*30.0)
 for k in 26:
  var n:=first-k
  var born:=n/30.0
  var u:=(b.time-born)/.80
  if u>1 or born<flames[2]+.08 or born>flames[3]: continue
  var luck:=[fposmod(n*.7549,1.0),fposmod(n*.5698,1.0),fposmod(n*.3247,1.0)]
  var at:Vector3=spot.call(flames[0]+(luck[0]-.5)*half*1.15,600.0+210.0*luck[1])
  var tall:=lerpf(3.8,6.2,luck[2])
  furnace.licks.append([at.z,at+Siege.UP*tall*.487,tall*(-1.0 if luck[2]>.5 else 1.0),tall,0.0,Color(.27+u*.729,0,0,1)])

# He scrapes the road with one foot, and steam shoots out of his pipes.
func scrape(b:Battle,gone:float,left:float,waits:bool):
 if not waits: return
 var foot:Vector3=thresher.place_of("RightFoot")
 for k in 3:
  var t:=fposmod(gone*2.0+k/3.0,1)
  if left>RUN: siege.puff(foot+Vector3(.2*k,.3+.8*t,-1.6*t),1.3+1.2*t,t,k*.31,Color(.85,.78,.70))
  for side in [-1,1]: siege.puff(thresher.focus()+Vector3(side*(1.4+2.6*t),2.6+1.8*t,-.4),.8+1.6*t,t,fposmod(k*.3+side*.1,1),Color(.95,.95,.97))
 if left>RUN: spray(foot+Vector3(0,.1,.3),2.6*absf(sin(gone*6.3)),b.time,1)
 else:
  # Every step of the run shakes loose a cloud.
  for k in 5: siege.puff(thresher.root.position+Vector3((k-2)*.9,.5,-1.2-.3*k),2.2,.25+.1*k,k*.21,Color(.80,.74,.68))

# Where he stands and how he moves this frame. Empty when he is at his post.
func path(b:Battle,at:Vector3,spot:Callable)->Dictionary:
 post=at
 var cycle=b.special
 if not b.works() or not cycle or b.special_stage!=2 or cycle.serial==0: return {}
 var waits:bool=b.special_on and cycle.phase==cycle.Phase.WARNING
 var gone:float=(cycle.warned-cycle.ticks_left)/60.0
 var left:float=cycle.ticks_left/60.0
 var since:float=b.time-b.special_at
 match cycle.kind:
  "blades":
   if waits: return {"at":at,"act":"spread","u":smoothstep(.05,.45,gone)*(1-smoothstep(0,.25,THROW-left+.12)) if left<THROW+.12 else smoothstep(.05,.45,gone),"throw":smoothstep(.25,0,absf(left-THROW+.1))}
   return {"at":at}
  "blast":
   if waits: return {"at":at,"act":"open","u":smoothstep(.1,.9,gone)}
   if b.special_on: return {"at":at+Vector3(sin(b.time*61)*.05,0,-.4),"act":"open","u":1.0}
   return {}
  "ram":
   if waits:
    var land:Vector3=spot.call(cycle.zones[0].rect.get_center().x,662)
    rammed=land
    if left>RUN: return {"at":at,"act":"lower","u":smoothstep(.1,.7,gone),"scrape":gone}
    var u:=1-left/RUN
    return {"at":at.lerp(land,u*u*(1.6-.6*u)),"act":"lower","u":1.0,"run":3.4,"size":lerpf(1.0,NEAR,u*u)}
   if since<0 or since>HOME: return {}
   if ram_at!=b.special_at:
    ram_at=b.special_at
    siege.scar(rammed+Vector3(0,0,1.6),b.special_at,8.2,4.2,true)
   if since<STUCK: return {"at":rammed+Vector3(sin(since*80)*.14*exp(-since*7),0,0),"act":"slam","u":1.0-.25*smoothstep(.35,STUCK,since),"size":NEAR}
   var back:=smoothstep(STUCK,HOME,since)
   return {"at":rammed.lerp(at,back),"act":"slam","u":.75*(1-smoothstep(STUCK,STUCK+.5,since)),"run":-1.5,"size":lerpf(NEAR,1.0,back)}
 return {}
