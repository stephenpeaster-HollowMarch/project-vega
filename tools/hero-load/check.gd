extends "res://src/main.gd"

# Disposable benchmark scene only. Leave the player clock and quality policy live.
var pilot:=0
var intervals:=[]
var previous:=0
var ticks:=0
var physics_us:=0
var render_start:=0
var phase:="menu"
var started:=false
var aimed:=false
var finished:=false

func _ready():
 super._ready()
 if OS.has_feature("web"):
  pilot=int(JavaScriptBridge.eval("window.openingPilot || 0"))
 RenderingServer.frame_pre_draw.connect(before_render)
 RenderingServer.frame_post_draw.connect(sample_opening)

func before_render(): render_start=Time.get_ticks_usec()

func _physics_process(dt):
 ticks+=1
 if playing and b.time>.95 and not started:
  started=true
  steer(Vector2(270,810),true)
  steer(Vector2(Battle.WEAPON_SPOT.x,810+Battle.WEAPON_SPOT.y-Formation.ROW_LOW-DRAG_SLACK),false)
 if playing and started and not b.bare() and not aimed:
  aimed=true
  steer(Vector2(82,760),false)
 var start:=Time.get_ticks_usec()
 super._physics_process(dt)
 physics_us+=Time.get_ticks_usec()-start

func sample_opening():
 if finished: return
 var now:=Time.get_ticks_usec()
 if not previous: print("CPU first ",JavaScriptBridge.eval("performance.now()"))
 if previous:
  intervals.append([phase,now-previous,ticks,b.time,b.recruits,b.alive(),quality.step,physics_us,now-render_start])
 physics_us=0
 previous=now
 ticks=0
 if not in_3d() or intervals.size()>2000 or (playing and (b.time>30 or b.result!="")):
  finished=true
  print("CPU FAIL ",phase," ",b.time)
  return
 if not playing:
  if arcade.age>.6 and arcade.coin_at<0:
   arcade.insert()
   phase="coin"
  elif arcade.picking and arcade.press_at<0:
   if arcade.hero!=pilot: arcade.swap()
   phase="select"
   if arcade.clock-arcade.came_at>.9:
    arcade.press()
    phase="start"
  return
 if b.bare(): phase="unarmed"
 else:
  finished=true
  if b.hero!=pilot or not ResourceLoader.has_cached("res://stage/%s_scene.png"%["vega","nyx"][pilot]): print("CPU FAIL hero")
  print("CPU trace ",JSON.stringify([pilot,b.armed_at,ResourceLoader.has_cached("res://stage/vega_scene.png"),intervals]))
  print("CPU DONE")
