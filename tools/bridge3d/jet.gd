extends RefCounted

# The fire weapon: a stream of drawn flames that flies from her muzzle down the
# road, spreads between the raiders, burns out and turns to smoke. Whoever it
# caught burns a moment longer. All of it in the world, sorted far to near.
const MOST:=96
const RATE:=60.0 # flames a second
const LIFE:=.62
const UP:=Vector3(0,.9703,-.2419)
const LENS:=Vector3(0,.2419,.9703)
var batch:=MultiMesh.new()
var node:=MultiMeshInstance3D.new()
var puffs:=[]
var licks:=[]
var lick_batch:=MultiMesh.new()
# A single flame, animated by hand, from her muzzle to her aim. "This is the
# right art style" (Stephen, December 30). Off: the rolling stream, which he likes too.
static var one_piece:=true
var stream:MeshInstance3D
func burning()->bool: return node.visible or (stream and stream.visible)
const FRAMES:=16
const PACE:=14.0 # pictures a second
const HEART:=.64 # how far up its picture the cloud begins

func layer(parent:Node3D,into:MultiMesh,at:MultiMeshInstance3D,sheet:Texture2D):
 var quad:=QuadMesh.new()
 quad.size=Vector2.ONE
 var paint:=ShaderMaterial.new()
 paint.shader=preload("res://stage/jet.gdshader")
 paint.set_shader_parameter("sheet",sheet)
 paint.render_priority=3
 quad.material=paint
 into.transform_format=MultiMesh.TRANSFORM_3D
 into.use_custom_data=true
 into.mesh=quad
 into.instance_count=MOST
 into.visible_instance_count=0
 at.multimesh=into
 at.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 at.custom_aabb=AABB(Vector3(-60,-5,-260),Vector3(120,60,300))
 parent.add_child(at)

func _init(parent:Node3D):
 layer(parent,batch,node,preload("res://stage/puffs_toon.png"))
 layer(parent,lick_batch,MultiMeshInstance3D.new(),preload("res://stage/tongues.png"))
 node.hide()
 if not one_piece: return
 stream=MeshInstance3D.new()
 var ink:=ShaderMaterial.new()
 ink.shader=preload("res://stage/flame.gdshader")
 ink.set_shader_parameter("sheet",preload("res://stage/flame.png"))
 ink.render_priority=3
 stream.mesh=strip()
 stream.material_override=ink
 stream.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 stream.custom_aabb=AABB(Vector3(-60,-5,-260),Vector3(120,60,300))
 stream.hide()
 parent.add_child(stream)

# The flame is really there: a strip that runs from her muzzle down into their
# ranks and rises again as a cloud between them. On the screen the drawing keeps
# its shape, in depth every part of it is where it burns.
const RUNGS:=26
const LANES:=16
func strip()->ArrayMesh:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in RUNGS:
  for j in LANES:
   for c in [[0,0],[1,0],[0,1],[0,1],[1,0],[1,1]]:
    st.set_uv(Vector2(float(j+c[0])/LANES,1.0-float(i+c[1])/RUNGS))
    st.add_vertex(Vector3.ZERO)
 return st.commit()

# FIRE THAT MEETS A THING (Stephen, 197, January 1: "Could we improve the way the flamethrower moves through objects", and about the first try:
# "You're not just making the flames "avoid" the powerups, are you?"). It never swerves. It HITS the thing: a bright heart where it strikes, tongues
# over the front, flames that wrap round both sides and over the top behind it, and what is left runs on behind it to the enemies. When she aims
# at a power-up the jet goes at it. And the thing answers (goods.gdshader): it glows where it is hit, the soot stays and fades.
static var flows:=false
var met:=[] # what it hits now: foot, half as wide, how tall, the item, where on its front
var seared:={} # item: [how hot, how sooty, foot, where it was hit, half as wide, how tall, opened at]
var burned_at:=-1.0
var tip:=Vector3.INF # where the jet ends now: it swings over to a new aim, it never jumps
var reach:=0.0 # how deep into the picture the flame has got: fire flies, it is not suddenly there when the way is clear
var ended:=Vector3.ZERO # where the flame ended a picture ago
var shut:=0.0 # how far she has let go of the trigger
var people_at:=-9.0 # when somebody of her own last stood in front of her jet
var bed:=0.0 # how high the fire on the road burns: it catches, and it dies down where it was
var bed_from:=Vector3.ZERO
var bed_to:=Vector3.ZERO
func meet(stage,muzzle:Vector3,to:Vector3):
 met=[]
 blocked=false
 for thing in stage.solids:
  var foot:Vector3=thing[0]
  var aimed:bool=stage.targeted!=null and thing[3]==stage.targeted
  if foot.z>muzzle.z-.3 or foot.z<to.z-.6 and not aimed: continue
  var t:float=(muzzle.z-foot.z)/maxf(.1,muzzle.z-to.z)
  var off:float=lerpf(muzzle.x,to.x,minf(1,t))-foot.x
  # Beside her it stops the fire only when it really stands in its way; further off she hits what she aims at, also when it slides past.
  # What stands at the mouth of the cannon is hit, wherever she aims (the test on the left belt and a fresh look, January 2: a pod passed the muzzle and got no fire).
  if foot.z<muzzle.z-CLOSE and absf(off)>thing[1]*(1.25 if aimed else .9): continue
  # Beside her on the other side than her cannon: she does not fire through her own head.
  if foot.z>=muzzle.z-CLOSE:
   if (foot.x-her)*signf(muzzle.x-her)<-1.0: continue
   var on:Vector3=front(stage,foot,thing[2])+UP*thing[2]*strike(muzzle.z-foot.z)
   var gap:=absf(stage.on_glass(on).x-stage.on_glass(muzzle).x)-absf(stage.on_glass(on+Vector3(thing[1],0,0)).x-stage.on_glass(on).x)
   if gap>(34.0 if seared.has(thing[3]) and seared[thing[3]][0]>.3 else 10.0): # it has slid past her muzzle already: nothing to hit, and no way through it
    blocked=blocked or crosses(stage,muzzle,to,foot,thing[1],thing[2])
    continue
  # The nearest one in its way takes it, closed or broken open. Nothing behind it is hit as well.
  if met.is_empty() or foot.z>met[0].z: met=[foot,thing[1],thing[2],thing[3],clampf(off,-thing[1]*.5,thing[1]*.5) if foot.z<muzzle.z-CLOSE else beside(stage,muzzle,foot,thing[1],thing[2])]

# Right beside her it is hit at the spot that is nearest to her muzzle IN THE PICTURE. It stands further back than the cannon, so the world and the picture do not agree about left and right.
func beside(stage,muzzle:Vector3,foot:Vector3,half:float,high:float)->float:
 var on:Vector3=front(stage,foot,high)+UP*high*strike(muzzle.z-foot.z)
 var a:float=stage.on_glass(on-Vector3(half*.5,0,0)).x
 var b:float=stage.on_glass(on+Vector3(half*.5,0,0)).x
 return lerpf(-.5,.5,clampf((stage.on_glass(muzzle).x-a)/maxf(.01,b-a),0,1))*half

# What has come nearer than this is past her. Measured January 2: the camera looks down, so a canister 8 to 12 in front of the muzzle already stands level with the cannon in the picture,
# and a jet that still strikes it lies short and backwards over the cannon and her hair.
const CLOSE:=12.5
# And this is how far a flamethrower throws. What stands further off only her bullets hit (fresh look, January 2: the jet lunged at a pod at the gate and fell back).
const FAR:=115.0
# So near, the jet can pass a thing by in the world and still lie right across it in the picture, in at one side and out at the other. What the player sees counts: then it is hit.
func crosses(stage,muzzle:Vector3,to:Vector3,foot:Vector3,half:float,high:float)->bool:
 var a:Vector2=stage.on_glass(muzzle)
 var b:Vector2=stage.on_glass(to)
 var mid:Vector2=stage.on_glass(front(stage,foot,high)+UP*high*.5)
 var wide:=absf(stage.on_glass(foot+Vector3(half,0,0)).x-stage.on_glass(foot-Vector3(half,0,0)).x)*.5
 if absf(b.y-a.y)<1 or mid.y<minf(a.y,b.y)-wide or mid.y>maxf(a.y,b.y)+wide: return false
 return absf(lerpf(a.x,b.x,clampf((mid.y-a.y)/(b.y-a.y),0,1))-mid.x)<wide
# Its picture stands nearer to the lens than its foot: goods.gdshader moves it there by .35 of its size. What burns ON it must lie in front of that.
# Until January 2 the end of the jet and the flames on its front lay 1.5 in front of the foot, and that was behind it: nobody ever saw them (three reviewers: "the front stays clean").
static func face(high:float)->float: return high*.39+.5
# And it moves toward the camera where that really is, as the shader does it, not toward a fixed direction: she runs, the camera slides with her, for a boss it closes in (Kestrel, Relay 1426).
func strike(far:float)->float: return lerpf(.60,.36,smoothstep(8.0,24.0,far)) # how high on it
func front(stage,foot:Vector3,high:float)->Vector3: return foot+(stage.cam.global_position-foot).normalized()*face(high)
# Where the jet is meant to go: to the thing she shoots at, or else among them.
func aim(stage,muzzle:Vector3,among:Vector3)->Vector3:
 for thing in stage.solids:
  if stage.targeted!=null and thing[3]==stage.targeted and thing[0].z<muzzle.z-CLOSE and thing[0].z>muzzle.z-FAR: return thing[0]+Vector3(clampf((muzzle.x-thing[0].x)*.35,-thing[1]*.4,thing[1]*.4),thing[2]*.36,0)
 return among

# Heat and soot come and go, and a thing that breaks open while it burns lets the fire out.
func sear(stage,now:float,muzzle_z:float):
 var dt:=clampf(now-burned_at,0,.1) if now>=burned_at else 0.0
 if now<burned_at: seared.clear()
 burned_at=now
 if not met.is_empty():
  if not seared.has(met[3]): seared[met[3]]=[0.0,0.0,met[0],met[4],met[1],met[2],-1.0]
  var one:Array=seared[met[3]]
  # No fire on it while her finger is off the trigger: then only her bullets strike it.
  # Nor before the jet has reached it.
  if shut<.3 and arrived:
   one[0]=minf(1,one[0]+dt*4.0)
   one[1]=minf(1,one[1]+dt*.9)
  elif shut>=.3: one[0]=maxf(0,one[0]-dt*6.0)
  one[3]=lerpf(one[3],met[4],1-exp(-dt*12))
 for item in seared.keys():
  var one:Array=seared[item]
  var there:=false
  for thing in stage.solids: there=there or thing[3]==item
  if met.is_empty() or met[3]!=item: one[0]=maxf(0,one[0]-dt*(7.0 if not there or item.hp<=0 else 6.0 if one[2].z>muzzle_z-CLOSE else 1.1)) # taken or gone: nothing burns on where nothing stands
  if item.hp>0 and one[0]<=0: one[1]=maxf(0,one[1]-dt*.35)
  for thing in stage.solids: if thing[3]==item: one[2]=thing[0]
  if item.hp<=0 and one[6]<0: one[6]=now if one[0]>.25 else 1e9
  if item.hp<=0 and now-one[6]>.6 and one[6]<1e8 or item.hp<=0 and one[6]>1e8 or one[0]<=0 and one[1]<=0: seared.erase(item)
 var list:PackedVector4Array=[]
 for item in seared:
  if list.size()>=6: break
  var one:Array=seared[item]
  if item.hp<=0: continue
  list.append(Vector4(one[2].x,one[2].z,one[0],one[1]))
  list.append(Vector4(one[3]/maxf(.1,one[4]*2.0),0,0,0))
 stage.goods_paint.set_shader_parameter("sears",list.size()/2)
 while list.size()<6: list.append(Vector4.ZERO)
 stage.goods_paint.set_shader_parameter("sear",list)

func wash(muzzle:Vector3,to:Vector3,since:float,hold:float,now:float):
 for item in seared:
  var one:Array=seared[item]
  var foot:Vector3=one[2]
  var half:float=one[4]
  var high:float=one[5]
  var hot:float=one[0]
  if hot<=.05: continue
  var on:bool=not met.is_empty() and met[3]==item
  # Broken open it does not stand in a fire any more: people walk out of it, and nothing burns on in the air beside them. Only where the jet still strikes it is fire.
  var rim:float=hot*(1-smoothstep(.0,.13,now-one[6])) if item.hp<=0 and one[6]>=0 else hot
  # Behind it, round both sides and over the top: only what sticks out is seen, like the rim of a fire it stands in.
  var rate:=30.0
  var close:bool=foot.z>muzzle.z-CLOSE-1.5 # right beside her: no flame behind her head and in her hair
  var away:=clampf((foot.x-muzzle.x)/5.0,-1,1) # it is thrown to the far side more than back to her
  for k in 16:
   var n:=floorf(now*rate)-k
   var u:=(now-n/rate)/.52
   if u<0 or u>1 or rnd(n,70)>rim: continue
   var what:=int(n)%3
   var side:=-1.0 if what==0 else 1.0 if what==1 else 0.0
   var x:=side*half*lerpf(.72,1.0,rnd(n,71)) if side!=0 else half*(rnd(n,71)-.5)*1.3
   var low:=high*(lerpf(.07,.62,rnd(n,72)) if side!=0 else .74)
   var tall:=high*lerpf(.38,.62,rnd(n,73))*(.6+.4*rim)*(rim if item.hp<=0 else 1.0)*(1+.22*side*away)
   var lean:=-side*lerpf(.10,.55,rnd(n,74)) if side!=0 else (rnd(n,74)-.5)*.5
   var up:=UP*cos(lean)-Vector3.RIGHT*sin(lean)
   var at:=Vector3(foot.x+x,0,foot.z)+UP*low+up*tall*.47-LENS*1.3
   if near_ours(at,1.9,2.6): continue
   if close and (absf(at.x-foot.x)>half*.55 or absf(glass.on_glass(at).x-hair)<38.0): continue
   licks.append([at.z,at,tall*.9*(-1.0 if rnd(n,75)>.5 else 1.0),tall,lean,Color(.12+u*.80,0,0,1)])
  # Right beside her the thing slides on while it burns: the fire sticks to it and travels with it until it is out.
  if not on and not (close and item.hp>0 and hot>.1) or item.hp<=0 and rim<.05: continue
  # On its front, from the very spot where the jet strikes: a few thin tongues over the metal, so the thing itself stays readable.
  var hit:=front(glass,foot,high)+Vector3(one[3]*(.4 if close else 1.0)*(1.0 if on else hot*.5),0,0)+UP*high*strike(muzzle.z-foot.z)+LENS*.3
  for k in 12:
   var rate_on:=32.0
   var n:=floorf(now*rate_on)-k
   var u:=(now-n/rate_on)/.34
   if u<0 or u>1 or on and (n/rate_on<now-since+.05 or n/rate_on>now+hold) or rnd(n,86)>hot*1.2: continue
   # Flames climb: most of them run up over its front, a few lick sideways.
   var lean:=(rnd(n,81)-.5)*(3.2 if int(n)%4==0 else 1.5)
   var tall:=high*lerpf(.34,.60,rnd(n,82))*(1.1 if close else 1.0)*(rim if item.hp<=0 else 1.0)*(1.0 if on else clampf(hot*1.3,0,1)) # without a jet it gets smaller and goes out
   var up:=UP*cos(lean)-Vector3.RIGHT*sin(lean)
   var at:=hit+Vector3((rnd(n,84)-.5)*half*1.1,0,0)+up*tall*.47
   if near_ours(at,1.9,2.6): continue
   if close and (absf(at.x-foot.x)>half*.7 or absf(glass.on_glass(at).x-hair)<34.0): continue # it burns on the thing, but not behind her head
   licks.append([at.z,at,tall*.7*(-1.0 if rnd(n,83)>.5 else 1.0),tall,lean,Color(.10+u*.70,0,0,1)])
  for k in (0 if close else 2):
   var beat:=.5+.5*sin(now*47.0+k*2.1)
   puff(hit+LENS*.1,high*lerpf(.17,.23,beat),high*lerpf(.17,.23,beat),0,.34+.06*k,now*(3.0-5.0*k),.16,.80)

func pour(stage,muzzle:Vector3,to:Vector3,since:float,hold:float,now:float,into:=stream,cloud:=1.0):
 var eye:Vector3=stage.cam.global_position
 var near:=(eye-muzzle).dot(LENS)
 var deep:=(eye-to).dot(LENS)
 if near<.1 or deep<.1: return
 # How long it looks at her own distance decides how big it is drawn.
 var tall:=clampf((eye+(to-eye)*near/deep-muzzle).length()/HEART,5.0,30.0)
 into.show()
 var ink:ShaderMaterial=into.material_override
 ink.set_shader_parameter("muzzle",muzzle)
 ink.set_shader_parameter("tip",to)
 ink.set_shader_parameter("wide",tall*.5625)
 ink.set_shader_parameter("tall",tall)
 # It shoots out in a few pictures and runs dry just as fast.
 ink.set_shader_parameter("out_now",smoothstep(-.03,.16,since))
 ink.set_shader_parameter("dry",1-smoothstep(0,.22,hold))
 ink.set_shader_parameter("shot",float(int(now*PACE)%FRAMES))
 # Round the thing in its way: how far aside, and where along the way.
 ink.set_shader_parameter("cloud",cloud)

var why:="" # why no jet comes, for the films and the tests
var blocked:=false # something right beside her lies across the way of the jet
var her:=INF # where she stands
var glass # the stage, for the question where something is in the picture
var hair:=INF # where her head is in the picture
var mouth:=Vector3.INF # the muzzle a picture ago
var people:=PackedVector3Array() # where those run who climbed out of something
var nearest:=INF # nothing burns on the road nearer to her than this
const ROAD:=6.4 # the road burns where the raiders walk, between the belts and never on them (found by the test on the left belt)
func spread(first_row:Vector3,to:Vector3,since:float,hold:float,now:float,strong:=1.0):
 var first:=floorf(now*26.0)
 for k in 20:
  var n:=first-k
  var born:=n/26.0
  var u:=(now-born)/.62
  if u<0 or u>1 or born<now-since+.10 or born>now+hold or strong<1 and rnd(n,29)>strong*1.2: continue
  var deep:=.10+1.05*pow(rnd(n,22),1.2)
  var row:=first_row.lerp(to,deep)
  if flows: row.x=clampf(row.x,-ROAD+lerpf(1.5,4.5,sqrt(deep)),ROAD-lerpf(1.5,4.5,sqrt(deep))) # without his yes the live fire stays exactly as it is
  var at:=Vector3(row.x+(rnd(n,21)-.5)*lerpf(3.0,9.0,sqrt(deep)),0,row.z)
  var room:=clear_of(at)*smoothstep(0,.35,strong) if flows else 1.0
  if room<=.05: continue
  var tall:=lerpf(3.4,6.6,rnd(n,23))*lerpf(.45,1,strong)*room
  licks.append([at.z,at+UP*tall*.487,tall*(-1.0 if rnd(n,25)>.5 else 1.0),tall,0.0,Color(.27+u*.729,0,0,1)])
 # The highest flames where the stream dives in.
 for k in 6:
  var n:=floorf(now*9.0)-k
  var u:=(now-n/9.0)/.60
  if u<0 or u>1 or n/9.0<now-since+.10 or strong<1 and rnd(n,39)>strong: continue
  var spot:=first_row.lerp(to,.30+.5*rnd(n,33))
  var tall:=lerpf(6.5,9.5,rnd(n,34))*lerpf(.4,1,strong)
  if flows: spot.x=clampf(spot.x,1.8-ROAD,ROAD-1.8)
  var at:=Vector3(spot.x+(rnd(n,31)-.5)*3.6,0,spot.z)
  var room:=clear_of(at)*smoothstep(0,.35,strong) if flows else 1.0
  if room<=.05: continue
  tall*=room
  licks.append([at.z,at+UP*tall*.487,tall*.8*(-1.0 if rnd(n,35)>.5 else 1.0),tall,0.0,Color(.27+u*.729,0,0,1)])

# Nothing burns where her own people stand or run.
# 1: it may burn here. 0: one of them is there, or she is. In between it burns lower, so that nothing is gone from one picture to the next.
func clear_of(at:Vector3)->float:
 if at.z>nearest or absf(at.x-her)<4.5 and at.z>nearest-8.0: return 0.0 # nor right behind her own head and braid
 var room:=clampf((nearest-at.z)/6.0,0,1) # low near her own ranks
 for one in people: room=minf(room,maxf((absf(one.x-at.x)-2.6)/2.4,(absf(one.z-at.z)-3.6)/3.0))
 return clampf(room,0,1)
func near_ours(at:Vector3,wide:float,deep:float)->bool:
 for one in people: if absf(one.x-at.x)<wide and absf(one.z-at.z)<deep: return true
 return false

static func rnd(i:float,salt:float)->float: return fposmod(sin(i*12.9898+salt*78.233)*43758.5453,1.0)

# Smoke curls out of the hot barrel while it burns, and for a moment longer.
const CURL:=.95
var lit:=-10.0
var spent:=-10.0
func smoke(muzzle:Vector3,now:float):
 var first:=floorf(now*6.0)
 for k in 7:
  var n:=first-k
  var born:=n/6.0
  var u:=(now-born)/CURL
  if u<0 or u>1 or born<lit+.25 or born>spent+1.3: continue
  # Thinner when the fire is out.
  var thick:=lerpf(1.0,.55,smoothstep(0,1.3,born-spent))*(1-.9*shut) # and next to none while her finger is off the trigger
  var at:=muzzle+Vector3(.35+1.0*u+sin(n*1.7+u*4.0)*.25*u,.10+2.1*u,.25)
  var wide:=lerpf(.40,1.15,sqrt(u))*thick
  puff(at,wide,wide,0,(.88 if u<.80 else .95),rnd(n,12)*TAU+u*1.2,0.0,1-smoothstep(.72,1.0,u))

func puff(at:Vector3,wide:float,tall:float,angle:float,burned:float,turn:float,glow:float,solid:float):
 if puffs.size()>=MOST or solid<=.01: return
 puffs.append([at.z,at,wide,tall,angle,Color(burned,turn,glow,solid)])

# Who of hers stands between the muzzle and where she fires: somebody who runs to the squad, or something open that they climb out of.
# Her own people are no reason to stop: they run before the fire and are drawn before it (joiners.gd). What is broken open is one: nothing burns where they climb out.
func in_the_way(stage,muzzle:Vector3,to:Vector3,from_z:float)->String:
 for thing in stage.solids:
  if thing[3].hp>0 or thing[0].z>muzzle.z-.3 or thing[0].z<maxf(to.z,from_z): continue
  var off:float=lerpf(muzzle.x,to.x,(muzzle.z-thing[0].z)/maxf(.1,muzzle.z-to.z))-thing[0].x
  # The lid of a capsule flies off to the right and lies there until it fades: no jet through it either (fresh look, January 2).
  var right:float=thing[1]*1.25+(thing[2]*.80 if thing[0].x<0 and thing[0].z>muzzle.z-20.0 and burned_at-thing[3].broken_at<.5 else 0.0)
  if off>-thing[1]*1.25 and off<right: return "broken open"
 return ""

# Backwards out of the cannon and across her own head: while she runs the cannon points to one side, and nobody fires to the other (fresh look, January 2).
func over_her(stage,muzzle:Vector3,to:Vector3)->bool:
 var from:Vector2=stage.on_glass(muzzle)
 var way:Vector2=stage.on_glass(to)-from
 var head:Vector2=stage.on_glass(stage.hero.position+Vector3.UP*6.6)
 if absf(head.x-from.x)<56.0: return false # she stands: the cannon points up past her head, nothing crosses it
 if (head.x-from.x)*way.x<=0: return false
 # Where it passes her: high above her hair is fine, she stands below it.
 var past:=(head.x-from.x)/way.x
 return past<1 and from.y+way.y*past>head.y-14.0

# A raider she can reach past what has burst: a real one, never the bare road (fresh look, January 2).
func free_line(b,stage,muzzle:Vector3,land:Vector3,row_z:float,or_else:Vector3)->Vector3:
 var best:=or_else
 var least:=INF
 var left:bool=stage.on_glass(muzzle).x<stage.on_glass(stage.hero.position).x
 for i in range(b.head,mini(b.threats.size(),b.head+48)):
  var id:int=b.first_id+i-b.head
  if b.gone.has(id): continue
  var to:Vector3=stage.foe_world(b.enemy_x(id,true),b.threats[i])+UP*.7
  # Downrange: never flatter than the cannon could point, more up the road than sideways in the picture.
  var way:Vector2=stage.on_glass(to)-stage.on_glass(muzzle)
  if way.y>-20.0 or absf(way.x)>absf(way.y)*.9: continue
  # The one she is on already, then the one nearest to where the cannon points (a little to its own side).
  var turn:float=absf(way.angle()-Vector2(-.45 if left else .45,-1).angle())+(0.0 if tip==Vector3.INF else to.distance_to(tip)*.03)
  if turn>=least or in_the_way(stage,muzzle,to,row_z)!="" or over_her(stage,muzzle,to): continue
  least=turn
  best=to
 return best

var plume:=0.0
var arrived:=false
var letting_go:=false
var held:=Vector3.ZERO
func burn_on(b,stage,muzzle:Vector3,land:Vector3,front_row:float,since:float,hold:float,now:float):
 var dt:=clampf(now-burned_at,0,.1) if now>=burned_at else 0.0
 var want:=aim(stage,muzzle,land)
 var row_z:float=stage.foe_world(270,front_row).z-2.0 if b.boss<=0 else -INF # past the first enemies the jet does not come
 # Her own people are climbing out or running where she wants to fire: she does not stand there silent, she aims past them at the raiders on the road.
 if b.boss<=0 and (in_the_way(stage,muzzle,want,row_z if want==land else -INF)!="" or over_her(stage,muzzle,want)): want=free_line(b,stage,muzzle,land,row_z,want)
 # Where the drawing changes from running to standing the muzzle is suddenly on her other side: nothing is dragged along across her head, the jet begins anew.
 var begins:bool=tip==Vector3.INF or since<.05 or now<burned_at
 var fresh:bool=begins or muzzle.distance_to(mouth)>2.0
 mouth=muzzle
 if fresh: tip=want
 # At a boss it is the live fire, as it is: straight at him, with its cloud (found by filming his entrance, January 2).
 var at_him:bool=b.boss>0 and want==land
 var goes:bool=letting_go and shut<1 and not at_him # while she lets go the jet stays where it was, it does not run on through what has just burst
 if goes: want=tip
 tip=want if shut>=1 or at_him else tip.lerp(want,1-exp(-dt*11.0))
 meet(stage,muzzle,tip)
 # The thing in the way breaks or is taken: the flame shoots on from there, far away faster, and stops at once where the next thing stands.
 var stop:Vector3=tip if met.is_empty() else front(stage,met[0],met[2])+Vector3(met[4],0,0)+UP*met[2]*strike(muzzle.z-met[0].z)
 if not met.is_empty(): stop.x=clampf(stop.x,met[0].x-met[1]*.9,met[0].x+met[1]*.9) # on it, not beside its edge (found by the test on the left belt)
 stop.z=minf(stop.z,muzzle.z-2.0) # what stands right beside her has its front already behind the muzzle: the jet still leaves forwards
 if goes: stop=held
 held=stop
 var deep:=muzzle.z-stop.z
 var before:=reach
 reach=before if goes else stop.z if fresh or at_him and met.is_empty() else maxf(stop.z,reach-(140.0+5.0*maxf(0,muzzle.z-reach))*dt)
 var there:bool=reach<=stop.z+1.0
 arrived=there or not met.is_empty() and met[0].z>=muzzle.z-CLOSE
 # Out of a broken thing her own people come. She takes her finger off the trigger until they are out, and lets go again.
 var own:bool=blocked or not met.is_empty() and met[3].hp<=0 and now-met[3].broken_at>.12 # when it bursts she is still on it, she lets go when the first one climbs out
 why="blocked" if blocked else "broken open" if own else ""
 # Also when she aims at the next one already: as long as one of the people who climbed out runs through her line of fire, and not a moment longer.
 if not own:
  why=in_the_way(stage,muzzle,tip,row_z if met.is_empty() else -INF)
  if why=="" and b.boss<=0 and met.is_empty() and over_her(stage,muzzle,tip): why="over her own head"
  own=why!=""
 nearest=muzzle.z-9.0
 if own: people_at=now
 elif now>=people_at and now-people_at<.14 and (met.is_empty() or met[3].hp<=0): own=true # free for a moment first: a jet of one or two pictures between two pauses is a stutter
 if fresh and not begins: # while she brings the cannon over to her other side nothing comes out of it
  people_at=now
  own=true
  shut=1.0
  why="swings over"
 letting_go=own
 shut=0.0 if begins else move_toward(shut,1.0 if own else 0.0,dt*(9.0 if own else 16.0))
 if shut>0:
  if own: hold=lerpf(minf(hold,.22),0.0,shut) # it tears off the cannon only when it stops
  since=minf(since,lerpf(.16,-.03,shut))
 # Sideways and in height it flows from where it was over to the new line.
 var end:=muzzle.lerp(stop,clampf((muzzle.z-reach)/deep,0,1))
 # What slides into the jet right beside her takes it almost at once: three pictures, so that its end does not jump.
 if not fresh:
  var near_by:bool=not met.is_empty() and met[0].z>=muzzle.z-CLOSE
  end+=(ended-(end if near_by else muzzle.lerp(stop,clampf((muzzle.z-before)/deep,0,1))))*(Vector3.ONE if near_by else Vector3(1,1,0))*exp(-dt*(40.0 if near_by else 14.0))
 ended=end
 # The cloud stands where it comes down among them, and only there: not while it still swings over, and it grows, it is not there at once.
 plume=1.0 if at_him and met.is_empty() else move_toward(plume,1.0 if there and shut<.3 and met.is_empty() and tip.distance_to(want)<4.0 else 0.0,dt*(6.0 if there else 12.0))
 if shut>=1: # her finger is off the trigger: there is no jet, and none is laid anywhere
  if not there: met=[]
 elif not there:
  met=[]
  pour(stage,muzzle,end,since,hold,now,stream,0.0)
 elif met.is_empty(): pour(stage,muzzle,end,since,hold,now,stream,smoothstep(0,1,plume))
 else:
  # Up to the thing and no further, no cloud of its own there: what it does on the thing is drawn on the thing.
  # At arm's length there is no jet to be seen, only the fire where it strikes: a stub of it lay along the cannon up to her hair.
  # Only when it goes up to it: then it is a short thick jet, and one sees where the fire comes from (fresh look, January 2).
  var way:Vector2=stage.on_glass(end)-stage.on_glass(muzzle)
  if met[0].z<muzzle.z-CLOSE or way.y<-26.0 and absf(way.x)<-way.y*1.3: pour(stage,muzzle,end,since,hold,now,stream,0.0)
 # The road burns where it plunges in among them, as long as somebody burns there, and dies down afterwards.
 # By the rules she burns the raiders in her line also while the jet is on a power-up. Where they burn, the road burns (Claude of the playbook, Relay 1470:
 # "the picture hides a strength she has"), lower than where the jet itself comes down.
 var burns:bool=b.boss<=0 and now-b.cores.hit_at<.45 and not b.cores.hits.is_empty()
 var falls_in:bool=burns and there and shut<.05 and met.is_empty()
 var from:=bed_from
 var upto:=bed_to
 if falls_in:
  from=stage.foe_world(270+(b.beam_x()-270)*.9,front_row)
  upto=land
  if tip.distance_to(land)>7.0: # she has picked one of them: round him
   from=Vector3(tip.x,0,tip.z+2.0)
   upto=Vector3(tip.x,0,tip.z-10.0)
 elif burns:
  # Not where a jet would come down, but where they really burn: the rows of the last strike (fresh look, January 2: "fire out of nowhere").
  var near:=Vector2(0,-INF)
  var far:=Vector2(0,INF)
  for hit in b.cores.hits:
   if hit.y>near.y: near=hit
   if hit.y<far.y: far=hit
  from=stage.foe_world(near.x,near.y)
  upto=stage.foe_world(far.x,minf(far.y,near.y-30.0))
 # It does not wander over the road: where it has to burn somewhere else it dies down here first and grows again there.
 var else_where:bool=bed>.05 and absf(from.z-bed_from.z)>9.0
 if not else_where:
  var soon:=1-exp(-dt*9.0) if bed>.05 else 1.0
  bed_from=bed_from.lerp(from,soon)
  bed_to=bed_to.lerp(upto,soon)
 bed=move_toward(bed,0.0 if else_where else 1.0 if falls_in else .62 if burns else 0.0,dt*(2.2 if else_where else 3.2 if falls_in else 2.4)) # where her own people walk it burns low

func sync(b,stage,muzzle:Vector3):
 var c=b.cores
 var now:float=b.time
 var firing:bool=b.result=="" and b.drops and c.arm==c.FIRE and c.armed_at>0
 # The last smoke can be born 1.3 seconds after release and lasts CURL.
 # Run the first empty update to retire the old batches, including on rewind.
 if not firing and bed<=.02 and now>spent+1.3+CURL and puffs.is_empty() and licks.is_empty() and not burning() and seared.is_empty(): return
 puffs.clear()
 licks.clear()
 if flows and now<burned_at: # a new run has begun: nothing of the old fire stands on the new road (flame_again.gd)
  bed=0.0
  plume=0.0
  shut=0.0
  tip=Vector3.INF
  met=[]
  seared.clear()
 glass=stage
 if stage.hero:
  her=stage.hero.position.x
  hair=stage.on_glass(stage.hero.position+Vector3.UP*5.6).x
 if stage.joiners: people=stage.joiners.places.duplicate() # as they stand now: the list itself goes on with them
 if stream: stream.hide()
 if firing:
  var since:float=now-c.armed_at
  var hold:float=c.HOLD-since
  var to:Vector3
  var front:float=b.threats[b.head] if b.head<b.threats.size() else 380.0
  if b.boss>0: to=stage.boss.position+Vector3.UP*5.0
  else: to=stage.foe_world(270+(b.beam_x()-270)*.9,clampf(front-140,250,600))+Vector3.UP*2.0
  var way:=to-muzzle
  var far:=maxf(way.length(),16.0)*1.12
  way=way.normalized()
  var side:=way.cross(Vector3.UP).normalized()
  var first:=floorf(now*RATE)
  if stream:
   var land:=to
   if b.boss<=0: land.y=.7
   if flows: burn_on(b,stage,muzzle,land,front,since,hold,now)
   else:
    met=[]
    pour(stage,muzzle,land,since,hold,now)
    if b.boss<=0: spread(stage.foe_world(270+(b.beam_x()-270)*.9,front),land,since,hold,now)
  for k in (0 if stream else int(LIFE*RATE)+1):
   var n:=first-k
   var age:float=now-n/RATE
   if age<0 or age>LIFE or age>since or hold+age<.0: continue
   var t:=age/LIFE
   # Fast out of the nozzle, slower as it opens up.
   var gone:=1-pow(1-t,1.55)
   var open:=pow(t,.85)
   var swing:=sin(n*.21)*.35+(rnd(n,1)-.5)*1.3
   var at:=muzzle+way*far*gone+side*swing*open*3.6+Vector3.UP*(rnd(n,2)-.35)*open*2.6+Vector3.UP*1.5*t*t
   at.y=maxf(at.y,.7*open)
   var size:=lerpf(.62,8.2,pow(t,.92))*lerpf(.8,1.25,rnd(n,3))
   var burned:=.30+.34*t+.36*smoothstep(.62,1,t)
   # Near the nozzle they are drawn out into tongues.
   var long:=1+4.2*pow(1-t,5)
   var flat:=Vector2(way.x,way.dot(UP)).angle()-PI*.5
   puff(at,size,size*long,flat if t<.35 else 0.0,burned,(rnd(n,4)-.5)*TAU*minf(1,t*2.2)+age*(rnd(n,5)-.5)*5,-.06+.55*pow(1-t,2),smoothstep(0,.04,age)*(1-smoothstep(.62,1,t))*.92)
  # The roaring mouth of it.
  if not stream: puff(muzzle+way*.35,.85+.12*sin(now*61),1.6,Vector2(way.x,way.dot(UP)).angle()-PI*.5,.26,0.0,.35,smoothstep(0,.1,hold))
  # Raiders it caught burn a moment longer.
  var caught:float=now-c.hit_at
  if caught<.55 and b.boss<=0 and not preload("res://stage/wreck.gd").burning:
   for i in mini(12,c.hits.size()):
    var spot:Vector3=stage.foe_world(c.hits[i].x,c.hits[i].y)
    for j in 2:
     var u:=fposmod(caught*1.9+rnd(i,6+j),1.0)
     puff(spot+Vector3((rnd(i,8+j)-.5)*1.2,1.0+3.2*u,.3),lerpf(1.6,3.6,u),lerpf(1.6,3.6,u),0,.32+.6*u,TAU*rnd(i,10+j)+u*2,.15*(1-u),(1-smoothstep(.35,.55,caught))*sin(PI*clampf(u*1.1+.05,0,1))*.85)
 if not firing: met=[]
 if flows:
  if not firing:
   tip=Vector3.INF
   bed=maxf(0,bed-clampf(now-burned_at,0,.1)*2.4)
  if bed>.02: spread(bed_from,bed_to,9.0,1.0,now,bed)
  sear(stage,now,muzzle.z)
  if not seared.is_empty(): wash(muzzle,muzzle,now-c.armed_at if firing else 9.0,c.HOLD-(now-c.armed_at) if firing else 0.0,now)
 if firing:
  lit=c.armed_at
  spent=now
 if now<spent: spent=-10.0
 smoke(muzzle,now)
 node.visible=not puffs.is_empty()
 fill(batch,puffs)
 fill(lick_batch,licks)

# For whoever else breathes this fire: begin, pour and lick, finish.
func begin():
 puffs.clear()
 licks.clear()
 stream.hide()
func finish():
 node.visible=not puffs.is_empty()
 fill(batch,puffs)
 fill(lick_batch,licks)

func fill(into:MultiMesh,from:Array):
 into.visible_instance_count=mini(MOST,from.size())
 if from.is_empty(): return
 from.sort_custom(func(p,q): return p[0]<q[0])
 for i in mini(MOST,from.size()):
  var p:Array=from[i]
  var right:=Vector3.RIGHT*cos(p[4])+UP*sin(p[4])
  var up:=UP*cos(p[4])-Vector3.RIGHT*sin(p[4])
  into.set_instance_transform(i,Transform3D(Basis(right*p[2],up*p[3],LENS),p[1]))
  into.set_instance_custom_data(i,p[5])
