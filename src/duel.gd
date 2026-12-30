extends RefCounted

# THE DUEL (Stephen, December 30; docs/tap-targets.md). The Dreadnought comes for
# her in one great attack, seen in film shots. Targets open on his body, every
# tap is a shot at that spot. All hit: the attack breaks. One missed: it lands
# and always costs a life. Only rules and times here, the picture is in
# duel_view.gd. Its clock runs in real seconds, the battle stands still.
enum Part { WARNING, SHOT, BROKEN, LANDED, OVER }
const WARNING:=1.15
const BROKEN:=2.5
const LANDED:=2.0
const LIFE:=[3.0,2.4,1.9] # how long a target stays open, easy, medium, hard
const GAP:=[1.05,.80,.62] # from one target to the next
const LEAD:=.45 # the eye settles after a cut
const REST:=.55 # after the last hit, then the cut
const LEAST:=1.7 # no shot is shorter, however fast the thumb
const POINTS:=500
# Places on the pictures, in their own pixels (756 by 1344).
const SIZE:=Vector2(756,1344)
# The charge (his pick, December 30): he launches, he storms, he strikes.
const SHOTS:=["start","charge","blow"]
const AT:={
 "charge":{"knee":Vector2(309,818),"shoulder":Vector2(600,384),"cannon":Vector2(500,640),"chest":Vector2(392,520)},
 "start":{"knee":Vector2(512,766),"shoulder":Vector2(236,492),"chest":Vector2(356,606)},
 "blow":{"stump":Vector2(206,680),"head":Vector2(386,360)}}
# What opens in each round. The third is the last, then the shield is gone.
const ROUNDS:=[
 {"start":["knee"],"charge":["shoulder","knee"],"blow":["stump"]},
 {"start":["shoulder","knee"],"charge":["chest","shoulder","knee"],"blow":["stump"]},
 {"start":["knee","shoulder"],"charge":["cannon","shoulder","knee"],"blow":["head","stump"]}]
const HARDER:={"charge":"chest","start":"chest"} # one more on hard

var level:=1
var turn:=0 # which of the rounds
var part:=Part.WARNING
var shot:=0
var clock:=0.0 # in this part
var total:=0.0
var hits:=[] # when each target of this shot was hit, or -1
var last:=-1
var last_at:=-10.0 # by the total clock

func start(level_:int,turn_:int):
 level=level_
 turn=clampi(turn_,0,ROUNDS.size()-1)
 part=Part.WARNING
 shot=0
 clock=0
 total=0
 last=-1
 last_at=-10
 hits=[]

func scene()->String: return SHOTS[shot]
func marks()->Array:
 var out:Array=ROUNDS[turn][scene()].duplicate()
 if level==2 and HARDER.has(scene()) and not out.has(HARDER[scene()]): out.append(HARDER[scene()])
 return out
func place(i:int)->Vector2: return AT[scene()][marks()[i]]
func opens(i:int)->float: return LEAD+GAP[level]*i
func age(i:int)->float: return clock-opens(i)
func is_open(i:int)->bool: return part==Part.SHOT and i<hits.size() and hits[i]<0 and age(i)>=0
func left(i:int)->float: return clampf(1-age(i)/LIFE[level],0,1)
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

# What happened in this tick: "", "broken" or "landed".
func tick(dt:float)->String:
 clock+=dt
 total+=dt
 match part:
  Part.WARNING: if clock>=WARNING: go(Part.SHOT)
  Part.SHOT:
   for i in hits.size():
    if hits[i]<0 and age(i)>=LIFE[level]:
     go(Part.LANDED)
     return "landed"
   if all_hit() and clock>=LEAST and total-last_at>=REST:
    if shot==SHOTS.size()-1:
     go(Part.BROKEN)
     return "broken"
    shot+=1
    go(Part.SHOT)
  Part.BROKEN: if clock>=BROKEN: go(Part.OVER)
  Part.LANDED: if clock>=LANDED: go(Part.OVER)
 return ""
