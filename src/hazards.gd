extends RefCounted

# Things that roll down the road and cannot be shot away: a siege wall with
# one doorway, two laser gates with opposite openings, and a war train that
# takes half the road. Bullets stop at them. Positions along the road are in
# metres, across it in the commander's own units.
enum Kind { WALL, GATES, TRAIN }
const NAMES:=["SIEGE WALL","LASER GATES","WAR TRAIN"]
const WARN:=[1.7,1.7,2.1] # the marked path is shown this long before it moves
const PACE:=[15.5,16.5,36.0]
const FAR:=-88.0
const DOOR:=62.0 # half of the doorway
const BETWEEN:=27.0 # metres from one laser gate to the next
const TRAIN_LONG:=27.0
const DOORS:=[104.0,186.0,270.0,354.0,436.0]
var kind:=Kind.WALL
var born:=INF
var open_x:=270.0
var side:=1.0 # which side is blocked first, or where the train runs
var struck:=false
var cleared:=false

func begin(what:int,now:float,pick:int):
 kind=what as Kind
 born=now
 open_x=DOORS[absi(pick)%DOORS.size()]
 side=1.0 if absi(pick/7)%2==0 else -1.0
 struck=false
 cleared=false

func front(now:float)->float: return FAR+PACE[kind]*maxf(0,now-born-WARN[kind])

func length()->float: return 1.6 if kind==Kind.WALL else BETWEEN+.8 if kind==Kind.GATES else TRAIN_LONG

func active(now:float)->bool: return now>=born and front(now)-length()<36

# What is in the way: [metres behind the front, depth, from x, to x].
func parts()->Array:
 match kind:
  Kind.WALL: return [[0.0,1.6,-INF,open_x-DOOR],[0.0,1.6,open_x+DOOR,INF]]
  Kind.GATES:
   # The first gate leaves one third of the road, the second the opposite one.
   var first:=[0.0,.8,190.0,INF] if side>0 else [0.0,.8,-INF,350.0]
   var second:=[BETWEEN,.8,-INF,350.0] if side>0 else [BETWEEN,.8,190.0,INF]
   return [first,second]
 return [[0.0,TRAIN_LONG,262.0,INF] if side>0 else [0.0,TRAIN_LONG,-INF,278.0]]

const BODY:=9.0
func touches(now:float,x:float,z:float)->bool:
 if now<born+WARN[kind]: return false
 var lead:=front(now)
 for part in parts():
  if z<=lead-part[0]+.7 and z>=lead-part[0]-part[1]-.7 and x>part[2]+BODY and x<part[3]-BODY: return true
 return false

# Where a shot straight up the road from x stops, or -INF when it is free.
func stops(now:float,x:float,z:float)->float:
 if now<born+WARN[kind]: return -INF
 var best:=-INF
 for part in parts():
  var at:float=front(now)-part[0]
  if at<z and x>part[2] and x<part[3]: best=maxf(best,at)
 return best

# The middle of the way through that she needs next, for the marked path.
func way(now:float,z:float)->float:
 match kind:
  Kind.WALL: return open_x
  Kind.GATES:
   var past:=front(now)-.8>z+1
   return (118.0 if side>0 else 422.0) if not past else (422.0 if side>0 else 118.0)
 return 150.0 if side>0 else 390.0
