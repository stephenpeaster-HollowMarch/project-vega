extends RefCounted

# Soldiers who burst out of a broken cage, jump off the belt and run back to
# the squad: as many as the number on it (Stephen, December 31). The head count changed
# the moment the cage broke, but nobody stands in the ranks before he has run there.
const MOST:=96
const PARTY:=40 # the most that leave one cage
const RUN:=1.12 # seconds to the squad
const STREAM:=1.25 # a big pack takes no longer than this to empty
const TALL:=4.88
var runners:=[] # [born, from, slot, side, seed]
var batch:=MultiMesh.new()
var data:=PackedFloat32Array()
var last:=-1.0
var places:=PackedVector3Array() # where they run at this moment

func _init(parent:Node3D,quad:ArrayMesh):
 var paint:=ShaderMaterial.new()
 paint.shader=preload("res://stage/join.gdshader")
 paint.set_shader_parameter("sheet",preload("res://stage/join.png"))
 # Whoever runs before the fire is seen before it: the jet goes past behind and above him, nobody burns (fresh looks, January 2).
 paint.render_priority=4 if preload("res://stage/jet.gd").flows else 2
 quad.surface_set_material(0,paint)
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_custom_data=true
 batch.mesh=quad
 batch.instance_count=MOST
 batch.visible_instance_count=0
 data.resize(MOST*16)
 var node:=MultiMeshInstance3D.new()
 node.multimesh=batch
 node.custom_aabb=AABB(Vector3(-40,-2,-120),Vector3(80,30,150))
 parent.add_child(node)

# first: the first free place in the ranks. Returns [place, when he gets there].
func free_all(now:float,from:Vector3,side:int,count:int,first:int,ranks:int)->Array:
 var many:=mini(count,PARTY)
 var gap:=minf(.055,STREAM/maxf(1,many))
 var arrive:=[]
 for k in many:
  if runners.size()>=MOST: runners.pop_front()
  var seed:=fposmod(now*13.7+k*.618,1.0)
  var own:=first+k<ranks
  var runner:=[now+.05+k*gap,from+Vector3((seed-.5)*1.9,0,.9+.9*fposmod(k*.382,1.0)*float(many>14)),first+k if own else (int(seed*97)+k)%ranks,side,seed]
  runners.append(runner)
  if own: arrive.append([runner[2],runner[0]+life(runner)])
 # A pack larger than the party: the rest is there with the last of them.
 for k in range(many,mini(count,ranks-first)): arrive.append([first+k,now+.05+many*gap+RUN])
 return arrive

func sync(now:float,place:Callable):
 if now<last: runners.clear()
 places.clear()
 last=now
 runners=runners.filter(func(r): return now-r[0]<life(r))
 # Far to near, so blending needs no sorting.
 var drawn:=[]
 for r in runners:
  var age:float=now-r[0]
  if age<0: continue
  var f:=age/life(r)
  var goal:Vector3=place.call(r[2])
  # Down off the belt first, then across the road to the ranks.
  var pos:Vector3=r[1].lerp(goal,pow(f,1.12))
  pos.x=lerpf(r[1].x,goal.x,smoothstep(0,.85,f))
  pos.y=1.5*sin(PI*minf(1,age/.34)) if age<.34 else 0.0
  drawn.append([pos,r,f,age])
  places.append(pos)
 drawn.sort_custom(func(a,b): return a[0].z<b[0].z)
 var base:=0
 for d in drawn:
  var size:float=TALL*lerpf(.72,1,smoothstep(0,.35,d[2]))
  data[base]=size*.75
  data[base+5]=size
  data[base+10]=size
  data[base+3]=d[0].x
  data[base+7]=d[0].y
  data[base+11]=d[0].z
  data[base+12]=1.0 if d[1][3]>0 else 0.0
  data[base+13]=d[3]*1.75+d[1][4]
  data[base+14]=smoothstep(0,.05,d[3])*(1-smoothstep(.88,1,d[2]))
  data[base+15]=maxf(0,1-d[3]/.22)
  base+=16
 batch.visible_instance_count=drawn.size()
 if not drawn.is_empty(): batch.buffer=data

func life(_r:Array)->float: return RUN
