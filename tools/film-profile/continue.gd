extends Node

# Measure the actual cabinet in isolation, leaving its countdown clock live.
func _ready():
 run.call_deferred()

func run():
 var a=preload("res://src/arcade.gd").new()
 a.table=a.Scores.new()
 add_child(a)
 a.open_menu(0,1)
 for i in 6: await RenderingServer.frame_post_draw
 for pilot in [0,1]:
  for paused in ([false,true] if pilot==0 else [true,false]):
   a.close()
   await RenderingServer.frame_post_draw
   var start:=Time.get_ticks_usec()
   a.open(pilot,21350,false,false)
   var setup:=Time.get_ticks_usec()-start
   var player:VideoStreamPlayer=a.reels[0]
   var previous:=start
   var frames:=[]
   while a.age<3.9:
    await RenderingServer.frame_post_draw
    var now:=Time.get_ticks_usec()
    frames.append([now-previous,player.stream_position,a.age])
    previous=now
    if frames.size()==5:
     player.paused=paused
     JavaScriptBridge.eval("window.clipUploads=0")
    if frames.size()>600 or a.show!=a.Show.CONTINUE:
     print("CPU FAIL countdown")
     return
   var tex:=player.get_video_texture()
   if not tex or tex.get_size()!=Vector2(768,1152) or frames.size()<10:
    print("CPU FAIL invalid clip")
    return
   var uploads:=int(JavaScriptBridge.eval("window.clipUploads"))
   print("CPU ",JSON.stringify([pilot,paused,setup,frames,uploads]))
 print("CPU DONE")
