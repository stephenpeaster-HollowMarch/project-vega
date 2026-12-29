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
 if phase==Phase.ACTIVE and kind in ["laser","pound"]:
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
  elif not b.on_spot(zone.center.x,zone.center.y,zone.radius): continue
  _hit=true
  return true
 return false
