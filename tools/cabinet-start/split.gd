extends "res://src/main.gd"

# Disposable experiment. Compare identical game code with 3D rendering
# enabled immediately or restored after the first cabinet draw.
var delay_world:=false
var rows:=[]
var coin_frame:=-1
var pressed_frame:=-1
var deployed_frame:=-1

func _ready():
 delay_world=JavaScriptBridge.eval("window.splitWorld === true")
 get_viewport().disable_3d=delay_world
 super._ready()
 RenderingServer.frame_post_draw.connect(observe)

func tap_at(point:Vector2):
 for down in [true,false]:
  var touch:=InputEventScreenTouch.new()
  touch.position=point
  touch.pressed=down
  _input(touch)

func observe():
 var i:=rows.size()
 rows.append([JavaScriptBridge.eval("performance.now()"),arcade.age,arcade.picking,b.time,battlefield.warm_frames])
 if i==0:
  get_viewport().disable_3d=false
 if arcade.age>=.3 and coin_frame<0:
  coin_frame=i
  tap_at(arcade.on_cabinet(arcade.PANEL_COIN))
  if arcade.coin_at<0: print("CPU FAIL coin")
 elif arcade.picking and pressed_frame<0:
  pressed_frame=i
  tap_at(arcade.on_cabinet(arcade.BUTTON))
  if arcade.press_at<0: print("CPU FAIL start")
 if playing and deployed_frame<0: deployed_frame=i
 if deployed_frame>=0 and i>=deployed_frame+3:
  if not in_3d() or get_viewport().disable_3d or b.time<=0 or not b.fierce:
   print("CPU FAIL gameplay")
   return
  RenderingServer.frame_post_draw.disconnect(observe)
  print("CPU ",JSON.stringify([delay_world,coin_frame,pressed_frame,deployed_frame,rows]))
  print("CPU DONE")
 elif i>240: print("CPU FAIL timeout")
