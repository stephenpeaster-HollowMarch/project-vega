extends RefCounted

# The fire weapon: a stream of filmed flames that flies from her muzzle down the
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

func _init(parent:Node3D):
 var quad:=QuadMesh.new()
 quad.size=Vector2.ONE
 var paint:=ShaderMaterial.new()
 paint.shader=preload("res://stage/jet.gdshader")
 paint.set_shader_parameter("sheet",preload("res://stage/puffs.png"))
 paint.render_priority=3
 quad.material=paint
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_custom_data=true
 batch.mesh=quad
 batch.instance_count=MOST
 batch.visible_instance_count=0
 node.multimesh=batch
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.custom_aabb=AABB(Vector3(-60,-5,-260),Vector3(120,60,300))
 node.hide()
 parent.add_child(node)

static func rnd(i:float,salt:float)->float: return fposmod(sin(i*12.9898+salt*78.233)*43758.5453,1.0)

func puff(at:Vector3,wide:float,tall:float,angle:float,burned:float,turn:float,glow:float,solid:float):
 if puffs.size()>=MOST or solid<=.01: return
 puffs.append([at.z,at,wide,tall,angle,Color(burned,turn,glow,solid)])

func sync(b,stage,muzzle:Vector3):
 puffs.clear()
 var c=b.cores
 var now:float=b.time
 if b.result=="" and b.drops and c.arm==c.FIRE and c.armed_at>0:
  var since:float=now-c.armed_at
  var hold:float=c.HOLD-since
  var to:Vector3
  if b.boss>0: to=stage.boss.position+Vector3.UP*5.0
  else:
   var front:float=b.threats[b.head] if b.head<b.threats.size() else 380.0
   to=stage.foe_world(270+(b.beam_x()-270)*.9,clampf(front-140,250,600))+Vector3.UP*2.0
  var way:=to-muzzle
  var far:=maxf(way.length(),16.0)*1.12
  way=way.normalized()
  var side:=way.cross(Vector3.UP).normalized()
  var first:=floorf(now*RATE)
  for k in int(LIFE*RATE)+1:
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
  puff(muzzle+way*.35,.85+.12*sin(now*61),1.6,Vector2(way.x,way.dot(UP)).angle()-PI*.5,.26,0.0,.35,smoothstep(0,.1,hold))
  # Raiders it caught burn a moment longer.
  var caught:float=now-c.hit_at
  if caught<.55 and b.boss<=0:
   for i in mini(12,c.hits.size()):
    var spot:Vector3=stage.foe_world(c.hits[i].x,c.hits[i].y)
    for j in 2:
     var u:=fposmod(caught*1.9+rnd(i,6+j),1.0)
     puff(spot+Vector3((rnd(i,8+j)-.5)*1.2,1.0+3.2*u,.3),lerpf(1.6,3.6,u),lerpf(1.6,3.6,u),0,.32+.6*u,TAU*rnd(i,10+j)+u*2,.15*(1-u),(1-smoothstep(.35,.55,caught))*sin(PI*clampf(u*1.1+.05,0,1))*.85)
 node.visible=not puffs.is_empty()
 batch.visible_instance_count=puffs.size()
 if puffs.is_empty(): return
 puffs.sort_custom(func(p,q): return p[0]<q[0])
 for i in puffs.size():
  var p:Array=puffs[i]
  var right:=Vector3.RIGHT*cos(p[4])+UP*sin(p[4])
  var up:=UP*cos(p[4])-Vector3.RIGHT*sin(p[4])
  batch.set_instance_transform(i,Transform3D(Basis(right*p[2],up*p[3],LENS),p[1]))
  batch.set_instance_custom_data(i,p[5])
