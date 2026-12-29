extends SceneTree
const Game=preload("res://src/main.gd")
func _init(): call_deferred("run")
func run():
 var game=Game.new()
 root.add_child(game)
 game.menu.deploy.emit()
 game.set_process(false)
 game.set_physics_process(false)
 game.b.recruits=256
 game.formation.follow(270,256)
 game.b.time=10
 for i in 2048: game.b.threats.append(695.-i*575./2048)
 for size in [Vector2i(1080,1920),Vector2i(540,960)]:
  root.size=size
  root.msaa_3d=Viewport.MSAA_4X if size.x==1080 else Viewport.MSAA_DISABLED
  var samples=[]
  for i in 11:
   var start=Time.get_ticks_usec()
   game.queue_redraw()
   await RenderingServer.frame_post_draw
   if i>=3: samples.append(Time.get_ticks_usec()-start)
  samples.sort()
  var im=root.get_texture().get_image()
  print(im.get_size()," median us ",samples[4]," swarm ",game.battlefield.swarm.visible_instance_count," allies ",game.battlefield.allies.visible_instance_count)
  assert(im.get_size()==size and game.battlefield.swarm.visible_instance_count==2048)
  var args:=OS.get_cmdline_user_args()
  if args.size()==1: im.save_png(args[0]+str(size.x)+".png")
 quit()
