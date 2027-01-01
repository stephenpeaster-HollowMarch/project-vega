extends SceneTree
# THE TROOPS CHEER WHEN SHE IS BACK UP (Stephen, January 1, 191). After CONTINUE her help runs up while she gets to her
# feet, nobody is missing when she stands, all of them cheer with the crowd from the end of level 1, and only then the
# battle goes on. Runs in the 3D build only.
const Game=preload("res://src/main.gd")
func _init(): call_deferred("run")
func run():
 preload("res://src/arcade.gd").goes_on=true
 for who in 2: await once(who,0)
 await once(0,1) # after the first boss his own cheer is long over: they cheer for her all the same
 # A check that fails ends only the function it stands in, so the good ones are counted.
 if plant:
  print("planted fault found: ",passed==0)
  quit(0 if passed==0 else 1)
  return
 if passed!=3:
  print("FAILED: only ",passed," of 3")
  quit(1)
  return
 print("Both heroines: up, everybody there, everybody cheers, then the battle goes on.")
 quit()
var passed:=0
var plant:=OS.get_cmdline_user_args().has("plant") # rejoice.gd -- plant: one soldier is still on his way, the test must notice
func once(who:int,wave:int):
 var g=Game.new()
 g.save_records=false
 root.add_child(g)
 await process_frame
 g.touch_seen=true
 g.menu.hide()
 g.choose_level(1)
 g.select(who)
 g.begin_run()
 g.lesson.done=true
 g.films=false
 var b=g.b
 b.opening=b.Opening.NONE
 for k in wave: b.advance_stage()
 var start:float=b.time
 if wave>0: b.cleared_at=b.time-60
 var turns:=0
 while b.time<start+4 and turns<900:
  turns+=1
  b.health=5
  b.recruits=maxi(20,b.recruits)
  await process_frame
 assert(b.time>=4)
 b.recruits=0
 b.health=1
 b.hurt(1,g.x)
 assert(b.result!="")
 await process_frame
 g.get_up()
 var scene=g.battlefield
 var still:float=b.time
 var up:float=g.LIES+g.gets_up()
 var cheered:=-1.0
 var far:float=scene.held_back
 assert(far>200,"the enemies march up again while she gets up")
 var waited:=0.0
 turns=0
 while g.up_for>=0 and turns<900:
  turns+=1
  await process_frame
  waited=maxf(waited,g.up_for)
  # They come closer all the time and never hurry: nobody runs on the spot, nobody jumps when the battle goes on.
  if turns>3 and g.up_for>=0: assert(scene.held_back<far)
  if g.up_for<0: assert(far<84*.12 and scene.held_back==0,"the enemies jump to their places")
  far=scene.held_back
  assert(g.up_for<0 or b.time==still)
  if turns>3 and g.up_for>=0: assert(float(scene.support.get_shader_parameter("glee"))>=0,"whoever has arrived aims at nothing before he cheers")
  if cheered<0 and scene.rejoiced>=0:
   cheered=g.up_for
   if plant: scene.rising[0]=1e9
   assert(scene.rising.is_empty(),"somebody is still on his way while the others cheer")
   assert(g.sound.last_play.has("cheering"),"the crowd of level 1 is not heard")
  if cheered>=0 and g.up_for>=0: assert(float(scene.support.get_shader_parameter("glee"))>=0 and scene.absent(0))
 assert(cheered>=up and cheered<up+.4,"they cheer when she stands, not before and not late")
 assert(g.up_for<0 and waited<up+2)
 turns=0
 while scene.rejoiced>=0 and turns<400:
  turns+=1
  await process_frame
 assert(b.time>still and not scene.absent(0))
 g.queue_free()
 await process_frame
 passed+=1
