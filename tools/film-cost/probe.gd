extends Node2D
@export var save_records:=false
var player:=VideoStreamPlayer.new()

func now()->float:
 return JavaScriptBridge.eval("performance.now()")

func memory(label:String):
 print("CPU MEM ",label," static=",OS.get_static_memory_usage()," video=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED))

func sample(label:String, duration:float):
 var gaps:Array[float]=[]
 var start:=now()
 var last:=start
 var position:=player.stream_position
 var slow:=0
 while last-start<duration:
  await RenderingServer.frame_post_draw
  var end:=now()
  gaps.append(end-last)
  if end-last>1000.0/24: slow+=1
  last=end
 gaps.sort()
 print("CPU ",label," n=",gaps.size()," ms=",last-start," p50=",gaps[gaps.size()/2]," p95=",gaps[ceili(.95*gaps.size())-1]," max=",gaps.back()," over=",slow," advance=",player.stream_position-position)

func _ready():
 if RenderingServer.get_current_rendering_method()!="gl_compatibility":
  print("CPU FAIL renderer")
  return
 add_child(player)
 player.expand=true
 player.size=Vector2(540,960)
 for i in 20: await RenderingServer.frame_post_draw
 await sample("empty",1000)
 memory("before")
 var start:=now()
 player.stream=load("res://test.ogv")
 var opened:=now()
 player.play()
 var playing:=now()
 await RenderingServer.frame_post_draw
 var draw:=now()
 while player.stream_position<=0 and now()-start<3000:
  await RenderingServer.frame_post_draw
 var size:=player.get_video_texture().get_size()
 print("CPU start size=",size," open=",opened-start," play=",playing-opened," draw=",draw-start," advancing=",now()-start)
 if size!=Vector2(756,1344) or player.stream_position<=0:
  print("CPU FAIL playback")
  return
 memory("running")
 await sample("movie",6000)
 if not player.is_playing() or player.stream_position<1:
  print("CPU FAIL duration")
  return
 memory("late")
 player.paused=true
 await sample("paused",1500)
 player.queue_free()
 for i in 15: await RenderingServer.frame_post_draw
 memory("released")
 print("CPU DONE")
