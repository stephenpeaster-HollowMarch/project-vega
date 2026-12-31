extends RefCounted
# One step per recorded 60 Hz tick. Drawing reads zones after the step.
# The owner applies damage only on a true return and discards this object
# on wave changes. Keep the existing attack path for older recordings.
const Formation=preload("res://src/formation.gd")
enum Phase { WARNING, ACTIVE, RECOVERY }
const DREADNOUGHT=[
 {"kind":"stomp","warn":48,"active":1,"rest":54},
 {"kind":"missiles","warn":60,"active":8,"rest":54},
 {"kind":"laser","warn":54,"active":36,"rest":60},
 {"kind":"pound","warn":60,"active":42,"rest":60},
]
# His long-range set, one after another: find the gap, step out of the band,
# keep moving. Each has at least two seconds between the mark and the blow.
const ARTILLERY=[
 {"kind":"missiles","warn":132,"active":8,"rest":54},
 {"kind":"laser","warn":126,"active":78,"rest":54},
 {"kind":"volley","warn":48,"active":282,"rest":54},
]
# His lighter blow between the big ones: a beam from each arm bites into the
# road and wanders. One hunts her, the other crosses the deck on its own way.
const TWINS=[{"kind":"twins","warn":84,"active":216,"rest":54}]
const TWIN_ROUND:=26.0
const HUNT:=100.0 # units a second at first, less than a fifth of her own pace
const CROSS:=145.0
const TURN:=2.4 # how quickly the hunter can change its mind
var drift:Array[Vector2]=[]
var pace:=1.0 # by difficulty
const SHELLS:=4
const SHELL_EVERY:=56 # ticks between two shots
const SHELL_FLIGHT:=88 # ticks from the mark to the blow
const SHELL_ROUND:=54.0
const QUEEN=[
 {"kind":"dive","warn":48,"active":9,"rest":54},
 {"kind":"scythe","warn":48,"active":18,"rest":48},
 {"kind":"acid","warn":60,"active":120,"rest":42},
 {"kind":"drones","warn":84,"active":12,"rest":54},
]
const THRESHER=[
 {"kind":"roll","warn":60,"active":36,"rest":54},
 {"kind":"saws","warn":48,"active":24,"rest":48},
 {"kind":"magnet","warn":54,"active":90,"rest":60},
 {"kind":"furnace","warn":60,"active":48,"rest":60},
]
# His second round, with the sword that grows out of his broken arm. The chop
# and the charge come down one lane: step aside. The sweep mows the front of
# the deck there and back: step out of its reach.
const MELEE=[
 {"kind":"chop","warn":96,"active":10,"rest":54},
 {"kind":"sweep","warn":96,"active":64,"rest":54},
 {"kind":"charge","warn":102,"active":22,"rest":54},
]
# The Queen's big set. She climbs out of sight and comes down where her shadow
# lies. Acid falls in blobs and stays on the road. Drones aim along a thin line
# before they fire, and she can shoot them out of the air first.
const SKY=[
 {"kind":"plunge","warn":150,"active":10,"rest":54},
 {"kind":"rain","warn":132,"active":132,"rest":48},
 {"kind":"stings","warn":150,"active":44,"rest":54},
]
const PLUNGE_ROUND:=86.0
const PLUNGE_LOCK:=54 # ticks before the blow in which the shadow stands still
const PLUNGE_CHASE:=300.0 # a little over half her own pace
const BLOBS:=5
const BLOB_ROUND:=46.0
const STINGS:=4
const STING_ROUND:=38.0
const STING_LIFE:=11 # rounds it takes to down a drone
const STING_OUT:=48 # ticks until the drones are in place
# The Thresher's big set: two saws roll down two lanes, the furnace sets half
# the deck on fire, and he lowers his head and runs down whoever is ahead.
const YARD=[
 {"kind":"blades","warn":138,"active":42,"rest":54},
 {"kind":"blast","warn":138,"active":96,"rest":54},
 {"kind":"ram","warn":138,"active":14,"rest":72},
]
const BLADE_HALF:=38.0
const RAM_HALF:=74.0
const RAM_LOCK:=54 # ticks before the blow in which his path stands still
const RAM_CHASE:=260.0
const CHOP_HALF:=58.0
const CHARGE_HALF:=72.0
const VERSION:=1
const SETS:=[DREADNOUGHT,QUEEN,THRESHER]
const LEFT:=Formation.MIN_X
const WIDTH:=Formation.MAX_X-LEFT
const TOP:=Formation.ROW_TOP
const HEIGHT:=Formation.ROW_LOW-TOP
const SLOT:=WIDTH/6.0
var phase:=Phase.RECOVERY
var ticks_left:=0
var index:=-1
var kind:=""
var zones:Array[Dictionary]=[]
var gap_x:=0.0
var safe_y:=731.0
var serial:=0
# How many attacks are open at full health, and extra warning in ticks.
var first:=2
var mercy:=0
# How much of the usual warning is left on this level, 1 for all of it.
var haste:=1.0
# Never less than it takes to get out of the way, or than his own wind-up.
const LEAST:={"laser":72,"missiles":78,"chop":80,"sweep":80,"charge":86,"twins":64,"volley":40,"plunge":108,"rain":96,"stings":108,"blades":96,"blast":96,"ram":96}
func warning_for(entry:Dictionary)->int:
 var fresh:=24 if not _introduced.has(entry.kind) else 0
 if haste>=1: return entry.warn+mercy+fresh
 # His great laser takes its time. It is the one attack that is cut most.
 var base:float=entry.warn*(.80 if entry.kind=="laser" else 1.0)
 return maxi(LEAST.get(entry.kind,48),roundi(base*haste))+mercy+roundi(fresh*haste*.6)
# SNAPPY AND LETHAL (Stephen, December 31, 168, 170 and 174). His blows with the sword
# come with a short warning, his charge gets harder every time he shows it, and the great
# laser hunts her across the road instead of asking for one step back. Off for older
# recordings. Warnings in ticks: easy, medium, hard.
var keen:=false
var grade:=1
var next:="" # what the fight wants to see now, else one after the other
var press:=0 # how hard his next charge is, 0 to 2
const KEEN_WARN:={"chop":[78,54,43],"sweep":[84,58,46],"laser":[84,62,50]}
const KEEN_CHARGE:=[[90,78,66],[72,58,48],[60,50,42]]
const KEEN_FRESH:=[22,14,8] # more the first time she sees it
const KEEN_HALF:=[72.0,84.0,98.0] # how wide his charge is
const KEEN_HUNT:=[0.0,230.0,330.0] # how fast its lane follows her
const KEEN_LOCK:=[[0,46,40],[0,32,26],[0,25,23]] # ticks before the blow in which it stands still
const KEEN_SAFE:=[124.0,100.0,82.0] # what the laser leaves free at the far side
var hunt_from:=0.0 # where the laser starts and where it stops
var hunt_to:=0.0
const KEEN_BEAM:=[66,52,42] # ticks the laser takes across the road
func lasts()->int: return KEEN_BEAM[grade] if keen and kind=="laser" else _list[index].active
func keen_warning()->int:
 var ticks:int=KEEN_CHARGE[grade][press] if kind=="charge" else KEEN_WARN[kind][grade]
 return ticks+(KEEN_FRESH[grade] if not _introduced.has(kind) else 0)
func lane_at(x:float,half:float):
 var middle:=clampf(x,LEFT+half-26,LEFT+WIDTH-half+26)
 zones[0].rect=Rect2(maxf(LEFT,middle-half),TOP,minf(LEFT+WIDTH,middle+half)-maxf(LEFT,middle-half),HEIGHT)
 var ways:=[middle-half-24,middle+half+24]
 gap_x=ways[0] if ways[0]>=LEFT and (absf(ways[0]-_target.x)<=absf(ways[1]-_target.x) or ways[1]>LEFT+WIDTH) else ways[1]
var warned:=1
var _hit:=false
# The cannon volley: one mark after the other, each where she stands.
var shots:=[]
var beat:=0
var downed:=[] # drones she shot down: place and time
var _introduced:={}
var _rng:=RandomNumberGenerator.new()
var _target:=Vector2.ZERO
# Where each blow comes from. tests/shelter.gd holds every safe spot against it, see
# docs/safe-areas.md. A new attack without an entry here fails that check.
# beam: out of him, down the road, across its width or part of it.
# lane: he or a thing of his comes down the road. sky: falls from above.
const FROM:={"laser":"beam","scythe":"beam","sweep":"beam","magnet":"beam","blast":"beam","furnace":"beam",
 "chop":"lane","charge":"lane","ram":"lane","dive":"lane","blades":"lane","saws":"lane","roll":"lane","pound":"lane",
 "stomp":"sky","missiles":"sky","volley":"sky","twins":"sky","acid":"sky","drones":"sky","plunge":"sky","rain":"sky","stings":"sky"}
var _list:Array

func _init(seed_value:int,patterns:Array=DREADNOUGHT):
 _rng.seed=seed_value
 _list=patterns

# Missing or unknown versions must never opt old recordings into new damage.
static func for_wave(version:int,stage:int,seed_value:int):
 if version!=VERSION or stage<0 or stage>=SETS.size(): return null
 return new(seed_value,SETS[stage])

# Apply before the next live movement step. Replays already contain final rows.
func pull_row(row:float,nearest:float)->float:
 if kind!="magnet" or phase!=Phase.ACTIVE: return row
 return move_toward(row,clampf(nearest,TOP,TOP+HEIGHT),3.0)

# The gun can intercept drones during the warning. Resolve ties left to right.
func intercept(x:float)->bool:
 if phase!=Phase.WARNING: return false
 if kind=="stings":
  if warned-ticks_left<STING_OUT: return false
  for i in zones.size():
   if absf(x-zones[i].center.x)<=zones[i].radius:
    zones[i].life-=1
    zones[i].stung=_fight.get_ref().time
    if zones[i].life>0: return false
    downed.append([zones[i].center,zones[i].stung])
    zones.remove_at(i)
    return true
  return false
 if kind!="drones": return false
 for i in zones.size():
  if absf(x-zones[i].center.x)<=zones[i].radius:
   zones.remove_at(i)
   return true
 return false

var _fight:WeakRef # the battle it belongs to, for pilots that ask the way out
func _start(b):
 _fight=weakref(b)
 var available:=mini(_list.size(),first+int(b.boss*3<=b.boss_max*2)+int(b.boss*3<=b.boss_max))
 index=(index+1)%available
 if keen and next!="":
  for i in _list.size(): if _list[i].kind==next: index=i
  next=""
 # The sweep does not reach the last steps of the road. Whoever waits there gets the chop.
 if keen and _list[index].kind=="sweep" and b.stand_y>TOP+HEIGHT-30:
  for i in _list.size(): if _list[i].kind=="chop": index=i
 var entry:Dictionary=_list[index]
 kind=entry.kind
 serial+=1
 phase=Phase.WARNING
 ticks_left=keen_warning() if keen and (KEEN_WARN.has(kind) or kind=="charge") else warning_for(entry)
 warned=ticks_left
 _introduced[kind]=true
 _hit=false
 _target=Vector2(b.stand(),b.stand_y)
 # Even a player starting on the opposite edge can reach the gap.
 var slot:=_rng.randi_range(0,5)
 gap_x=LEFT+SLOT*(slot+.5)
 zones.clear()
 shots=[]
 beat=0
 downed=[]
 match kind:
  "plunge": zones.append({"center":hunted(b),"radius":PLUNGE_ROUND})
  "rain":
   zones.append({"center":_target,"radius":BLOB_ROUND})
   scatter(b,BLOBS,BLOB_ROUND)
  "blades":
   # One comes at her, the other takes a second lane. The middle, one side or
   # the space between them stays free.
   var one:=clampf(_target.x,LEFT+BLADE_HALF-22,LEFT+WIDTH-BLADE_HALF+22)
   var two:float=one+(160 if one<LEFT+WIDTH*.5 else -160)+_rng.randf_range(-22,22)
   for x in [one,two]: zones.append({"rect":Rect2(x-BLADE_HALF,TOP,BLADE_HALF*2,HEIGHT)})
  "blast":
   # The half she stands on.
   var side:=1 if _target.x>=270 else -1
   gap_x=270-side*WIDTH*.27
   zones.append({"rect":Rect2(LEFT if side<0 else 270.0-14,TOP,WIDTH*.5+14,HEIGHT)})
  "ram": zones.append({"rect":ram_lane(_target.x)})
  "stings":
   # One over her, the others spread over the rest of the deck.
   zones.append({"center":_target,"radius":STING_ROUND,"life":STING_LIFE,"stung":-10.0})
   var from:float=LEFT+WIDTH/STINGS*.5
   var own:=clampi(int((_target.x-LEFT)/(WIDTH/STINGS)),0,STINGS-1)
   for i in STINGS:
    if i!=own: zones.append({"center":Vector2(from+i*WIDTH/STINGS+_rng.randf_range(-8,8),clampf(_target.y+_rng.randf_range(-34,34),TOP+10,TOP+HEIGHT-10)),"radius":STING_ROUND,"life":STING_LIFE,"stung":-10.0})
  "volley": pass
  "twins":
   # One lands on her, the other on her short side: the long side is the way out.
   var over:float=maxf(LEFT+20,_target.x-190) if _target.x<LEFT+WIDTH*.5 else minf(LEFT+WIDTH-20,_target.x+190)
   var arm:=1 if _target.x>=over else -1
   zones.append({"center":_target,"radius":TWIN_ROUND,"arm":arm})
   zones.append({"center":Vector2(clampf(over,LEFT+20,LEFT+WIDTH-20),TOP+HEIGHT*.15),"radius":TWIN_ROUND,"arm":-arm})
   drift=[Vector2.ZERO,Vector2(signf(_target.x-over)*CROSS,0)]
  "stomp":
   zones.append({"center":_target,"radius":b.MARK_HALF})
  "missiles":
   # The way out is one, two or three places from where she stands.
   var here:=clampi(int((_target.x-LEFT)/SLOT),0,5)
   var ways:=[]
   for i in 6:
    if i!=here and absi(i-here)<=3: ways.append(i)
   slot=ways[_rng.randi_range(0,ways.size()-1)]
   gap_x=LEFT+SLOT*(slot+.5)
   for i in 6:
    if i!=slot:
     zones.append({"center":Vector2(LEFT+SLOT*(i+.5),clampf(_target.y+(5 if i%2 else -5),TOP,TOP+HEIGHT)),"radius":SLOT*.56})
  "laser" when keen:
   # It starts at the rail on her side and runs after her. Only the far side is safe.
   var way:=1.0 if _target.x<LEFT+WIDTH*.5 else -1.0
   hunt_from=LEFT if way>0 else LEFT+WIDTH
   hunt_to=(LEFT+WIDTH-KEEN_SAFE[grade]) if way>0 else LEFT+KEEN_SAFE[grade]
   zones.append({"rect":Rect2(minf(hunt_from,hunt_to),TOP,absf(hunt_to-hunt_from),HEIGHT)})
   gap_x=hunt_to+way*KEEN_SAFE[grade]*.5
  "laser","sweep":
   band(b)
  "chop","charge":
   # The short way out is never longer than half his reach and a step.
   var half:=CHOP_HALF if kind=="chop" else CHARGE_HALF
   if keen:
    zones.append({"rect":Rect2()})
    lane_at(_target.x,half+6 if kind=="chop" else KEEN_HALF[press])
    return
   var middle:=clampf(_target.x,LEFT+half-26,LEFT+WIDTH-half+26)
   zones.append({"rect":Rect2(maxf(LEFT,middle-half),TOP,minf(LEFT+WIDTH,middle+half)-maxf(LEFT,middle-half),HEIGHT)})
   var ways:=[middle-half-24,middle+half+24]
   gap_x=ways[0] if ways[0]>=LEFT and (absf(ways[0]-_target.x)<=absf(ways[1]-_target.x) or ways[1]>LEFT+WIDTH) else ways[1]
  "pound":
   var cut:=gap_x-SLOT*.5
   if slot>0: zones.append({"rect":Rect2(LEFT,TOP,cut-LEFT,HEIGHT)})
   if slot<5: zones.append({"rect":Rect2(cut+SLOT,TOP,LEFT+WIDTH-cut-SLOT,HEIGHT)})
  "dive":
   var lane:=clampi(roundi((_target.x-74)/196),0,2)
   var edges:=[LEFT,172.0,368.0,LEFT+WIDTH]
   zones.append({"rect":Rect2(edges[lane],TOP,edges[lane+1]-edges[lane],HEIGHT)})
  "scythe":
   band(b)
  "acid","drones":
   var radius:=42.0 if kind=="acid" else 38.0
   var apart:=140 if kind=="acid" else 124
   for dx in [-apart,0,apart]:
    zones.append({"center":Vector2(270+dx,_target.y),"radius":radius})
  "roll","saws":
   gap_x=b.GAPS[_rng.randi_range(1,3)] if kind=="roll" else 270.0
   var half:float=b.GAP_NEAR if kind=="roll" else 68.0
   zones.append({"rect":Rect2(LEFT,TOP,gap_x-half-LEFT,HEIGHT)})
   zones.append({"rect":Rect2(gap_x+half,TOP,LEFT+WIDTH-gap_x-half,HEIGHT)})
  "magnet":
   band(b)
  "furnace":
   # One continuous escape strip along the edge opposite the flame.
   var side:=1 if _target.x>=270 else -1
   gap_x=270-side*(WIDTH*.5-30)
   zones.append({"polygon":PackedVector2Array([
    Vector2(270-side*12,TOP),Vector2(270+side*194,TOP),
    Vector2(270+side*194,TOP+HEIGHT),Vector2(270-side*128,TOP+HEIGHT)])})
  _: assert(false,"Unknown boss attack")

# Where the Queen aims: at her, but never so far out that she lands beside the road.
func hunted(b)->Vector2: return Vector2(clampf(b.stand(),LEFT+76,LEFT+WIDTH-76),b.stand_y)

func ram_lane(x:float)->Rect2:
 var middle:=clampf(x,LEFT+RAM_HALF-20,LEFT+WIDTH-RAM_HALF+20)
 return Rect2(middle-RAM_HALF,TOP,RAM_HALF*2,HEIGHT)

# The nearest column that no lane covers.
func beside(at:Vector2)->Vector2:
 var best:=at
 var least:=INF
 for k in 41:
  var x:=LEFT+WIDTH*k/40.0
  var free:=true
  for zone in zones: free=free and (x<zone.rect.position.x-10 or x>zone.rect.end.x+10)
  if free and absf(x-at.x)<least:
   least=absf(x-at.x)
   best=Vector2(x,at.y)
 return best

# More of the same circles, spread so that they never touch each other.
func scatter(b,most:int,wide:float):
 for turn in 60:
  if zones.size()>=most: return
  var spot:=Vector2(_rng.randf_range(LEFT+14,LEFT+WIDTH-14),_rng.randf_range(TOP+8,TOP+HEIGHT-8))
  var free:=true
  for zone in zones: free=free and ((metres(spot,b)-metres(zone.center,b))*Vector2(1,1.25)).length()>wide*b.ACROSS*2.5
  if free: zones.append({"center":spot,"radius":wide})

# The nearest spot outside every circle, wherever they lie.
func way_out(at:Vector2,b)->Vector2:
 var best:=at
 var least:=INF
 for k in 25:
  for row in [clampf(at.y,TOP,TOP+HEIGHT),TOP+8,TOP+HEIGHT*.33,TOP+HEIGHT*.66,TOP+HEIGHT-6]:
   var spot:=Vector2(LEFT+WIDTH*k/24.0,maxf(row,b.nearest_row()))
   var room:=INF
   for zone in zones: room=minf(room,((metres(spot,b)-metres(zone.center,b))*Vector2(1,1.25)).length()-zone.radius*b.ACROSS)
   if room<.55: continue
   var way:=(spot-at).length()+absf(spot.y-at.y)
   if way<least:
    least=way
    best=spot
 return best

# A band across the whole road, over the row she stands on. She steps back
# out of it, never forward into it (Stephen, December 31, docs/safe-areas.md).
# Old recordings still know the way forward from the last rows.
func band(b):
 if not b.step_back and _target.y>752 and b.nearest_row()<TOP+20:
  var edge:=clampf(_target.y-34,TOP+60,TOP+HEIGHT-50)
  zones.append({"rect":Rect2(LEFT,edge,WIDTH,TOP+HEIGHT-edge)})
  safe_y=edge-22
 else:
  var edge:=clampf(_target.y+24,TOP+94,TOP+HEIGHT-28)
  zones.append({"rect":Rect2(LEFT,TOP,WIDTH,edge-TOP)})
  safe_y=minf(edge+22,TOP+HEIGHT)

# From 0 to 1 while the warning runs, then while the blow lasts.
func warning()->float: return 1.0-float(ticks_left)/warned if phase==Phase.WARNING else 1.0

func striking()->float: return 1.0-float(ticks_left)/lasts() if phase==Phase.ACTIVE else 0.0

# The nearest place that is safe from the attack that is coming.
func refuge(at:Vector2)->Vector2:
 match kind:
  "laser" when keen: return Vector2(gap_x,at.y)
  "laser","scythe","magnet","sweep": return Vector2(at.x,safe_y)
  "twins": return dodge_twins(at,_fight.get_ref())
  "blades","blast","ram": return beside(at)
  "plunge","rain","stings": return way_out(at,_fight.get_ref())
  "volley":
   # The nearest spot on her row that no shell is about to hit.
   for step in 60:
    for way in [1,-1]:
     var x:float=at.x+step*8*way
     if x<LEFT or x>LEFT+WIDTH: continue
     var free:=true
     for shot in zones: free=free and absf(x-shot.center.x)>shot.radius*1.12
     if free: return Vector2(x,at.y)
   return at
  "acid","drones":
   var best:=Vector2(200,at.y)
   for x in [80.0,200.0 if kind=="acid" else 208.0,340.0 if kind=="acid" else 332.0,460.0]:
    if absf(x-at.x)<absf(best.x-at.x): best.x=x
   return best
 return Vector2(gap_x,at.y)

# For pilots: is this a place to leave? A roaming beam counts while it is near.
func covers(at:Vector2,b)->bool:
 if kind=="twins":
  return room_at(at,b,.25)<2.7
 for zone in zones:
  if zone.has("rect"):
   if zone.rect.grow(9).has_point(at): return true
  elif zone.has("polygon"):
   if Geometry2D.is_point_in_polygon(at,zone.polygon): return true
  elif b.on_spot(zone.center.x,zone.center.y,zone.radius): return true
 return false

# Start the next attack on the next step.
func ready(): ticks_left=0

# Fires, flies and lands the shells of a volley. True when one hits her.
func fire(b)->bool:
 beat+=1
 if shots.size()<SHELLS and (beat-1)%SHELL_EVERY==0:
  var shot:={"center":Vector2(b.stand(),b.stand_y),"radius":SHELL_ROUND,"fired":beat,"lands":beat+SHELL_FLIGHT+(20 if shots.is_empty() else 0),"side":1 if shots.size()%2 else -1,"blown":-1.0}
  shots.append(shot)
  zones.append(shot)
 var struck:=false
 for shot in shots:
  if shot.blown<0 and beat>=shot.lands:
   shot.blown=b.time
   zones.erase(shot)
   if b.on_spot(shot.center.x,shot.center.y,shot.radius): struck=true
 return struck

func wander(b):
 const DT:=1.0/60
 var age:float=(_list[index].active-ticks_left)*DT
 # The hunter swings round after her, but it tires: one good dash shakes it
 # off, and it can never press her into a corner.
 var way:Vector2=(Vector2(b.stand(),b.stand_y)-zones[0].center)*Vector2(1,1.6)
 drift[0]=drift[0].lerp(way.limit_length(HUNT*pace*(1-.75*striking())),1-exp(-TURN*DT))
 zones[0].center+=drift[0]*Vector2(1,.6)*DT
 # The other runs from rail to rail and weaves up and down the deck.
 var next:Vector2=zones[1].center
 next.x+=drift[1].x*pace*DT
 if next.x<LEFT+12 or next.x>LEFT+WIDTH-12:
  drift[1].x=-drift[1].x
  next.x=clampf(next.x,LEFT+12,LEFT+WIDTH-12)
 # It bites far up the deck, so there always is room to slip past behind it.
 next.y=move_toward(next.y,TOP+HEIGHT*(.13+.11*sin(age*4.0+serial)),150*DT)
 zones[1].center=next
 zones[0].center=zones[0].center.clamp(Vector2(LEFT,TOP),Vector2(LEFT+WIDTH,TOP+HEIGHT))

# The beams come down at a slant. Under their last stretch there is no room to
# stand, so the road beneath it is as deadly as the spot where they bite.
const BEAM_HALF:=.9 # metres to each side
const HEAD_ROOM:=.23 # share of the way where the beam is lower than she is tall
const MUZZLE_X:=5.6
const MUZZLE_Z:=[[129.0,-80.0],[195.0,-41.0],[261.0,-22.5],[327.0,-8.6],[393.0,-.8],[459.0,5.7],[591.0,8.4],[657.0,11.7],[710.0,15.2]]
static func metres(at:Vector2,b)->Vector2: return Vector2((at.x-270)*b.ACROSS,b.depth(at.y))
static func muzzle(arm:int,b)->Vector2:
 var z:float=MUZZLE_Z[-1][1]
 for i in range(1,MUZZLE_Z.size()):
  if b.boss_y<=MUZZLE_Z[i][0]:
   z=remap(maxf(b.boss_y,MUZZLE_Z[i-1][0]),MUZZLE_Z[i-1][0],MUZZLE_Z[i][0],MUZZLE_Z[i-1][1],MUZZLE_Z[i][1])
   break
 return Vector2(arm*MUZZLE_X,z)

# From where a beam bites to where it is high enough to walk under, in metres.
static func under(zone:Dictionary,b)->PackedVector2Array:
 var bite:=metres(zone.center,b)
 return PackedVector2Array([bite,bite+((muzzle(zone.arm,b)-bite)*HEAD_ROOM).limit_length(11.0)])

static func beneath(at:Vector2,zone:Dictionary,b)->bool:
 var path:=under(zone,b)
 var here:=metres(at,b)
 return here.distance_to(Geometry2D.get_closest_point_to_segment(here,path[0],path[1]))<=BEAM_HALF

# A step out of reach of both beams, away from where they are heading.
func dodge_twins(at:Vector2,b)->Vector2:
 var best:=at
 var most:=-INF
 for k in 30:
  for row in [TOP+14,TOP+HEIGHT*.5,TOP+HEIGHT-14]:
   var spot:=Vector2(LEFT+WIDTH*k/29.0,row)
   var score:=minf(room_at(spot,b,.4),5.0)-.010*spot.distance_to(at)
   if b.step_back and room_at(spot,b)<=BEAM_HALF: score-=6
   # Never through a beam to get there.
   for zone in zones:
    var path:=under(zone,b)
    if Geometry2D.segment_intersects_segment(metres(at,b),metres(spot,b),path[0]+(path[0]-path[1]).normalized()*1.4,path[1])!=null: score-=4
   if score>most:
    most=score
    best=spot
 return best

# Metres to the nearest danger, now and a moment ahead.
func room_at(at:Vector2,b,ahead:=0.0)->float:
 var here:=metres(at,b)
 var near:=INF
 for i in zones.size():
  for later in [0.0,ahead]:
   var path:=under({"center":zones[i].center+drift[i]*later,"arm":zones[i].arm},b)
   near=minf(near,here.distance_to(Geometry2D.get_closest_point_to_segment(here,path[0],path[1])))
 return near

func step(b)->bool:
 if ticks_left==0:
  match phase:
   Phase.RECOVERY: _start(b)
   Phase.WARNING:
    phase=Phase.ACTIVE
    ticks_left=lasts()
   Phase.ACTIVE:
    phase=Phase.RECOVERY
    ticks_left=_list[index].rest
    zones.clear()
 if phase==Phase.ACTIVE and kind in ["laser","pound","roll","saws","blades"]:
  var duration:int=lasts()
  var progress:=float(duration-ticks_left)/maxi(1,duration-1)
  for zone in zones:
   var r:Rect2=zone.rect
   if kind=="laser" and keen:
    # Its front edge is what counts: it never reaches past the place where it stops.
    r.position.x=clampf(lerpf(hunt_from,hunt_to,progress)-(38 if hunt_to>hunt_from else 0),LEFT,LEFT+WIDTH-38)
    r.size.x=38
   elif kind=="laser":
    r.position.x=LEFT+progress*(WIDTH-38)
    r.size.x=38
   else:
    r.position.y=TOP+progress*(HEIGHT-26)
    r.size.y=26
   zone.rect=r
 if kind=="twins" and phase==Phase.ACTIVE: wander(b)
 if keen and kind=="charge" and phase==Phase.WARNING and press>0 and ticks_left>KEEN_LOCK[grade][press]:
  _target=Vector2(b.stand(),b.stand_y)
  lane_at(move_toward(zones[0].rect.get_center().x,b.stand(),KEEN_HUNT[press]/60.0),KEEN_HALF[press])
 if kind=="ram" and phase==Phase.WARNING and ticks_left>RAM_LOCK:
  zones[0].rect=ram_lane(move_toward(zones[0].rect.get_center().x,b.stand(),RAM_CHASE/60.0))
 if kind=="plunge" and phase==Phase.WARNING and ticks_left>PLUNGE_LOCK:
  # Her shadow follows, then it lies still.
  zones[0].center=zones[0].center.move_toward(hunted(b),PLUNGE_CHASE/60.0)
 ticks_left-=1
 if kind=="volley": return phase==Phase.ACTIVE and fire(b)
 if phase!=Phase.ACTIVE or _hit: return false
 var point:=Vector2(b.stand(),b.stand_y)
 for zone in zones:
  if zone.has("rect"):
   # Inclusive endpoints cover the outermost reachable row and column.
   var r:Rect2=zone.rect
   if point.x<r.position.x or point.x>r.end.x or point.y<r.position.y or point.y>r.end.y: continue
  elif zone.has("polygon"):
   if not Geometry2D.is_point_in_polygon(point,zone.polygon): continue
  elif not b.on_spot(zone.center.x,zone.center.y,zone.radius) and not (kind=="twins" and beneath(point,zone,b)): continue
  _hit=true
  return true
 return false
