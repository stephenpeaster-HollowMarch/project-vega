# Inserted only in the three-run diagnostic. Keep one scene and one browser.
var cycles:=0
var next_sample:=0
var menu_handled:=false
var board_handled:=false

func snapshot(label:String):
 print("BBMEM ",JSON.stringify([cycles,label,b.stage,b.time,b.recruits,
  RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
  RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED),
  get_tree().get_node_count(),Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
  Performance.get_monitor(Performance.OBJECT_COUNT)]))

func trace_frame():
 if arcade.show==arcade.Show.BOARD and arcade.age>1.4 and not board_handled:
  board_handled=true
  snapshot("board")
  if arcade.typing: arcade.enter.call_deferred()
  arcade.tap_chips.call_deferred(arcade.menu_chip().get_center())
  return
 if not playing and arcade.show==arcade.Show.MENU and cycles>0:
  if arcade.age>2 and not menu_handled:
   menu_handled=true
   snapshot("menu")
   if cycles==3:
    print("BBEND memory")
    return
   arcade.insert.call_deferred()
  elif cycles<3 and arcade.picking and arcade.press_at<0:
   arcade.press.call_deferred()
  return
 if not playing or trace_done: return
 if b.time>=next_sample:
  snapshot("battle")
  next_sample+=10
 if b.result!="":
  trace_done=true
  snapshot("finish")
  print("BBWIN ",b.result)
