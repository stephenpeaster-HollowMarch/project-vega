extends RefCounted

# The Hive Queen's big set. Sky dive: she shoots up out of sight, her shadow
# hunts the squad, lies still, and she comes down on it. Acid rain: blobs from
# her tail burst on the road and stay as pools. Laser drones: four of her brood
# take aim along a thin line, and can be shot down before they fire.
const Battle:=preload("res://src/battle.gd")
const Siege:=preload("res://stage/siege.gd")
const MOST:=40
static var GREEN:Color:
 get: return [Color(.42,1.0,.16),Color(1.0,.16,.14),Color(.70,.28,1.0)][Siege.venom]
const SPAN:=3.16 # metres from wing tip to wing tip at scale one
const CLIMB:=.95 # seconds until she is out of sight
const DROP:=.30
const STUCK:=.80 # her claws are in the road
const HOME:=1.65 # and she is back at her post
const FLIGHT:=1.15
const POOL:=2.2 # seconds the acid burns, then it dries up
const STEPS:=[0,2,5,9,13,17,20,23,26,29,32,36] # film frames of the splash
var siege
var queen
var batch:=MultiMesh.new()
var node:=MultiMeshInstance3D.new()
var shade:=MeshInstance3D.new()
var shade_ink:=ShaderMaterial.new()
var used:=0
var pools:=[]
var hits:=[] # green rings and stones: place, when, width
var leaving:=[] # drones on their way out
var noted:=-10.0
var burst_for:=-10.0
var land:=Vector3.ZERO
var big:=1.0
var seen:=-10.0

func _init(parent:Node3D,effects,boss):
 siege=effects
 queen=boss
 siege.guests.append(perform)
 var ink:=ShaderMaterial.new()
 ink.shader=preload("res://stage/hive.gdshader")
 ink.set_shader_parameter("sheet",sheet_of())
 ink.render_priority=1
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_colors=true
 batch.use_custom_data=true
 batch.mesh=siege.batch.mesh
 batch.instance_count=MOST
 batch.visible_instance_count=0
 node.multimesh=batch
 node.material_override=ink
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.custom_aabb=siege.node.custom_aabb
 parent.add_child(node)
 # The shadow lies under everybody's feet, so it is drawn before them.
 var flat:=MultiMesh.new()
 shade_ink.shader=preload("res://stage/shade.gdshader")
 shade_ink.set_shader_parameter("sheet",sheet_of())
 shade_ink.render_priority=0
 shade.mesh=siege.batch.mesh
 shade.material_override=shade_ink
 shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 shade.visible=false
 parent.add_child(shade)

static func cell(x:float,y:float,w:float,h:float)->Color: return Color((x+2)/2048,(y+2)/1024,(w-4)/2048,(h-4)/1024)
# Acid in ink and flat greens (tools/art/acid_sheet.py), with the other drawn beams.
static func sheet_of()->Texture2D:
 if Siege.venom==1: return preload("res://stage/hive_crimson.png")
 if Siege.venom==2: return load("res://stage/hive_violet.png")
 return load("res://stage/hive_toon.png") if Siege.cel else preload("res://stage/hive.png")
# The mark stays red as long as the spot is deadly.
func still(at:Vector3,wide:float,left:float):
 if Siege.venom>0: siege.mark(at,wide,wide*.8,Color(-1,1,1,1),Color(Siege.RED,smoothstep(0,.10,left)))
static func splash(i:int)->Color: return cell((i%8)*256,(i/8)*200,256,200)
static func drone(i:int)->Color: return cell(i*180,600,180,166)
static func blob(i:int)->Color: return cell(1440+i*72,600,72,184)

func card(at:Vector3,wide:float,tall:float,angle:float,cut:Color,tint:Color):
 if used>=MOST or tint.a<=.01: return
 var right:=Vector3.RIGHT*cos(angle)+Siege.UP*sin(angle)
 var up:=Siege.UP*cos(angle)-Vector3.RIGHT*sin(angle)
 batch.set_instance_transform(used,Transform3D(Basis(right*wide,up*tall,Siege.LENS),at))
 batch.set_instance_color(used,tint)
 batch.set_instance_custom_data(used,cut)
 used+=1

# Called by the shared effects while they collect this frame's marks.
func perform(b:Battle,spot:Callable):
 used=0
 shade.visible=false
 if b.time<seen:
  pools.clear()
  hits.clear()
  leaving.clear()
  burst_for=-10.0
 seen=b.time
 while not pools.is_empty() and b.time-pools[0][1]>POOL+.6: pools.pop_front()
 var cycle=b.special
 if b.sky() and b.boss>0 and cycle and b.special_stage==1:
  if b.special_on and cycle.serial>0:
   var gone:float=(cycle.warned-cycle.ticks_left)/60.0
   var left:float=cycle.ticks_left/60.0
   var waits:bool=cycle.phase==cycle.Phase.WARNING
   match cycle.kind:
    "plunge": plunge(b,spot,gone,left,waits)
    "rain": rain(b,spot,gone,left,waits)
    "stings": stings(b,spot,gone,left,waits)
  if cycle.kind=="stings":
   for hit in cycle.downed:
    if hit[1]<=burst_for: continue
    burst_for=hit[1]
    siege.burst(home(spot.call(hit[0].x,hit[0].y),hit[0].x,hit[1]),hit[1],3.6)
 for pool in pools: acid(pool,b.time-pool[1])
 while not hits.is_empty() and b.time-hits[0][1]>1.4: hits.pop_front()
 for hit in hits: ring(hit[0],b.time-hit[1],hit[2])
 while not leaving.is_empty() and b.time-leaving[0][2]>.7: leaving.pop_front()
 for one in leaving:
  # Their job is done: up and away.
  var t:float=b.time-one[2]
  if t<0: continue
  card(home(one[0],one[1],b.time)+Vector3(signf(one[0].x+.01)*7*t*t,34*t*t,0),3.5,3.5*162/176,-.4*t*signf(one[0].x+.01),drone(int(b.time*22+one[1])%8),Color.WHITE)
 batch.visible_instance_count=used
 node.visible=used>0

# The red circle, the free floor around it, and the squad's nerves.
func warn_of(b:Battle,at:Vector3,wide:float,age:float,left:float):
 var pop:=smoothstep(0,.18,age)
 if pop<=.02:
  siege.cover(at,Vector2(wide*.5,wide*.4),false,.02)
  return
 var ready:=clampf(age/maxf(.1,age+left),0,1)
 var bounce:=lerpf(1.35,1.0,pop)
 siege.mark(at,wide*bounce,wide*.8*bounce,Color(-1,1,ready,Siege.beat(age,age+left)),Color(Siege.RED,pop))
 siege.cover(at,Vector2(wide*.5,wide*.4),false,pop)
 siege.threats.append([at,wide*.5,age])

func plunge(b:Battle,spot:Callable,gone:float,left:float,waits:bool):
 var zone:Dictionary=b.special.zones[0] if b.special.zones.size() else {}
 if zone.is_empty(): return
 land=spot.call(zone.center.x,zone.center.y)
 var wide:float=zone.radius*b.ACROSS*2
 if waits:
  warn_of(b,land,wide,gone-.55,left)
  # High up she throws a wide, faint shadow. It darkens and closes as she falls.
  var near:=clampf((gone-.7)/maxf(.1,gone+left-.7),0,1)
  if gone>.7:
   var size:=big*SPAN*lerpf(1.55,1.02,near*near)
   shade.visible=true
   shade.transform=Transform3D(Basis(Vector3(size,0,0),Vector3(0,0,-size*1.5),Vector3.UP),Vector3(land.x,.27,land.z))
   shade_ink.set_shader_parameter("dark",lerpf(.30,.82,near)*smoothstep(.7,1.0,gone))
   shade_ink.set_shader_parameter("blur",lerpf(.045,.004,near))
  return
 siege.cover(land,Vector2(wide*.5,wide*.4),false,1.0)
 still(land,wide,left)
 if noted!=b.special_at:
  noted=b.special_at
  siege.scar(land,b.special_at,wide*1.05,wide*.55,true)
  hits.append([land,b.special_at,wide])
  for k in 5:
   var way:=Vector2.from_angle(k*TAU/5+.5)
   pools.append([land+Vector3(way.x*wide*.42,0,way.y*wide*.34),b.special_at+.02*k,wide*.34,.55])

func rain(b:Battle,spot:Callable,gone:float,left:float,waits:bool):
 var zones:Array=b.special.zones
 for i in zones.size():
  var zone:Dictionary=zones[i]
  var at:Vector3=spot.call(zone.center.x,zone.center.y)
  var wide:float=zone.radius*b.ACROSS*2
  if not waits:
   siege.cover(at,Vector2(wide*.5,wide*.4),false,1.0)
   still(at,wide,left)
   if noted!=b.special_at: pools.append([at,b.special_at+.012*i,wide*1.45,POOL])
   continue
  warn_of(b,at,wide,gone-.35-.10*i,left)
  # From under her tail in a high arc.
  var u:=1-left/(FLIGHT-.05*i)
  if u<0: continue
  var from:Vector3=queen.body.to_global(Vector3(0,-1.05,.35))
  var place:=func(t:float)->Vector3: return from.lerp(at,t)+Siege.UP*sin(PI*t)*6.5
  var here:Vector3=place.call(u)
  var v:Vector3=place.call(minf(1,u+.02))-place.call(maxf(0,u-.02))
  var angle:=Vector2(v.x,v.dot(Siege.UP)).angle()+PI/2
  var tall:=wide*lerpf(.55,1.35,smoothstep(0,.5,u))
  var back:=-(Vector3.RIGHT*sin(angle)-Siege.UP*cos(angle))
  card(here+back*tall*.22+Vector3(0,0,.3),tall*72/184,tall,angle,blob(int(b.time*20+i*3)%8),Color.WHITE)
  siege.burn(here,3.5,.35)
 if not waits: noted=b.special_at

# A green shock wave along the road, and pieces of it in the air.
func ring(at:Vector3,age:float,wide:float):
 if age<0: return
 for k in 2:
  var t:=(age-.09*k)/.55
  if t<=0 or t>=1: continue
  var w:=wide*(.7+2.3*sqrt(t))
  siege.lay(at,w,w*.8,Color(-1,14,t,0),Color(GREEN,1-t),.09)
 for k in 9:
  var way:=Vector2.from_angle(k*2.399+at.x)
  var t:=age/(.75+.03*k)
  if t>=1: continue
  var fly:=at+Vector3(way.x*wide*(.35+.9*t),wide*(1.1+.16*(k%4))*4*t*(1-t)*.55,way.y*wide*.4*t+.6)
  var size:=wide*(.085+.02*(k%3))
  siege.stand(fly,size,size,k+age*9,Color(-1,15,k,0),Color(1,1,1,1))

func acid(pool:Array,age:float):
 if age<0: return
 var film:=age*24
 var i:=STEPS.size()
 for k in STEPS.size():
  if film<(STEPS[k+1] if k+1<STEPS.size() else 40):
   i=k
   break
 if i==STEPS.size():
  # The pool bubbles there and back.
  var turn:=int((film-40)/5.0)%14
  i=12+(turn if turn<8 else 14-turn)
 var dry:=smoothstep(pool[3],pool[3]+.5,age)
 var wide:float=pool[2]*lerpf(.45,1.0,smoothstep(0,.09,age))*(1-.18*dry)
 var tall:=wide*196/252
 card(pool[0]+Siege.UP*tall*.30+Vector3(0,0,.12),wide,tall,0,splash(i),Color(1,1,1,1-dry))
 siege.burn(pool[0],pool[2]*1.2,.55*(1-dry)*exp(-age*.6))

# Where a drone hangs: over its own spot, high enough to see past it.
func home(at:Vector3,id:float,now:float)->Vector3:
 return Vector3(at.x*1.04,0,at.z-2.0)+Siege.UP*(8.2+.9*sin(id*1.7))+Vector3(.35*sin(now*2.3+id),.30*sin(now*3.1+id*2.0),0)

func stings(b:Battle,spot:Callable,gone:float,left:float,waits:bool):
 var ready:float=b.special.STING_OUT/60.0
 for zone in b.special.zones:
  var at:Vector3=spot.call(zone.center.x,zone.center.y)
  var id:float=zone.center.x
  var wide:float=zone.radius*b.ACROSS*2
  var out:=smoothstep(0,ready,gone) if waits else 1.0
  var here:Vector3=(queen.body.position+Vector3(0,.4*queen.body.scale.x,.4)).lerp(home(at,id,b.time),out)
  var size:=lerpf(1.0,3.5,out)
  var stung:float=b.time-zone.stung
  if stung<.12: here+=Vector3(sin(b.time*90)*.12,0,0)
  var tall:=size*162/176
  var lens:=here+Vector3((65.0/180-.5)*size,0,.1)-Siege.UP*(145.0/166-.5)*tall
  if waits:
   var aim:=smoothstep(ready,ready+.25,gone)
   warn_of(b,at,wide,gone-ready*.6,left)
   if aim>0:
    # A thin line first. It swells in the last moment.
    var close:=1-smoothstep(0,.35,left)
    siege.beam(at,lens,lerpf(.10,.34,close),b.time,Color(GREEN,aim*lerpf(.45,.95,close)))
    siege.stand(lens,1.0+1.6*close,1.0+1.6*close,0,Color(-1,3,0,0),Color(GREEN,.9*aim))
  else:
   var age:float=b.time-b.special_at
   var thin:=smoothstep(0,.10,left)
   siege.cover(at,Vector2(wide*.5,wide*.4),false,1.0)
   still(at,wide,left)
   siege.beam(at,lens,1.25*thin*(1+.5*exp(-age*14)),b.time,Color(GREEN,1))
   siege.stand(at+Siege.UP*.5,wide*1.3*thin,wide*1.0*thin,0,Color(-1,3,0,0),Color(Siege.venom_bright(),.9))
   siege.stand(lens,2.4*thin,2.4*thin,0,Color(-1,3,0,0),Color(GREEN,1))
   siege.burn(at,wide*1.7,1.2*thin)
   if noted!=b.special_at:
    siege.scar(at,b.special_at,wide*.95,wide*.5,true)
    hits.append([at,b.special_at,wide*.8])
    leaving.append([at,id,b.special_at+b.special.SKY[2].active/60.0])
  card(here,size,tall,.06*sin(b.time*3+id),drone(int(b.time*22+id)%8),Color(1.9,1.9,1.9) if stung<.10 else Color.WHITE)
 if not waits: noted=b.special_at

# During the sky dive she leaves her post. True while she is on her way.
func carry(b:Battle,perch_scale:float,wide_on_glass:Callable)->bool:
 var cycle=b.special
 if not b.sky() or not cycle or cycle.kind!="plunge" or cycle.serial==0: return false
 var body:MeshInstance3D=queen.body
 var post:=body.position
 var turn:=body.rotation
 if b.special_on and cycle.phase==cycle.Phase.WARNING:
  var zone:Dictionary=cycle.zones[0]
  big=wide_on_glass.call(zone.center.y)
  var gone:float=(cycle.warned-cycle.ticks_left)/60.0
  var left:float=cycle.ticks_left/60.0
  if left<DROP:
   # Claws first, straight down on her own shadow.
   var u:=1-left/DROP
   body.visible=true
   body.scale=Vector3.ONE*big
   body.position=land+Vector3(0,queen.HEIGHT*big*.50+lerpf(30,0,u*u),-2.0*(1-u))
   body.rotation=Vector3(.42,0,0)
   queen.paint.set_shader_parameter("raise",-.9*(1-smoothstep(.6,1,u))+.7*smoothstep(.6,1,u))
  elif gone<CLIMB:
   var sink:=sin(PI*clampf(gone/.34,0,1))
   var up:=maxf(0,gone-.30)
   body.position=post+Vector3(0,(-.35*sink+95*up*up)*perch_scale,0)
   body.scale*=Vector3(1+.08*sink,1-.10*sink+minf(.35,up*1.2),1)
   body.rotation=turn+Vector3(-.35*smoothstep(0,.2,up),0,0)
   queen.paint.set_shader_parameter("raise",.9*smoothstep(0,.15,up)-.7*sink)
  else: body.visible=false
  queen.focus=body.position if body.visible else post+Vector3(0,40,0)
  queen.last_pose=body.transform
  return true
 var since:float=b.time-b.special_at
 if since<0 or since>HOME: return false
 var back:=smoothstep(STUCK,HOME,since)
 var down:=land+Vector3(0,queen.HEIGHT*big*(.50-.05*exp(-since*7)),0)
 var hit:=exp(-since*6)
 body.position=down.lerp(post,back)+Vector3(sin(since*70)*.10*hit*big,sin(PI*back)*5.0,0)
 body.scale=Vector3.ONE*lerpf(big,perch_scale,back)*Vector3(1+.12*hit,1-.14*hit,1)
 body.rotation=Vector3(.42,0,0).lerp(turn,back)
 # She tugs at the road, then pulls free.
 queen.paint.set_shader_parameter("raise",lerpf(.75+.12*sin(since*21)*smoothstep(.25,.6,since),0.0,back))
 queen.focus=body.position+Vector3(0,.14*queen.HEIGHT*body.scale.y,.2)
 queen.last_pose=body.transform
 return true
