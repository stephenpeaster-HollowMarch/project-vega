extends RefCounted

# Fixed slots keep the front ranks together as the squad grows or takes losses.
# The rear follows the commander's path by up to four simulation ticks.
const RANKS := 16
const CAPACITY := 256
var points:=PackedVector2Array()
var slots:=PackedVector2Array()
var trail:=PackedFloat32Array()
var revision:=0
var remaining:=0

func _init():
 trail.resize(5)
 trail.fill(270)
 for rank in RANKS:
  var width:=mini(18,4+rank*4)
  for j in width:
   var side:=1 if j%2 else -1
   var file:=floorf(j/2.0)+.5
   var dx:=side*file*9.7+(-2.3 if rank%2 else 2.3)
   slots.append(Vector2(dx,748+rank*6.55+file*.55))
 assert(slots.size()==CAPACITY)
 points=slots.duplicate()
 rebuild()

func follow(x:float):
 if x!=trail[0]:
  remaining=trail.size()
 if remaining==0: return
 for i in range(trail.size()-1,0,-1):
  trail[i]=trail[i-1]
 trail[0]=x
 remaining-=1
 rebuild()

func rebuild():
 var index:=0
 for rank in RANKS:
  var t:=rank*4.0/(RANKS-1)
  var start:=mini(3,int(t))
  var center:=lerpf(trail[start],trail[start+1],t-start)
  for j in mini(18,4+rank*4):
   points[index].x=slots[index].x+center
   index+=1
 revision+=1
