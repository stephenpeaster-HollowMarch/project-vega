extends SceneTree
# CPU pose and buffer updates only. No draw, physics, or device FPS claim.
const Game=preload("res://src/main.gd")
func _init(): call_deferred("run")

func run():
 var game=Game.new()
 root.add_child(game)
 var scene=game.battlefield
 var b=game.b
 b.stage=1
 b.threats.resize(2048)
 b.threats.fill(390.0)
 b.recruits=256
 game.formation.follow(270,256)
 for actors in [0,7]:
  if actors:
   for i in 7:
    b.foes.enlist(0 if i<3 else 1,0,100)
    b.foes.active.back().y=255+i*36
  var costs:Array[int]=[]
  var totals:Array[int]=[]
  for frame in 360:
   b.time=2.0+frame/60.0
   var start:=Time.get_ticks_usec()
   scene.sync_threats(b)
   var posed:=Time.get_ticks_usec()
   scene.sync_swarm(b)
   scene.sync_allies(b,game.formation,b.time)
   var end:=Time.get_ticks_usec()
   if frame>=60:
    costs.append(posed-start)
    totals.append(end-start)
  assert(scene.swarm.visible_instance_count==2048 and scene.allies.visible_instance_count==scene.ALLIES_SHOWN)
  for actor in scene.walkers+scene.runners: assert(actor.root.visible==(actors>0))
  costs.sort()
  totals.sort()
  print(actors," specials, median/p95 us: pose ",costs[149],"/",costs[284],", with crowd ",totals[149],"/",totals[284])
 quit()
