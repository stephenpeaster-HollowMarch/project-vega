extends RefCounted

# Real little fireworks over the chest (Stephen, 147): a rocket climbs with a tail of
# sparks, pops, and every spark flies, sinks and goes out on its own. When and where
# stands in src/jackpot.gd. Each spark is written once, its way follows from the clock
# in sparks.gdshader.
const Jackpot:=preload("res://src/jackpot.gd")
const TAIL:=12
const RING:=26
const HEART:=14
const EACH:=TAIL+RING+HEART+1
const AT_ONCE:=16
const LIVES:=1.75 # seconds after the pop
const UP:=Vector3(0,.9703,-.2419)
const LENS:=Vector3(0,.2419,.9703)
const DEEP:=1.4 # metres behind the chest
var mesh:=MultiMesh.new()
var node:=MultiMeshInstance3D.new()
var paint:=ShaderMaterial.new()
var written:=-INF
var next:=0

func _init(parent:Node3D):
 var quad:=QuadMesh.new()
 quad.size=Vector2.ONE*2
 paint.shader=preload("res://stage/sparks.gdshader")
 paint.render_priority=10
 mesh.transform_format=MultiMesh.TRANSFORM_3D
 mesh.use_colors=true
 mesh.mesh=quad
 mesh.instance_count=EACH*AT_ONCE
 for i in mesh.instance_count: mesh.set_instance_transform(i,Transform3D(Basis(Vector3.ZERO,Vector3(-99,1,0),Vector3.ZERO),Vector3.ZERO))
 node.multimesh=mesh
 node.material_override=paint
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.custom_aabb=AABB(Vector3(-60,-10,-160),Vector3(120,90,190))
 node.hide()
 parent.add_child(node)

static func rnd(i:int,salt:float)->float: return fposmod(sin(i*12.9898+salt*78.233)*43758.5453,1.0)

# Column 0: its way over the picture (x, y) in metres and its size. Column 1: when it
# is born, how long it lives, what it is (0 tail, 1 spark, 2 the pop). Column 3: where.
func spark(i:int,at:Vector3,way:Vector2,size:float,born:float,lives:float,kind:float,seed:float,tint:Color):
 mesh.set_instance_transform(i,Transform3D(Basis(Vector3(way.x,way.y,size),Vector3(born,lives,kind),Vector3(seed,0,0)),at))
 mesh.set_instance_color(i,tint)

func write(n:int,shell:Array,place:Vector3,metre:float):
 var slot:=(n%AT_ONCE)*EACH
 var pop:float=shell[0]+Jackpot.CLIMB
 var at:Vector3=place+Vector3.RIGHT*shell[1]/metre+UP*shell[2]/metre-LENS*DEEP
 var wide:float=shell[3]/metre*.5
 var foot:Vector3=place+Vector3.RIGHT*shell[1]*.72/metre+UP*20.0/metre-LENS*DEEP
 for i in TAIL:
  # The head first, behind it the sparks it loses.
  var u:=i/float(TAIL)
  var born:float=shell[0]+Jackpot.CLIMB*u
  var climb:=1-pow(1-u,1.9)
  if i==0: spark(slot,foot,Vector2((at-foot).dot(Vector3.RIGHT),(at-foot).dot(UP)),4.6/metre,shell[0],Jackpot.CLIMB,0,rnd(n,9),Color.WHITE.lerp(shell[4],.25))
  else: spark(slot+i,foot.lerp(at,climb),Vector2((rnd(n*31+i,1)-.5)*14/metre,-16/metre),3.1/metre,born,.42,1,rnd(n*31+i,2),Color("ffd27a"))
 var turn:=rnd(n,3)*TAU
 for i in RING:
  var angle:=turn+TAU*i/RING
  var far:=1.0
  match int(shell[6]):
   0: far=lerpf(.93,1.0,rnd(n*31+i,4)) # a ring
   1: far=lerpf(.45,1.0,rnd(n*31+i,4)) # a ball
   2: far=1.0 if i%2==0 else .66 # two rings
   3: far=lerpf(.50,1.12,pow(absf(cos((angle-turn)*2.5)),1.6)) # a star
  spark(slot+TAIL+i,at,Vector2.from_angle(angle)*wide*far,(5.6 if i%2==0 else 4.4)*shell[3]/220.0/metre,pop,LIVES*lerpf(.72,1.0,rnd(n*31+i,5)),1,rnd(n*31+i,6),shell[4])
 for i in HEART:
  var angle:=turn+TAU*(i+.5)/HEART
  spark(slot+TAIL+RING+i,at,Vector2.from_angle(angle)*wide*lerpf(.28,.52,rnd(n*31+i,7)),4.4*shell[3]/220.0/metre,pop,LIVES*lerpf(.55,.8,rnd(n*31+i,8)),1,rnd(n*31+i,6),shell[5])
 spark(slot+EACH-1,at,Vector2.ZERO,wide*.50,pop-.02,.13,2,rnd(n,6),shell[4])

func sync(b,stage,age:float,place:Vector3,metre:float):
 var all:Array=Jackpot.rockets(b)
 if written!=b.cleared_at:
  written=b.cleared_at
  next=0
  for i in mesh.instance_count: mesh.set_instance_transform(i,Transform3D(Basis(Vector3.ZERO,Vector3(-99,1,0),Vector3.ZERO),Vector3.ZERO))
 # Written just before it leaves. What a tap jumped over is left out.
 while next<all.size() and all[next][0]<=age+.05:
  if age<all[next][0]+Jackpot.CLIMB+LIVES: write(next,all[next],place,metre)
  next+=1
 node.visible=next>0 and age<all[-1][0]+Jackpot.CLIMB+LIVES
 paint.set_shader_parameter("clock",age)
 # Each pop lights the bridge in its colour.
 var lit:=0
 for n in range(maxi(0,next-6),next):
  var gone:float=age-all[n][0]-Jackpot.CLIMB
  if gone<0 or gone>.7 or lit>=2: continue
  lit+=1
  stage.lamps.extra.append([place+Vector3.RIGHT*all[n][1]/metre+UP*all[n][2]/metre*.6,16.0,1.1*exp(-gone*5),all[n][4],1.0])
