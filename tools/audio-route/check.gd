extends "res://src/main.gd"

var route
func stamp(tag:String):
 route.mark(tag)
 var tracks:={}
 for key in ["menu","battle","boss"]:
  var p:AudioStreamPlayer=sound.players[key]
  tracks[key]=[p.playing,snappedf(p.volume_db,.01),snappedf(p.pitch_scale,.01)]
 print("CPU state ",JSON.stringify([tag,tracks]))

func tap_panel(point:Vector2):
 for down in [true,false]:
  var e:=InputEventScreenTouch.new()
  e.position=arcade.on_cabinet(point)
  e.pressed=down
  arcade.handle(e)

func ramp(count:int):
 for i in count: sound._process(.1)
 queue_redraw()
 await RenderingServer.frame_post_draw

func _ready():
 save_records=false
 route=JavaScriptBridge.get_interface("audioRoute")
 route.mark("setup")
 super._ready()
 first_deploy=false
 set_physics_process(false)
 cabinet_menu=true
 arcade.open_menu(0,level)
 for i in 120:
  await RenderingServer.frame_post_draw
  if arcade.age>.6 and sound.players.menu.volume_db>-20: break
 if arcade.age<.3 or not in_3d():
  print("CPU FAIL menu")
  return
 stamp("coin")
 tap_panel(arcade.PANEL_COIN)
 for i in 120:
  await RenderingServer.frame_post_draw
  if arcade.picking: break
 if not arcade.picking:
  print("CPU FAIL selection")
  return
 stamp("button")
 tap_panel(arcade.BUTTON)
 for i in 120:
  await RenderingServer.frame_post_draw
  if playing: break
 if not playing:
  print("CPU FAIL deploy")
  return
 sound.set_process(false)
 stamp("deploy")
 _physics_process(1.0/60)
 stamp("tick")
 await RenderingServer.frame_post_draw
 stamp("draw")
 for i in 120:
  if not arcade.visible: break
  await RenderingServer.frame_post_draw
 if arcade.visible:
  print("CPU FAIL cabinet")
  return
 stamp("uncovered")
 await ramp(12)
 stamp("battle")
 set_break(true)
 var frozen:float=b.time
 _physics_process(1.0/60)
 await ramp(1)
 if b.time!=frozen:
  print("CPU FAIL pause")
  return
 stamp("paused")
 set_break(false)
 sound.freeze()
 await ramp(8)
 stamp("slow")
 sound.thaw()
 await ramp(4)
 stamp("normal")
 b.boss_at=b.time+4.5
 sound.listen(b)
 stamp("requested")
 await ramp(4)
 stamp("overlap")
 await ramp(8)
 stamp("boss")
 sound.music("")
 await ramp(12)
 stamp("silent")
 sound.music("battle")
 await ramp(12)
 stamp("restart")
 print("CPU DONE")
