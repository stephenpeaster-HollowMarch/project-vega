extends "res://stage/sustained.gd"

# Two factors, each combination repeated in reverse order to balance drift.
# Hide only the draw. Keep drape simulation, hit effects and the full army.
const ORDER:=[0,1,3,2,2,3,1,0]
var block:=0
var frame:=-8
var previous:=0
var samples:Array[int]=[]

func _ready():
 super._ready()
 set_physics_process(false)
 RenderingServer.frame_post_draw.connect(sample)

func _process(dt):
 super._process(dt)
 if frame<0 or block>=ORDER.size(): return
 if frame==0:
  menu.hide()
  select(Battle.Hero.NYX)
  steer(Vector2(270,700),true)
  guiding=false
  b.set_level(Battle.Level.MEDIUM)
  if ORDER[block]>=2:
   b.advance_stage()
   b.stage_from=0
   b.cleared_at=-10
   b.boss_at=Battle.STAGE_LENGTH
  battlefield.nyx_feet.skirt.visible=ORDER[block]%2==0
 for tick in 4: super._physics_process(1.0/60)

func sample():
 if block>=ORDER.size(): return
 var now:=Time.get_ticks_usec()
 if frame>=4:
  var cloth:bool=battlefield.nyx_feet.skirt.is_visible_in_tree()
  if not in_3d() or not battlefield.alternate.is_visible_in_tree() or battlefield.warm_frames>=0 or b.result!="" or b.boss>0 or b.hero!=Battle.Hero.NYX or not is_equal_approx(b.time,(frame+1)/15.0):
   print("BENCH_ERROR Nyx state ",block," ",frame," ",b.time)
   block=ORDER.size()
   return
  if battlefield.swarm.visible_instance_count!=2048 or b.recruits!=256 or battlefield.allies.visible_instance_count!=battlefield.ALLIES_SHOWN:
   print("BENCH_ERROR road load")
   block=ORDER.size()
   return
  samples.append(now-previous)
  if samples.size()==8:
   print("BENCH ",JSON.stringify({"block":block,"stage":b.stage,"cloth":cloth,"us":samples}))
   samples.clear()
   frame=-1
   block+=1
 previous=now
 frame+=1
