extends SceneTree

# Plays a whole run through the real game with target taps, an orbital call
# and steering, then writes a report for tests/replay.gd to reproduce.
const Game=preload("res://src/main.gd")
func _init(): call_deferred("run")

func run():
 var game=Game.new()
 root.add_child(game)
 var driver=preload("res://tests/run_driver.gd").new()
 driver.start(game)
 while game.b.result=="" and game.history.size()<20000:
  driver.step(game)
 assert(game.b.stage==2 and driver.targeted>=2 and game.lesson.done and game.b.picked>=0)
 var file:=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
 file.store_string(JSON.stringify({"build":"breakwater-03","hero":"VEGA","state":game.feedback.describe(game),"tick":game.history.size(),"inputs":game.history.get_string_from_ascii()},"",true,true))
 file.close()
 print("Recorded ",game.history.size()," ticks, ",game.b.result,", power ",game.b.picked)
 game.free()
 await create_timer(0.6).timeout
 quit()
