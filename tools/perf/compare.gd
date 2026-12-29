extends Node
func _ready(): call_deferred("run")

func run():
 var game=preload("res://src/main.gd").new()
 add_child(game)
 game.set_physics_process(false)
 game.set_process(false)
 game.menu.hide()
 var scene=game.battlefield
 for mode in ["march","overdrive","well"]:
  game.select(1 if mode=="well" else 0)
  game.steer(Vector2(270,700),true)
  var b=game.b
  b.stage=1
  b.time=12.0
  b.recruits=64 if mode=="march" else 300
  b.belt.aid=b.tune.aid
  b.belt.most=b.cap()
  b.belt.mixed=true
  b.belt.set_maxed(b.recruits>=b.cap())
  for i in 30: game.formation.follow(270,b.recruits)
  b.head=0
  b.threats.resize(1000)
  for i in 1000: b.threats[i]=690.0-i*.56
  if mode=="well":
   b.open_well()
   b.well_at-=b.WELL_LAND
  for frame in 72:
   scene.original=(frame%4 in [0,3])
   scene.times.clear()
   b.time+=1.0/60
   if mode=="overdrive": b.boost=b.OVERDRIVE_TIME-frame/60.0
   var start:=Time.get_ticks_usec()
   b.belt.advance(b.time,b.recruits)
   scene.times.advance=Time.get_ticks_usec()-start
   start=Time.get_ticks_usec()
   b.tick_well(1.0/60)
   scene.times.tick_well=Time.get_ticks_usec()-start
   game.queue_redraw()
   await RenderingServer.frame_post_draw
   if not game.playing or scene.swarm.visible_instance_count!=1000 or not scene.times.has("swarm") or (mode=="well" and not b.well_open()):
    print("CPU FAIL fixture ",mode)
    return
   if frame>=12: print("CPU ",JSON.stringify([mode,scene.original,scene.times]))
 print("CPU DONE")
