extends "res://src/main.gd"

# Disposable benchmark. Advance exactly two normal simulation ticks per
# render so a slower browser never receives a different battle workload.
const WARM:=24
const COUNT:=24
var frame:=0
var last_post:=0
var draw_start:=0
var tick_us:=0
var rows:=[]

func _ready():
 super._ready()
 seed(259)
 arcade.close()
 menu.hide()
 dev_jump(0,true)
 guiding=false
 b.recruits=300
 b.boss_at=.01
 for i in 2048: b.threats.append(490.0-i*.18)
 RenderingServer.frame_pre_draw.connect(func(): draw_start=Time.get_ticks_usec())
 RenderingServer.frame_post_draw.connect(measure)

func _physics_process(_dt): pass

func _process(_dt):
 if frame>=WARM+COUNT: return
 var t:=Time.get_ticks_usec()
 for i in 2: super._physics_process(1.0/60.0)
 tick_us=Time.get_ticks_usec()-t
 super._process(1.0/30.0)
 frame+=1

func measure():
 var t:=Time.get_ticks_usec()
 if frame>WARM:
  var shown:int=battlefield.allies.visible_instance_count
  var enemies:int=battlefield.swarm.visible_instance_count
  if not playing or not in_3d() or not battlefield.boss.is_visible_in_tree() or b.boss<=0 or b.recruits!=300 or shown!=battlefield.ALLIES_SHOWN or quality.step!=0 or b.result!="" or not is_equal_approx(b.time,frame/30.0):
   print("CPU FAIL load ",[frame,b.time,b.boss,b.recruits,shown,enemies,quality.step])
   return
  rows.append([frame,t-last_post,tick_us,t-draw_start,b.boss,b.alive(),enemies,shown,b.shot_number])
 last_post=t
 if frame==WARM+COUNT:
  RenderingServer.frame_post_draw.disconnect(measure)
  var viewport=get_viewport()
  print("CPU trace ",JSON.stringify([viewport.size.x,viewport.size.y,Tall.spare,viewport.msaa_3d,rows]))
  print("CPU DONE")
