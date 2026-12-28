extends SceneTree
const Game=preload("res://src/main.gd")

func _init():
 call_deferred("check")

func check():
 # The displayed target should beat an unobstructed boss without skills.
 for pilot in 2:
  for size in [74,Game.BOSS_GOAL]:
   var b=Game.Battle.new(pilot)
   b.time=Game.Battle.BOSS_AT
   b.recruits=size
   for frame in 1200:
    b.tick(1.0/60)
    if b.result!="": break
   assert(b.result==("Bridge secured" if size==Game.BOSS_GOAL else "Boss broke through"))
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
 run.cache_number=2
 run.recruits=74
 assert("200 recruits" in game.run_tip())
 run.recruits=200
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
 game.menu.hide()
 game.b.time=80
 game.b.boss=1
 game.b.boss_y=375
 game._physics_process(1.0/60)
 assert(game.finish_time==0 and game.b.result=="Bridge secured")
 var tap=InputEventScreenTouch.new()
 tap.pressed=true
 tap.position=game.DEPLOY.get_center()
 game._input(tap)
 assert(game.finish_time==0)
 game.feedback.capturing=true
 game._process(.6)
 game.feedback.capturing=false
 game.feedback.modal.show()
 game._process(.6)
 game.feedback.modal.hide()
 assert(game.finish_time==0)
 game._process(.45)
 game._physics_process(1.0/60)
 assert(game.history.size()==1 and game.finish_time>0)
 game._input(tap)
 assert(game.finish_time<0 and game.b.result=="Bridge secured")
 game._input(tap)
 assert(game.history.is_empty() and game.b.result=="")
 game.b.time=80
 game.b.boss=1
 game._physics_process(1.0/60)
 game._process(game.VICTORY_TIME)
 assert(game.finish_time<0 and game.b.result=="Bridge secured")
 for boss in [false,true]:
  game.steer(game.DEPLOY.get_center(),true)
  game.b.time=85
  game.b.lane=2
  game.b.boss=211
  game.b.boss_y=709.9 if boss else 460
  game.b.health=1
  game.b.volley=1
  if not boss:
   game.b.passed=4
   game.b.threats.append(709.9)
  game._physics_process(1.0/60)
  assert(game.finish_time==0 and game.b.result==("Boss broke through" if boss else "Vega fell"))
  assert(("211 HP" if boss else "5 drones") in game.loss_detail())
  assert("center" in game.run_tip())
  game._input(tap)
  game.feedback.capturing=true
  game._process(.5)
  game.feedback.capturing=false
  assert(game.finish_time==0 and game.history.size()==1)
  if boss:
   game._process(.4)
   game._input(tap)
  else: game._process(game.BREACH_TIME)
  assert(game.finish_time<0 and game.history.size()==1)
 print("Passed result tips, tap boundaries, commander switch and retry.")
 quit()
