extends Node2D
const Sword=preload("res://stage/sword.gd")
var model
var boss={"second_wind":true,"stage":0,"boss":1,"result":"","warded":false}

func mem()->int:
 return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)

func sample(kind:String,data:Array=[]):
 print("BBCOST ",JSON.stringify([kind,mem()]+data))

func _ready():
 var world:=Node3D.new()
 add_child(world)
 model=Sword.new(world)
 boss.warded=JavaScriptBridge.eval("window.shield===true")
 var keys=model.needed(boss)
 await get_tree().create_timer(1.0).timeout
 sample("base")
 await get_tree().create_timer(.6).timeout
 for key in keys:
  var path:String="res://stage/sword_%s.ogv"%key
  if ResourceLoader.has_cached(path):
   print("BBFAIL unexpected cache")
   return
  var start:=Time.get_ticks_usec()
  model.prepare(boss)
  var cost:=Time.get_ticks_usec()-start
  if not model.players.has(key):
   print("BBFAIL missing player")
   return
  sample("prepare",[key,cost])
  await RenderingServer.frame_post_draw
 sample("loaded")
 await get_tree().create_timer(.6).timeout
 for key in keys:
  await play_one(key)
 sample("held")
 await get_tree().create_timer(.6).timeout
 model.drop()
 for i in 10: await RenderingServer.frame_post_draw
 for key in keys:
  if ResourceLoader.has_cached("res://stage/sword_%s.ogv"%key):
   print("BBFAIL retained stream ",key)
   return
 sample("released")
 await get_tree().create_timer(.8).timeout
 sample("end")
 print("BBDONE")

func play_one(key:String):
 var player:VideoStreamPlayer=model.players[key]
 player.loop=false # Measure one complete pass, including normally looping clips.
 for other in model.players.values():
  if other.is_playing():
   print("BBFAIL overlap")
   return
 var start:=Time.get_ticks_usec()
 player.stop()
 player.play()
 var play:=Time.get_ticks_usec()-start
 var seen:=false
 var peak:=mem()
 var last:=start
 var worst:=0
 while player.is_playing():
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec()
  worst=maxi(worst,now-last)
  last=now
  peak=maxi(peak,mem())
  if not seen and player.stream_position>.03:
   var tex=player.get_video_texture()
   if tex and tex.get_width()>0:
    sample("ready",[key,play,now-start,tex.get_width(),tex.get_height()])
    seen=true
  if now-start>30000000:
   print("BBFAIL timeout ",key)
   return
  if player.stream_position>=model.length(key)-.08: break
 player.stop()
 if not seen:
  print("BBFAIL no frame ",key)
  return
 sample("stop",[key,peak,worst])
