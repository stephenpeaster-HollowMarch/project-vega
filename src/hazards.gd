extends RefCounted

# A run of laser gates rolls down the road before each boss. Each leaves a
# third of the road open, on the other side from the one before, so the way
# through is a zigzag. Shots pass freely. Positions along the road are in
# metres, across it in the commander's own units.
# The last wave sends a war train down one half of the road instead.
const WARN:=1.7 # the marked path is shown this long before they move
const FIRST:=.5 # and this much longer the first time she ever meets them
const PACE:=16.5
const TRAIN_PACE:=36.0
const TRAIN_LONG:=27.0
const FAR:=-88.0
const BETWEEN:=[27.0,25.0,23.0] # metres from one gate to the next, by wave
const DEEP:=.8
const BODY:=9.0
var born:=INF
var warn:=WARN
var count:=2
var gap:=27.0
var side:=1.0 # which side the first gate blocks, or the train takes
var train:=false
var struck:=false
var cleared:=false

func begin(wave:int,now:float,pick:int):
 born=now
 warn=WARN+(FIRST if wave==0 else 0.0)
 train=wave==2
 count=1 if train else 2+clampi(wave,0,2)
 gap=BETWEEN[clampi(wave,0,2)]
 side=1.0 if absi(pick)%2==0 else -1.0
 struck=false
 cleared=false

func pace()->float: return TRAIN_PACE if train else PACE

func front(now:float)->float: return FAR+pace()*maxf(0,now-born-warn)

func deep()->float: return TRAIN_LONG if train else DEEP

func length()->float: return gap*(count-1)+deep()

func active(now:float)->bool: return now>=born and front(now)-length()<36

func blocks_right(gate:int)->bool: return (side>0)==(gate%2==0)

# How far across the beams of a gate reach: [from x, to x].
func span(gate:int)->Vector2:
 if train: return Vector2(262,INF) if side>0 else Vector2(-INF,278)
 return Vector2(190,INF) if blocks_right(gate) else Vector2(-INF,350)

func open_x(gate:int)->float:
 if train: return 150.0 if side>0 else 390.0
 return 118.0 if blocks_right(gate) else 422.0

func touches(now:float,x:float,z:float)->bool:
 if now<born+warn: return false
 for gate in count:
  var at:=front(now)-gap*gate
  var reach:=span(gate)
  if z<=at+.7 and z>=at-deep()-.7 and x>reach.x+BODY and x<reach.y-BODY: return true
 return false

# The gate she has to pass next.
func next_gate(now:float,z:float)->int:
 for gate in count:
  if front(now)-gap*gate-deep()<=z+1: return gate
 return count-1

func way(now:float,z:float)->float: return open_x(next_gate(now,z))
