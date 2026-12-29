extends "res://src/main.gd"

var stamps:=[]
var last_draw:=0
func _ready():
 super._ready()
 RenderingServer.frame_post_draw.connect(measure)

func measure():
 if not playing:
  arcade.close()
  dev_jump(2,false)
  guiding=false
  return
 var now:=Time.get_ticks_usec()
 if last_draw and stamps.size()<60:
  stamps.append([now-last_draw,b.time,b.stage,b.recruits,b.alive(),quality.step,busy_us])
  if stamps.size()==60:
   if not in_3d() or b.stage!=2 or b.result!="": print("CPU FAIL invalid load")
   else:
    print("CPU ",JSON.stringify(stamps))
    print("CPU DONE")
 last_draw=now
