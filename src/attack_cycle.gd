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
var warned:=1
var _hit:=false
# The cannon volley: one mark after the other, each where she stands.
var shots:=[]
var beat:=0
var _introduced:={}
var _rng:=RandomNumberGenerator.new()
var _target:=Vector2.ZERO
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
 if kind!="drones" or phase!=Phase.WARNING: return false
 for i in zones.size():
  if absf(x-zones[i].center.x)<=zones[i].radius:
   zones.remove_at(i)
   return true
 return false

func _start(b):
 var available:=mini(_list.size(),first+int(b.boss*3<=b.boss_max*2)+int(b.boss*3<=b.boss_max))
 index=(index+1)%available
 var entry:Dictionary=_list[index]
 kind=entry.kind
 serial+=1
 phase=Phase.WARNING
 ticks_left=entry.warn+mercy+(24 if not _introduced.has(kind) else 0)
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
 match kind:
  "volley": pass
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
  "laser":
   band(b)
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

# A band across the whole road, over the row she stands on. She steps back
# out of it, or forward when she already has her back to the edge.
func band(b):
 if _target.y>752 and b.nearest_row()<TOP+20:
  var edge:=clampf(_target.y-34,TOP+60,TOP+HEIGHT-50)
  zones.append({"rect":Rect2(LEFT,edge,WIDTH,TOP+HEIGHT-edge)})
  safe_y=edge-22
 else:
  var edge:=clampf(_target.y+24,TOP+94,TOP+HEIGHT-28)
  zones.append({"rect":Rect2(LEFT,TOP,WIDTH,edge-TOP)})
  safe_y=minf(edge+22,TOP+HEIGHT)

# From 0 to 1 while the warning runs, then while the blow lasts.
func warning()->float: return 1.0-float(ticks_left)/warned if phase==Phase.WARNING else 1.0

func striking()->float: return 1.0-float(ticks_left)/_list[index].active if phase==Phase.ACTIVE else 0.0

# The nearest place that is safe from the attack that is coming.
func refuge(at:Vector2)->Vector2:
 match kind:
  "laser","scythe","magnet": return Vector2(at.x,safe_y)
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

func covers(at:Vector2,b)->bool:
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

func step(b)->bool:
 if ticks_left==0:
  match phase:
   Phase.RECOVERY: _start(b)
   Phase.WARNING:
    phase=Phase.ACTIVE
    ticks_left=_list[index].active
   Phase.ACTIVE:
    phase=Phase.RECOVERY
    ticks_left=_list[index].rest
    zones.clear()
 if phase==Phase.ACTIVE and kind in ["laser","pound","roll","saws"]:
  var duration:int=_list[index].active
  var progress:=float(duration-ticks_left)/maxi(1,duration-1)
  for zone in zones:
   var r:Rect2=zone.rect
   if kind=="laser":
    r.position.x=LEFT+progress*(WIDTH-38)
    r.size.x=38
   else:
    r.position.y=TOP+progress*(HEIGHT-26)
    r.size.y=26
   zone.rect=r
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
  elif not b.on_spot(zone.center.x,zone.center.y,zone.radius): continue
  _hit=true
  return true
 return false
