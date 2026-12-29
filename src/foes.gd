extends RefCounted

# Squad killers of the second wave. Walkers shell the ground the commander
# stood on. Runners sprint ahead of the horde and burst among the allies, or
# among the raiders when shot in time.
enum Kind { WALKER, RUNNER }
const SHELL_TIME:=2.1
const RADIUS:=92.0
const HOLD_Y:=252.0
const RUN_SPEED:=128.0
const BURST_Y:=660.0
const FIRST_WALKER:=9.0
const WALKER_GAP:=15.0
const FIRST_RUNNER:=5.0
const RUNNER_GAP:=7.5
# Current rules: runners start at the gate, on one of three lanes, and only
# fall to someone who stands on their lane.
const LANES:=[-54.0,0.0,54.0]
const RUSH_GAP:=4.4
const PAIR_EVERY:=4 # every so many, a second one comes on another lane
const LINED_UP:=46.0 # how far off the lane still counts, in her own columns
static func lane_at(x:float)->float: return 270+(x-270)*132.0/72
const RELOAD:=4.6
# How wide the laser is in the raiders' own columns, and the bonus for using it.
const BEAM:=22.0
const STEADY:=1.3

class Foe:
 var kind:=Kind.WALKER
 var id:=0
 var x:=270.0
 var y:=115.0
 var hp:=0
 var maximum:=0
 var born:=0.0
 var hit_at:=-10.0
 var fire_at:=0.0

class Shell:
 var from:=Vector2.ZERO
 var x:=270.0
 var y:=731.0
 var fired:=0.0
 var lands:=0.0

# Finished events, kept only long enough to draw them.
class Blast:
 var kind:=0 # 0 shell on deck, 1 runner in the squad, 2 runner in the horde, 3 walker, 4 barrel
 var x:=270.0
 var y:=0.0
 var at:=0.0
 var hurt:=false

var active:Array[Foe]=[]
var shells:Array[Shell]=[]
var blasts:Array[Blast]=[]
var next_walker:=INF
var next_runner:=INF
var count:=0

func begin(from:float,pace:float):
 active.clear()
 shells.clear()
 next_walker=from+FIRST_WALKER*pace
 next_runner=from+FIRST_RUNNER*pace

func burst(kind:int,x:float,y:float,at:float,hurt:bool):
 var event:=Blast.new()
 event.kind=kind
 event.x=x
 event.y=y
 event.at=at
 event.hurt=hurt
 blasts.append(event)

func enlist(kind:int,now:float,hp:int,front:=115.0,lane:=-1):
 var foe:=Foe.new()
 foe.kind=kind as Kind
 foe.id=count
 count+=1
 foe.born=now
 foe.hp=maxi(1,hp)
 foe.maximum=foe.hp
 # Stay off the middle, so manual aim has to move.
 foe.x=270+[-52,46,-24,58,20,-60][foe.id%6]
 foe.y=115.0 if kind==Kind.WALKER else clampf(front-90,230,430)
 if lane>=0:
  foe.x=270+LANES[lane]
  foe.y=115.0
 foe.fire_at=now+3.6
 active.append(foe)

func snapshot()->String:
 var text:=PackedStringArray()
 for foe in active: text.append("%d:%d:%d:%.2f"%[foe.kind,foe.id,foe.hp,foe.y])
 for shell in shells: text.append("s%.2f:%.3f"%[shell.x,shell.lands])
 return ",".join(text)
