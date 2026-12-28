extends RefCounted

# Fixed slots keep the front ranks together as the squad grows or takes losses.
# The rear follows the commander's path by up to four simulation ticks.
const RANKS := 16
const CAPACITY := 256
const REACH:=194.0
const OLD_REACH:=170.0

static func advance(x:float,lane:int,dt:float,reach:=REACH)->float:
 # Keep the original lane crossing time as the playable area widens.
 return move_toward(x,270+(lane-1)*reach,dt*1450*(reach/OLD_REACH))

var points:=PackedVector2Array()
var slots:=PackedVector2Array()
var trail:=PackedFloat32Array()
var revision:=0
var remaining:=0
var spread:=0.0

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

# Open the rear ranks as the squad grows. Keep the outer files on the
# bridge when a commander takes a side lane. Advance only on physics ticks.
func follow(x:float,count:int=0):
 var target:=smoothstep(80.0,240.0,float(count))
 if spread!=target:
  spread=move_toward(spread,target,1.0/20)
  remaining=maxi(remaining,1)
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
  var depth:=t*.25
  center=lerpf(center,270,spread*(.23+.31*depth)*minf(1,rank/3.0))
  var width:=1+spread*(.38+.25*depth)
  # Pull broad ranks inward as a group, preserving the spacing of each file.
  var margin:=(minf(8.5,1.5+rank*2)*9.7+2.3)*width+13
  center=clampf(center,margin,540-margin)
  for j in mini(18,4+rank*4):
   points[index].x=slots[index].x*width+center
   index+=1
 revision+=1

# The bridge renderer uses a short bound. Lane selection and targeting
# still change on the input tick. Keep advance() for earlier recordings.
var launch:=270.0
var destination:=270.0
var flight:=1.0
var duration:=.25
var recovery:=1.0

func bound(x:float,lane:int,dt:float)->float:
 var target:=270.0+(lane-1)*REACH
 if target!=destination:
  launch=x
  destination=target
  duration=clampf(.10+.15*absf(target-x)/REACH,.12,.4)
  flight=0
  recovery=0
 if flight<1:
  flight=minf(1,flight+dt/duration)
  if flight>.99999: flight=1
 else:
  recovery=minf(1,recovery+dt/.15)
 return lerpf(launch,destination,smoothstep(0,1,flight))
