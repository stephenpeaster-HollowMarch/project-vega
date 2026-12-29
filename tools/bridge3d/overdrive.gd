extends "res://stage/sustained.gd"

# Isolated web fixture. Keep all simulation and tracer work enabled.
# ABBA order balances some warm-up drift between the two samples.
const MODE:="hits"
var batches:Array[MultiMeshInstance3D]=[]
var full_quad:ArrayMesh
var trimmed_quad:ArrayMesh
var ticks:=0
var tick_counts:Array[int]=[]
const MODES:=[true,false,false,true]
const WARMUP:=4 if MODE in ["msaa","trim"] else 10
const SAMPLES:=8 if MODE in ["msaa","trim"] else 24
var block:=0
var frames:=0
var last_us:=0
var intervals:Array[int]=[]
var peak_hits:=0

func _ready():
 super._ready()
 menu.deploy.emit()
 guiding=false
 if MODE=="trim":
  trimmed_quad=battlefield.swarm.mesh
  full_quad=battlefield.soldier_quad(1.0)
  full_quad.surface_set_material(0,battlefield.march)
 for child in battlefield.get_children():
  if child is MultiMeshInstance3D and child.multimesh in [battlefield.swarm,battlefield.allies]:
   batches.append(child)
 RenderingServer.frame_post_draw.connect(sample)

func _physics_process(dt):
 ticks+=1
 b.boost=Battle.OVERDRIVE_TIME
 super._physics_process(dt)
 if block>=MODES.size(): return
 if MODE=="trim":
  var quad:=trimmed_quad if MODES[block] else full_quad
  if battlefield.swarm.mesh!=quad: battlefield.swarm.mesh=quad
 elif MODE=="msaa":
  var quality:=Viewport.MSAA_4X if MODES[block] else Viewport.MSAA_DISABLED
  if get_viewport().msaa_3d!=quality: get_viewport().msaa_3d=quality
 elif MODE=="crowd":
  for batch in batches: batch.visible=MODES[block]
 elif not MODES[block]:
  reactions.hits.clear()

func sample():
 if block>=MODES.size() or b.time==0: return
 var now:=Time.get_ticks_usec()
 frames+=1
 if frames>WARMUP:
  if not in_3d() or battlefield.swarm.visible_instance_count!=2048 or b.recruits!=256 or battlefield.allies.visible_instance_count!=battlefield.ALLIES_SHOWN or b.boost<=0:
   print("BENCH_ERROR invalid load")
   block=MODES.size()
   return
  intervals.append(now-last_us)
  peak_hits=maxi(peak_hits,reactions.hits.size())
  tick_counts.append(ticks)
  if batches.size()!=2 or batches.any(func(batch): return batch.is_visible_in_tree()!=(MODE!="crowd" or MODES[block])):
   print("BENCH_ERROR unexpected crowd state")
   block=MODES.size()
   return
  if (MODE!="hits" or MODES[block])!=(battlefield.fragments.visible_instance_count>0):
   print("BENCH_ERROR unexpected debris state")
   block=MODES.size()
   return
 ticks=0
 last_us=now
 if intervals.size()==SAMPLES:
  print("BENCH ",JSON.stringify({"block":block,"height":battlefield.swarm.mesh.get_aabb().size.y,"msaa":get_viewport().msaa_3d,"recruits":b.recruits,"ally_instances":battlefield.allies.visible_instance_count,"hits":MODE!="hits" or MODES[block],"crowd":MODE!="crowd" or MODES[block],"ticks":tick_counts,"peak":peak_hits,"us":intervals}))
  block+=1
  frames=0
  peak_hits=0
  intervals.clear()
  tick_counts.clear()
