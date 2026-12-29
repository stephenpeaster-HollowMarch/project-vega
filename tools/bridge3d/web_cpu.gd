extends Node
# Test-only CPU benchmark. No changes to the player scene or the gameplay clock.
func _ready(): call_deferred("run")

func run():
 var game=preload("res://src/main.gd").new()
 add_child(game)
 game.menu.deploy.emit()
 game.set_process(false)
 game.set_physics_process(false)
 var scene=game.battlefield
 var b=game.b
 b.stage=1
 b.head=0
 b.recruits=256
 for i in 30: game.formation.follow(270,256)
 for n in [1000,2048]:
  b.threats.resize(n)
  for i in n: b.threats[i]=690.0-i*560.0/n
  for mode in ["march","repulse"]:
   if mode=="repulse": b.repel()
   scene.sync(b,270,game.formation)
   for pass_id in 2:
    var swarm:=[]
    var submit:=[]
    var sync:=[]
    for batch in 9:
     var start:=Time.get_ticks_usec()
     for frame in 24:
      b.time+=1.0/60
      scene.sync_swarm(b)
     swarm.append((Time.get_ticks_usec()-start)/24.0)
     start=Time.get_ticks_usec()
     for frame in 24: scene.swarm.buffer=scene.buffers[0]
     submit.append((Time.get_ticks_usec()-start)/24.0)
     start=Time.get_ticks_usec()
     for frame in 24:
      b.time+=1.0/60
      scene.sync(b,270,game.formation)
     sync.append((Time.get_ticks_usec()-start)/24.0)
    if pass_id==1:
     swarm.sort()
     submit.sort()
     sync.sort()
     print("CPU ",n," ",mode," us swarm ",swarm[4]," submit ",submit[4]," bridge ",sync[4]," bytes ",scene.buffers[0].size()*4)
   b.repulse_offsets.clear()
   b.boost=0
  if scene.swarm.visible_instance_count!=n:
   print("CPU FAIL count")
   return
 for frame in 12:
  game.queue_redraw()
  await RenderingServer.frame_post_draw
 print("CPU DONE")
