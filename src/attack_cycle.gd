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
var serial:=0
var _hit:=false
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
 var available:=mini(_list.size(),2+int(b.boss*3<=b.boss_max*2)+int(b.boss*3<=b.boss_max))
 index=(index+1)%available
 var entry:Dictionary=_list[index]
 kind=entry.kind
 serial+=1
 phase=Phase.WARNING
 ticks_left=entry.warn+(24 if not _introduced.has(kind) else 0)
 _introduced[kind]=true
 _hit=false
 _target=Vector2(b.stand(),b.stand_y)
 # Even a player starting on the opposite edge can reach the gap.
 var slot:=_rng.randi_range(0,5)
 gap_x=LEFT+SLOT*(slot+.5)
 zones.clear()
 match kind:
  "stomp":
   zones.append({"center":_target,"radius":b.MARK_HALF})
  "missiles":
   for i in 6:
    if i!=slot:
     zones.append({"center":Vector2(LEFT+SLOT*(i+.5),_target.y),"radius":SLOT*.61})
  "laser":
   zones.append({"rect":Rect2(LEFT,TOP,WIDTH,94)})
  "pound":
   var cut:=gap_x-SLOT*.5
   if slot>0: zones.append({"rect":Rect2(LEFT,TOP,cut-LEFT,HEIGHT)})
   if slot<5: zones.append({"rect":Rect2(cut+SLOT,TOP,WIDTH-cut-LEFT-SLOT,HEIGHT)})
  "dive":
   var lane:=clampi(roundi((_target.x-74)/196),0,2)
   var edges:=[LEFT,172.0,368.0,LEFT+WIDTH]
   zones.append({"rect":Rect2(edges[lane],TOP,edges[lane+1]-edges[lane],HEIGHT)})
  "scythe":
   zones.append({"rect":Rect2(LEFT,TOP,WIDTH,82)})
  "acid","drones":
   var radius:=52.0 if kind=="acid" else 38.0
   for dx in [-124,0,124]:
    zones.append({"center":Vector2(270+dx,_target.y),"radius":radius})
  "roll","saws":
   gap_x=b.GAPS[_rng.randi_range(1,3)] if kind=="roll" else 270.0
   var half:float=b.GAP_NEAR if kind=="roll" else 68.0
   zones.append({"rect":Rect2(LEFT,TOP,gap_x-half-LEFT,HEIGHT)})
   zones.append({"rect":Rect2(gap_x+half,TOP,LEFT+WIDTH-gap_x-half,HEIGHT)})
  "magnet":
   var edge:=clampf(b.nearest_row()+16,TOP+68,TOP+HEIGHT-28)
   zones.append({"rect":Rect2(LEFT,TOP,WIDTH,edge-TOP)})
  "furnace":
   # One continuous escape strip along the edge opposite the flame.
   var side:=1 if _target.x>=270 else -1
   gap_x=270-side*(WIDTH*.5-30)
   zones.append({"polygon":PackedVector2Array([
    Vector2(270-side*12,TOP),Vector2(270+side*194,TOP),
    Vector2(270+side*194,TOP+HEIGHT),Vector2(270-side*128,TOP+HEIGHT)])})
  _: assert(false,"Unknown boss attack")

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
