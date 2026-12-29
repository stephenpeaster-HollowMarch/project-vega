extends "res://src/main.gd"

# Two identical approaches in one scene. Run four simulation ticks per draw
# regardless of host load so both windows see the same poses and volleys.
const QUEEN:=false
const FRAMES:=36
var trial:=0
var frame:=-8
var previous:=0
var samples:=[]
var menu_warm:=0

func _ready():
 super._ready()
 set_physics_process(false)
 RenderingServer.frame_post_draw.connect(sample)

func _process(_dt):
 super._process(_dt)
 if frame<0 or trial>=2: return
 if frame==0:
  menu_warm=battlefield.warm_frames
  if menu_warm>=0:
   print("BENCH_ERROR incomplete menu warmup ",menu_warm)
   trial=2
   return
  menu.deploy.emit()
  guiding=false
  if QUEEN:
   b.time=Battle.BOSS_AT+15
   b.advance_stage()
  b.time=b.boss_at-1.01
  b.recruits=256
  for i in 120: b.threats.append(530.-3.4*i)
 for tick in 4:
  super._physics_process(1.0/60)
  b.threats.resize(b.head+120)
  for i in 120: b.threats[b.head+i]=530.-3.4*i

func sample():
 if trial>=2: return
 var now:=Time.get_ticks_usec()
 if frame>=0:
  var active:bool=b.boss>0
  if not in_3d() or b.result!="" or b.recruits!=256 or battlefield.swarm.visible_instance_count!=120 or battlefield.boss.visible!=(active and not QUEEN) or battlefield.queen.body.visible!=(active and QUEEN) or active!=(frame>=15):
   print("BENCH_ERROR entrance state ",frame," ",b.time)
   trial=2
   return
  samples.append(now-previous)
 previous=now
 frame+=1
 if frame==FRAMES:
  print("BENCH ",JSON.stringify({"queen":QUEEN,"trial":trial,"warm_remaining":menu_warm,"us":samples}))
  samples.clear()
  frame=0
  trial+=1
