extends Node

const Arcade=preload("res://src/arcade.gd")
const shaders=[preload("res://baseline.gdshader"),preload("res://src/cabinet.gdshader")]

const ORDER=[0,1,1,0]

func _ready(): run.call_deferred()

func run():
 var a=Arcade.new()
 a.table=a.Scores.new()
 add_child(a)
 a.set_process(false)
 a.open_menu(0,1)
 for scene in ["title","vega","nyx","dive","pull","scores"]:
  a.clock=1.2
  a.age=1.2
  match scene:
   "vega","nyx":
    a.picking=true
    a.hero=int(scene=="nyx")
    a.chosen_at=.6
   "dive":
    a.to_menu=true
    a.turn(a.Show.DIVE)
    a.age=.48
   "pull":
    a.open(0,0,false,false)
    a.board()
    a.age=.38
   "scores": a.age=2
  var expected:=PackedByteArray()
  for variant in ORDER:
   a.wood.shader=shaders[variant]
   a.wood.set_shader_parameter("pane",Vector4(a.GLASS.position.x,a.GLASS.position.y,a.GLASS.size.x,a.GLASS.size.y)/1024.0)
   # Warm the pipeline and dependent viewports before each measured block.
   for warm in 3:
    a.redraw()
    await RenderingServer.frame_post_draw
   var previous:=get_viewport().get_texture().get_image()
   var times:=[]
   for sample in 4:
    await get_tree().process_frame
    var start:=Time.get_ticks_usec()
    a.redraw()
    await RenderingServer.frame_post_draw
    var image:=get_viewport().get_texture().get_image()
    times.append(Time.get_ticks_usec()-start)
    var pixels:=image.get_data()
    if expected.is_empty(): expected=pixels
    if pixels.is_empty() or pixels!=expected:
     print("CPU FAIL pixels ",scene," ",variant)
     return
   print("CPU light ",JSON.stringify([scene,variant,times,hash(expected)]))
 print("CPU DONE")
