extends SceneTree
# A new run begins while the old fire still burns (pause, start again): nothing of it may stand on the new road, on a new pickup or in the air.
# Found January 2, 7:53 AM by reading, not by eye. `-- plant`: the fire keeps what it had, and the test has to say so. `-- nyx`: the same with a changed heroine.
const Game=preload("res://src/main.gd")
func _init(): call_deferred("run")
func run():
 if not ResourceLoader.exists("res://stage/jet.gd"):
  print("flame_again: no stage here"); quit(); return
 var plant:="plant" in OS.get_cmdline_user_args()
 load("res://stage/jet.gd").flows=true
 var g=Game.new()
 g.save_records=false
 root.add_child(g)
 await process_frame
 g.menu.hide()
 g.choose_level(1)
 g.select(0)
 g.begin_run()
 g.lesson.done=true
 g.films=false
 var b=g.b
 b.opening=b.Opening.NONE
 while b.time<22.0:
  b.health=5
  b.recruits=150
  b.lane=1
  await process_frame
 b.cores.take(b)
 b.cores.arm=b.cores.FIRE
 b.cores.armed_at=b.time
 for i in 90:
  b.health=5
  b.recruits=150
  b.cores.armed_at=maxf(b.cores.armed_at,b.time-4.0)
  await process_frame
 var jet=g.battlefield.jet
 var before:=[jet.bed,jet.licks.size()]
 if jet.bed<.3 or jet.licks.is_empty():
  push_error("Nothing burned before the start, the test proves nothing: %s"%[before]); quit(1); return
 if "nyx" in OS.get_cmdline_user_args(): g.select(1)
 g.begin_run()
 var worst:=0
 var longest:=0
 for i in 40:
  await process_frame
  if plant: jet.licks.append(0)
  var left:int=jet.licks.size()+(1 if jet.bed>.02 else 0)+jet.seared.size()+(1 if jet.stream and jet.stream.visible else 0)
  worst=maxi(worst,left)
  if left>0: longest=i+1
 if plant:
  print("Planted fault %s"%("found: flames in %d pictures of the new run"%longest if worst>0 else "NOT FOUND")); quit(0 if worst>0 else 1); return
 if worst>0:
  push_error("The old fire burns on in the new run: %d things, until picture %d, clock %.2f"%[worst,longest,g.b.time]); quit(1); return
 print("Flame again passed: burned at %.2f with %d flames, nothing of it in 40 pictures of the new run"%before); quit()
