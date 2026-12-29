extends Node

# Alternate the order of rise and timeout measurements for each pilot.
func _ready():
 run.call_deferred()

func run():
 var a=preload("res://src/arcade.gd").new()
 a.table=a.Scores.new()
 add_child(a)
 for pilot in [0,1]:
  for action in ([1,2] if pilot==0 else [2,1]):
   a.close()
   await RenderingServer.frame_post_draw
   a.open(pilot,21350,false,false)
   while a.age<.6: await RenderingServer.frame_post_draw
   a.perform(action)
   while a.age-a.act_at<.3: await RenderingServer.frame_post_draw
   var hidden:bool=a.reels[0].is_playing()
   JavaScriptBridge.eval("window.clipUploads=0")
   var previous:=Time.get_ticks_usec()
   var frames:=[]
   while a.age-a.act_at<2.6:
    await RenderingServer.frame_post_draw
    var now:=Time.get_ticks_usec()
    frames.append([now-previous,a.reels[action].stream_position,a.age-a.act_at])
    previous=now
    if frames.size()>500 or a.show!=a.Show.CONTINUE or a.act!=action:
     print("CPU FAIL act")
     return
   var uploads:=int(JavaScriptBridge.eval("window.clipUploads"))
   print("CPU ",JSON.stringify([pilot,action,hidden,frames,uploads]))
 print("CPU DONE")
