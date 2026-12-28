extends "res://stage/sustained.gd"

# Isolated web fixture. Keep all simulation and tracer work enabled.
# ABBA order balances some warm-up drift between the two samples.
const MODES:=[true,false,false,true]
const WARMUP:=10
const SAMPLES:=24
var block:=0
var frames:=0
var last_us:=0
var intervals:Array[int]=[]
var peak_hits:=0

func _ready():
 super._ready()
 menu.deploy.emit()
 guiding=false
 RenderingServer.frame_post_draw.connect(sample)

func _physics_process(dt):
 b.boost=Battle.OVERDRIVE_TIME
 super._physics_process(dt)
 if block<MODES.size() and not MODES[block]:
  reactions.hits.clear()

func sample():
 if block>=MODES.size() or b.time==0: return
 var now:=Time.get_ticks_usec()
 frames+=1
 if frames>WARMUP:
  if not in_3d() or battlefield.swarm.visible_instance_count!=2048 or battlefield.allies.visible_instance_count!=256 or b.boost<=0:
   print("BENCH_ERROR invalid load")
   block=MODES.size()
   return
  intervals.append(now-last_us)
  peak_hits=maxi(peak_hits,reactions.hits.size())
  if MODES[block]!=(battlefield.fragments.visible_instance_count>0):
   print("BENCH_ERROR unexpected debris state")
   block=MODES.size()
   return
 last_us=now
 if intervals.size()==SAMPLES:
  print("BENCH ",JSON.stringify({"block":block,"hits":MODES[block],"peak":peak_hits,"us":intervals}))
  block+=1
  frames=0
  peak_hits=0
  intervals.clear()
