extends SceneTree
const Game=preload("res://src/main.gd")

func _init():
 call_deferred("compare")

func compare():
 var game=Game.new()
 root.add_child(game)
 game.menu.deploy.emit()
 game.set_physics_process(false)
 game.b.recruits=256
 for i in 2048: game.b.threats.append(695.0-i*.28)
 for lane in 3:
  game.b.lane=lane
  game.x=Game.Formation.advance(270,lane,1)
  for tick in 20:
   game.formation.follow(game.x,game.b.recruits)
   game.battlefield.follow(game.x,1.0/60)
  game.b.boss=1000 if lane==2 else 0
  game.b.boss_y=275
  game.queue_redraw()
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  var image=root.get_texture().get_image()
  if image.is_empty() or image.get_pixel(10,10)==image.get_pixel(270,312):
   quit(1)
   return
  var context=HashingContext.new()
  context.start(HashingContext.HASH_SHA256)
  context.update(image.get_data())
  print("frame ",lane," ",context.finish().hex_encode())
 quit()
