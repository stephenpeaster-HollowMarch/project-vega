extends SceneTree
const Game=preload("res://src/main.gd")

func _init(): run.call_deferred()

func report(label:String,samples:Array):
 samples.sort()
 print(label," median/p95 us ",samples[samples.size()/2],"/",samples[int(samples.size()*.95)])

func run():
 var game=Game.new()
 root.add_child(game)
 game.set_physics_process(false)
 game.set_process(false)
 game.lesson.done=true
 var scene=game.battlefield
 var pixels:="--pixels" in OS.get_cmdline_user_args()
 var belt:=[]
 var sample_belt=Game.Battle.Conveyor.new()
 sample_belt.scaled=true
 var bridge:=[]
 var simulation:=[]
 for pilot in 2:
  game.arcade.hero=pilot
  game.play_again()
  var b=game.b
  game.x=82 if pilot==0 else 458
  b.stand_x=game.x
  b.lane=pilot*2
  var seen:=false
  var fingerprint:=0
  for tick in 1440:
   var start:=Time.get_ticks_usec()
   b.tick(1.0/60)
   game.formation.follow(game.x,b.recruits)
   scene.follow(game.x,1.0/60)
   var middle:=Time.get_ticks_usec()
   scene.sync(b,game.x,game.formation)
   var end:=Time.get_ticks_usec()
   var count:int=scene.beams.visible_instance_count
   var stock:int=scene.goods.visible_instance_count
   fingerprint=hash([fingerprint,count,stock,scene.belt_rows,scene.active_row,scene.joiners.runners,b.recruits,b.alive()])
   if b.opening==b.Opening.NONE: seen=true
   if tick>30 and not seen:
    simulation.append(middle-start)
    bridge.append(end-middle)
    if not pixels:
     var t:=Time.get_ticks_usec()
     for repeat in 32: sample_belt.advance(b.time,b.recruits)
     belt.append((Time.get_ticks_usec()-t)/32.0)
   if pixels and tick in [20,120,240,360,600,900,1080,1250,1439]:
    game.queue_redraw()
    await RenderingServer.frame_post_draw
    var image:=root.get_texture().get_image()
    if image.is_empty() or image.get_pixel(10,10)==image.get_pixel(270,312):
     quit(1)
     return
    print("frame ",pilot," ",tick," ",hash(image.get_data()))
  print("state ",pilot," ",fingerprint," calm ",b.prologue)
  if not seen or b.prologue<=0:
   quit(2)
   return
 if not pixels:
  report("tick + follow",simulation)
  report("3D sync",bridge)
  report("isolated pricing + belt advance",belt)
 game.free()
 await create_timer(.6).timeout
 quit()
