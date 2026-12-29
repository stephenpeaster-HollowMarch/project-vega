extends Node2D
@export var save_records:=false
const Sound=preload("res://src/sound.gd")

func _ready():
 var sound=Sound.new()
 add_child(sound)
 var trace=JavaScriptBridge.get_interface("loopTrace")
 for key in ["menu","battle","boss"]:
  var player:AudioStreamPlayer=sound.players[key]
  trace.begin(key,player.stream.loop_offset)
  sound.music(key)
  var start=Time.get_ticks_msec()
  while not trace.ready():
   await get_tree().process_frame
   if Time.get_ticks_msec()-start>15000:
    print("CPU FAIL timeout ",key)
    return
  print("CPU LOOP ",trace.finish())
  sound.music("")
  player.stop()
  await get_tree().process_frame
 print("CPU DONE")
