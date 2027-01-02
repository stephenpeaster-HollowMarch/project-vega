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

# FIRE THAT MEETS A THING (Stephen, 197, January 1: "Could we improve the way the flamethrower moves through objects"). It went into the canister
# in front of her and came out behind it. Now it breaks on its front, climbs it, and runs round the side that is nearer to her aim.
static var flows:=false
var bent:=0.0 # how far the jet swings aside now
var bent_at:=-1.0
var bent_to:=1.0 # and where on its way
var gun_was:=Vector3.INF
var met:=[] # what stands in its way: foot, half as wide, how tall, the side it runs round, where the straight jet hits (from its middle), how far along
var touched:=[] # the last thing it met, for the tongues that still burn on it
var met_from:=-1.0
var met_till:=-1.0
const MOST_ASIDE:=2.1 # metres. Fire is pressed aside by what it hits, it is no hose that is laid around a corner
func meet(stage,muzzle:Vector3,to:Vector3,now:float):
 var before:=met
 met=[]
 for thing in stage.solids:
  var foot:Vector3=thing[0]
  if foot.z>muzzle.z-.3 or foot.z<to.z: continue
  var t:float=(muzzle.z-foot.z)/maxf(.1,muzzle.z-to.z)
  var off:float=lerpf(muzzle.x,to.x,t)-foot.x
  if absf(off)>thing[1]*.92 or not met.is_empty() and met[0].z>foot.z: continue
  # Round the side she aims at, unless the other edge is much nearer. On the same thing it stays on its side.
  var side:=signf(to.x-foot.x) if absf(to.x-foot.x)>.4 else -signf(foot.x)
  if side==0: side=1.0
  if absf(side*(thing[1]+.35)-off)>MOST_ASIDE: side=-side
  if not before.is_empty() and absf(before[0].x-foot.x)<.4 and absf(before[0].z-foot.z)<1.2 and absf(float(before[3])*(thing[1]+.35)-off)<MOST_ASIDE+.5: side=before[3]
  met=[foot,thing[1],thing[2],side,off,t]
 if met.is_empty():
  if not touched.is_empty():
   # It rides on along the belt while the last tongues burn on it.
   for thing in stage.solids: if absf(thing[0].x-touched[0].x)<.4 and absf(thing[0].z-touched[0].z)<1.2: touched[0]=thing[0]
  return
 if now<met_from or now-met_till>.15 or touched.is_empty() or absf(touched[0].x-met[0].x)>.5: met_from=now
 met_till=now
 touched=met.duplicate()

# Where the jet hits the front it bursts: tongues start at that very spot, fan out over the metal, most of them up and round the edge.
func splash(since:float,hold:float,muzzle:Vector3,to:Vector3,now:float):
 if touched.is_empty(): return
 if now<met_from or now-met_till>.5:
  touched=[]
  return
 var foot:Vector3=touched[0]
 var half:float=touched[1]
 var side:float=touched[3]
 var t:float=touched[5]
 var hit:=Vector3(foot.x+clampf(touched[4],-half*.8,half*.8),lerpf(muzzle.y,to.y,pow(t,1.3)),foot.z)+LENS*1.7
 var rate:=34.0
 for k in 15:
  var n:=floorf(now*rate)-k
  var born:=n/rate
  var u:=(now-born)/.40
  if u<0 or u>1 or born<met_from or born>met_till+.01 or born<now-since+.06 or born>now+hold: continue
  # From a little against the edge to flat round it, the most of them between.
  var fan:=lerpf(-.45,1.55,pow(rnd(n,41),.85))
  var tall:=lerpf(1.5,2.9,rnd(n,46))*(.55+.45*sin(PI*minf(1,u*1.3+.18)))
  var lean:=-side*fan
  var up:=UP*cos(lean)-Vector3.RIGHT*sin(lean)
  var at:=hit+Vector3((rnd(n,42)-.5)*.35,(rnd(n,43)-.5)*.35,0)+up*tall*.47
  licks.append([at.z,at,tall*.9*(-1.0 if rnd(n,50)>.5 else 1.0),tall,lean,Color(.10+u*.80,0,0,1)])
 # The bright heart of it.
 if now-met_till<.03:
  for k in 2:
   var beat:=.5+.5*sin(now*47.0+k*2.1)
   puff(hit+LENS*.1,lerpf(.85,1.25,beat),lerpf(.85,1.25,beat),0,.28+.05*k,now*(3.0-5.0*k),.55,.95)

func pour(stage,muzzle:Vector3,to:Vector3,since:float,hold:float,now:float):
 var eye:Vector3=stage.cam.global_position
 var near:=(eye-muzzle).dot(LENS)
 var deep:=(eye-to).dot(LENS)
 if near<.1 or deep<.1: return
 # How long it looks at her own distance decides how big it is drawn.
 var tall:=clampf((eye+(to-eye)*near/deep-muzzle).length()/HEART,5.0,30.0)
 stream.show()
 var ink:ShaderMaterial=stream.material_override
 ink.set_shader_parameter("muzzle",muzzle)
 ink.set_shader_parameter("tip",to)
 ink.set_shader_parameter("wide",tall*.5625)
 ink.set_shader_parameter("tall",tall)
 # It shoots out in a few pictures and runs dry just as fast.
 ink.set_shader_parameter("out_now",smoothstep(-.03,.16,since))
 ink.set_shader_parameter("dry",1-smoothstep(0,.22,hold))
 ink.set_shader_parameter("shot",float(int(now*PACE)%FRAMES))
 # Round the thing in its way: how far aside, and where along the way.
 var aside:=0.0 if met.is_empty() else clampf(float(met[3])*(float(met[1])+.35)-float(met[4]),-MOST_ASIDE,MOST_ASIDE)
 # It swings over and back quickly. When her gun changes sides it is another jet: nothing of the old bend goes along.
 var same:=now>=bent_at and now-bent_at<.3 and gun_was.distance_to(muzzle)<.7
 bent=lerpf(bent,aside,1-exp(-clampf(now-bent_at,0,.1)*(18.0 if not met.is_empty() else 34.0))) if same else aside
 bent_at=now
 gun_was=muzzle
 if not met.is_empty(): bent_to=float(met[5])
 ink.set_shader_parameter("detour",Vector2(bent,bent_to))

# Where it dives in between them it splashes, and fire licks up all around.
func spread(first_row:Vector3,to:Vector3,since:float,hold:float,now:float):
 var first:=floorf(now*26.0)
 for k in 20:
  var n:=first-k
  var born:=n/26.0
  var u:=(now-born)/.62
  if u<0 or u>1 or born<now-since+.10 or born>now+hold: continue
  var deep:=.10+1.05*pow(rnd(n,22),1.2)
  var row:=first_row.lerp(to,deep)
  var at:=Vector3(row.x+(rnd(n,21)-.5)*lerpf(3.0,9.0,sqrt(deep)),0,row.z)
  var tall:=lerpf(3.4,6.6,rnd(n,23))
  licks.append([at.z,at+UP*tall*.487,tall*(-1.0 if rnd(n,25)>.5 else 1.0),tall,0.0,Color(.27+u*.729,0,0,1)])
 # The highest flames where the stream dives in.
 for k in 6:
  var n:=floorf(now*9.0)-k
  var u:=(now-n/9.0)/.60
  if u<0 or u>1 or n/9.0<now-since+.10: continue
  var spot:=first_row.lerp(to,.30+.5*rnd(n,33))
  var tall:=lerpf(6.5,9.5,rnd(n,34))
  licks.append([spot.z,Vector3(spot.x+(rnd(n,31)-.5)*3.6,0,spot.z)+UP*tall*.487,tall*.8*(-1.0 if rnd(n,35)>.5 else 1.0),tall,0.0,Color(.27+u*.729,0,0,1)])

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
  var thick:=lerpf(1.0,.55,smoothstep(0,1.3,born-spent))
  var at:=muzzle+Vector3(.35+1.0*u+sin(n*1.7+u*4.0)*.25*u,.10+2.1*u,.25)
  var wide:=lerpf(.40,1.15,sqrt(u))*thick
  puff(at,wide,wide,0,(.88 if u<.80 else .95),rnd(n,12)*TAU+u*1.2,0.0,1-smoothstep(.72,1.0,u))

func puff(at:Vector3,wide:float,tall:float,angle:float,burned:float,turn:float,glow:float,solid:float):
 if puffs.size()>=MOST or solid<=.01: return
 puffs.append([at.z,at,wide,tall,angle,Color(burned,turn,glow,solid)])

func sync(b,stage,muzzle:Vector3):
 var c=b.cores
 var now:float=b.time
 var firing:bool=b.result=="" and b.drops and c.arm==c.FIRE and c.armed_at>0
 # The last smoke can be born 1.3 seconds after release and lasts CURL.
 # Run the first empty update to retire the old batches, including on rewind.
 if not firing and now>spent+1.3+CURL and puffs.is_empty() and licks.is_empty() and not burning(): return
 puffs.clear()
 licks.clear()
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
   if flows: meet(stage,muzzle,land,now)
   else: met=[]
   pour(stage,muzzle,land,since,hold,now)
   if flows: splash(since,hold,muzzle,land,now)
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
