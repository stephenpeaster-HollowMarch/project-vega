extends Node2D

class State:
 const OVERDRIVE_TIME := 5.0
 var time := 1.0
 var charge := 0.25
 var hero := 0
 var result := ""
 var boost := 0.0
 func brewing(): return false
 func well_open(): return false
 func weak(): return false
 func stand(): return 0.0

var b := State.new()
var scene := {"hero":{"position":Vector3.ZERO},"lamps":{"extra":[]}}
var button
var surge
var world := Node3D.new()

func memory():
 return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)

func _ready():
 add_child(world)
 var camera := Camera3D.new()
 world.add_child(camera)
 camera.position = Vector3(0,3,7)
 camera.look_at(Vector3.UP)
 b.hero = int(JavaScriptBridge.eval("window.sheetOrder[0]"))
 for i in 10: await RenderingServer.frame_post_draw
 await phase("button_init")
 await phase("surge_init")
 for cycle in 2:
  await phase("hidden")
  await phase("glass")
  await phase("charged")
  await phase("drain")
  await phase("strike")
  await phase("marks")
  await phase("clear")
 print("BBDONE")

func phase(label:String):
 for i in 5: await RenderingServer.frame_post_draw
 var before:int = memory()
 JavaScriptBridge.eval("window.trackStart()")
 var start := Time.get_ticks_usec()
 b.time += .1
 match label:
  "button_init":
   button = load("res://src/ready_call.gd").new()
   button.visible = false
   add_child(button)
  "surge_init":
   surge = load("res://stage/surge.gd").new(world)
  "hidden","glass","charged","drain":
   b.charge = 1.0 if label=="charged" else .25
   b.boost = 5.0 if label=="drain" and b.hero==0 else 0.0
   button.sync(b,b.hero,label!="hidden")
  "strike","marks","clear":
   # Isolate Vega's surge even on pages measuring Nyx's UI.
   var saved := b.hero
   b.hero = 0
   b.boost = 5.0 if label=="strike" else 4.92 if label=="marks" else 0.0
   if label=="clear": b.time += 2
   scene.lamps.extra.clear()
   surge.sync(b,scene,Vector3(0,1.6,0))
   b.hero = saved
 var cpu := Time.get_ticks_usec()-start
 await RenderingServer.frame_post_draw
 var first := Time.get_ticks_usec()-start
 var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
 var events = JSON.parse_string(JavaScriptBridge.eval("window.trackEnd()"))
 var counts := []
 if surge:
  for batch in [surge.behind,surge.before,surge.floor_marks]:
   counts.append(batch.visible_instance_count)
 for i in 3: await RenderingServer.frame_post_draw
 print("BBROW ",JSON.stringify([b.hero,label,memory()-before,cpu,first,draws,counts,events]))
