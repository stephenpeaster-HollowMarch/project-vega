extends RefCounted

# THE DUEL (Stephen, December 30; docs/tap-targets.md). The Dreadnought comes for
# her in one great attack, seen in film shots. Targets open on his body, every
# tap is a shot at that spot. All hit: the attack breaks. One missed: it lands
# and always costs a life. Only rules and times here, the picture is in
# duel_view.gd. Its clock runs in real seconds, the battle stands still.
# The film goes on without a stop, targets open at set moments of it. A miss cuts
# to the last moment of his blow, and it lands.
enum Part { WARNING, SHOT, STRIKE, BROKEN, LANDED, OVER }
const WARNING:=1.15
const BROKEN:=91/24.0
const LANDED:=62/24.0
const LIFE:=[1.7,1.25,.95] # how long a target stays open, easy, medium, hard ("much faster", Stephen)
const SEEN:=.30 # after a miss: so long one sees which one it was
const BLOW:=.85 # and so much of the blow
const POINTS:=500
# Places on the still pictures, in their own pixels (756 by 1344). Only for when
# the film is not there. In the film the places are in duel_path.gd.
const SIZE:=Vector2(756,1344)
# The charge (his pick, December 30): he launches, he storms, he strikes.
const SHOTS:=["start","charge","blow"]
const BEGIN:={"start":0.0,"charge":95/24.0,"blow":191/24.0} # in the joined film
const LONG:={"start":95/24.0,"charge":4.0,"blow":4.0}
const END:=287/24.0 # then the broken attack, then the one that lands
const AT:={
 "charge":{"knee":Vector2(309,818),"shoulder":Vector2(600,384),"collar":Vector2(500,640)},
 "start":{"shoulder":Vector2(236,492),"chest":Vector2(356,606)},
 "blow":{"stump":Vector2(206,680),"head":Vector2(386,360),"chest":Vector2(380,560)}}
# Each round: where a shot is entered (the first shows all of it, later ones are
# shorter), then every target with its moment in the shot. The third is the last,
# then the shield is gone.
const ENTER:=[{"start":0.0,"charge":0.0,"blow":0.0},{"start":1.1,"charge":.9,"blow":.4},{"start":1.1,"charge":.9,"blow":.4}]
const ROUNDS:=[
 {"start":[["shoulder",1.1],["chest",1.9]],"charge":[["knee",.5],["collar",1.3],["shoulder",1.9]],"blow":[["stump",.5],["head",1.5]]},
 {"start":[["chest",1.45],["shoulder",1.9]],"charge":[["knee",1.3],["shoulder",1.6],["collar",1.95]],"blow":[["stump",.8],["head",1.3],["chest",1.9]]},
 {"start":[["shoulder",1.4],["chest",1.75]],"charge":[["knee",1.25],["collar",1.55],["shoulder",1.85]],"blow":[["head",.7],["stump",1.15],["chest",1.7]]}]
const HARDER:={"charge":["knee",2.7],"blow":["stump",2.7]} # one more on hard

var level:=1
var turn:=0 # which of the rounds
var part:=Part.WARNING
var shot:=0
var clock:=0.0 # in this part
var total:=0.0
var hits:=[] # when each target of this shot was hit, or -1
var last:=-1
var last_at:=-10.0 # by the total clock
var missed:=-1 # the target that ran out, and when, in its shot
var missed_at:=0.0

func start(level_:int,turn_:int):
 level=level_
 turn=clampi(turn_,0,ROUNDS.size()-1)
 part=Part.WARNING
 shot=0
 clock=0
 total=0
 last=-1
 last_at=-10
 missed=-1
 hits=[]

func scene()->String: return SHOTS[shot]
func marks()->Array:
 var out:Array=ROUNDS[turn][scene()].duplicate()
 if level==2 and HARDER.has(scene()): out.append(HARDER[scene()])
 return out
# For the check: how many targets a shot has.
func count(level_:int,turn_:int,shot_:int)->int:
 start(level_,turn_)
 shot=shot_
 return marks().size()
func spot(i:int)->String: return marks()[i][0]
func place(i:int)->Vector2: return AT[scene()][spot(i)]
func enter()->float: return ENTER[turn][scene()]
func opens(i:int)->float: return marks()[i][1]-enter()
func age(i:int)->float: return clock-opens(i)
func is_open(i:int)->bool: return part==Part.SHOT and i<hits.size() and hits[i]<0 and age(i)>=0
func left(i:int)->float: return clampf(1-age(i)/LIFE[level],0,1)
# How long the end of his blow is seen after a miss. In the last shot it simply goes on.
func goes_on()->bool: return scene()=="blow" and LONG.blow-missed_at<=SEEN+BLOW+.5
func strike()->float: return LONG.blow-missed_at if goes_on() else SEEN+BLOW
# Which moment of the joined film belongs to now.
func film_at()->float:
 match part:
  Part.SHOT: return BEGIN[scene()]+enter()+clock
  Part.STRIKE:
   if goes_on() or clock<SEEN: return BEGIN[scene()]+missed_at+clock
   return END-(strike()-clock)
  Part.BROKEN: return END+clock
  Part.LANDED: return END+BROKEN+clock
  Part.OVER: return END+BROKEN+(0.0 if all_hit() else LANDED)
 return BEGIN[SHOTS[0]]+ENTER[turn][SHOTS[0]]
func all_hit()->bool:
 for at in hits: if at<0: return false
 return true
func ended()->bool: return part==Part.OVER
# The last thing that can still be shot at, for the check and the test player.
func first_open()->int:
 for i in hits.size(): if is_open(i): return i
 return -1

func hit(i:int)->bool:
 if not is_open(i): return false
 hits[i]=clock
 last=i
 last_at=total
 return true

func go(to:Part):
 part=to
 clock=0
 if to==Part.SHOT:
  hits=[]
  for i in marks().size(): hits.append(-1.0)

# What happened in this tick: "", "missed", "broken" or "landed".
func tick(dt:float)->String:
 clock+=dt
 total+=dt
 match part:
  Part.WARNING: if clock>=WARNING: go(Part.SHOT)
  Part.SHOT:
   for i in hits.size():
    if hits[i]<0 and age(i)>=LIFE[level]:
     missed=i
     missed_at=enter()+clock
     go(Part.STRIKE)
     return "missed"
   if enter()+clock>=LONG[scene()]:
    if shot==SHOTS.size()-1:
     go(Part.BROKEN)
     return "broken"
    shot+=1
    go(Part.SHOT)
  Part.STRIKE:
   if clock>=strike():
    go(Part.LANDED)
    return "landed"
  Part.BROKEN: if clock>=BROKEN: go(Part.OVER)
  Part.LANDED: if clock>=LANDED: go(Part.OVER)
 return ""
