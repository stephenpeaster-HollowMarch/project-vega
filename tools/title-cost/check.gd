extends Node

func _ready(): run.call_deferred()

func fail(reason:String):
 print("CPU FAIL ",reason)
 get_tree().quit(1)

func run():
 var game=preload("res://src/main.gd").new()
 add_child(game)
 var view:=get_viewport()
 for i in 8:
  await RenderingServer.frame_post_draw
  if game.battlefield.warm_frames>=0 and view.disable_3d:
   return fail("warmup was interrupted")
 if not view.disable_3d or not game.title_suspended:
  return fail("hidden world still running")
 game.set_process(false)
 for theme in 3:
  game.menu.change(1)
  var original:=PackedByteArray()
  for suspended in [false,true]:
   view.disable_3d=suspended
   await RenderingServer.frame_post_draw
   var start:=Time.get_ticks_usec()
   for i in 6: await RenderingServer.frame_post_draw
   var elapsed:=Time.get_ticks_usec()-start
   var calls:=view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
   var img:=view.get_texture().get_image()
   if img.is_empty() or img.get_used_rect().size.x==0 or img.get_pixel(20,20)==img.get_pixel(20,img.get_height()-20):
    return fail("empty capture")
   if not suspended: original=img.get_data()
   elif original!=img.get_data(): return fail("theme pixel mismatch")
   print("CPU title ",theme," paused ",suspended," calls ",calls," us/frame ",elapsed/6)
 game.set_process(true)
 game.menu.commanders.emit()
 if view.disable_3d or game.title_suspended: return fail("commander selection")
 await RenderingServer.frame_post_draw
 game.menu.show()
 for i in 2: await RenderingServer.frame_post_draw
 if not view.disable_3d: return fail("return to title")
 game.menu.deploy.emit()
 if view.disable_3d or not game.playing or not game.in_3d(): return fail("deploy")
 await RenderingServer.frame_post_draw
 game.menu.show()
 for i in 2: await RenderingServer.frame_post_draw
 game.free()
 if view.disable_3d: return fail("teardown")
 print("CPU DONE")
 get_tree().quit()
