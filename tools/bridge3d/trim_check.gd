extends SceneTree
const Game=preload("res://src/main.gd")

func _init():
 call_deferred("run")

func run():
 var game=Game.new()
 root.add_child(game)
 game.menu.deploy.emit()
 game.set_physics_process(false)
 var scene=game.battlefield
 var full=scene.soldier_quad(1.0)
 full.surface_set_material(0,scene.march)
 var trimmed=scene.swarm.mesh
 for count in [256,2048]:
  game.b.threats.clear()
  for i in count: game.b.threats.append(695.-i*575./count)
  for x in [270,76,464]:
   game.x=x
   game.b.time+=.183
   scene.follow(x,1.)
   var frames:=[]
   for mesh in [full,trimmed]:
    scene.swarm.mesh=mesh
    game.queue_redraw()
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    frames.append(root.get_texture().get_image())
   var a:Image=frames[0]
   if a.is_empty() or a.get_size()!=Vector2i(540,960) or a.get_pixel(10,10)==a.get_pixel(270,312):
    quit(1)
    return
   var metrics=a.compute_image_metrics(frames[1],false)
   print(count," at ",x," ",metrics)
   if metrics.max>4 or metrics.mean>.01:
    push_error("Raider crop changed the rendered image beyond tolerance")
    quit(1)
    return
 quit()
