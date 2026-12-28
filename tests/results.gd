extends SceneTree
const Game=preload("res://src/main.gd")

func _init():
 call_deferred("check")

func check():
 var game=Game.new()
 root.add_child(game)
 game.menu.deploy.emit()
 var run=game.b
 run.result="Vega fell"
 assert("center" in game.run_tip())
 run.kills=20
 assert("cache" in game.run_tip())
 run.cache_number=1
 assert("warning" in game.run_tip())
 run.result="Boss broke through"
 assert("boss" in game.run_tip())
 run.charge=1
 assert("Overdrive" in game.run_tip())
 run.result="Bridge secured"
 assert("challenge" in game.run_tip())
 for point in [Vector2(270,880),Vector2(115,172),Vector2(270,450)]:
  game.steer(point,true)
  assert(game.b==run and game.playing)
 game.steer(Vector2(400,430),true)
 assert(game.selected==1 and not game.playing)
 game.steer(game.DEPLOY.get_center(),true)
 assert(game.playing and game.b.hero==1)
 game.b.result="Vega fell"
 game.b.charge=1
 assert("Repulse" in game.run_tip())
 game.steer(game.DEPLOY.get_center(),true)
 assert(game.playing and game.b.hero==1 and game.b.result=="")
 print("Passed result tips, tap boundaries, commander switch and retry.")
 quit()
