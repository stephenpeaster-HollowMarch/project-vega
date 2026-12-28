extends SceneTree
const Game=preload("res://src/main.gd")
const Battle=preload("res://src/battle.gd")

func _init():
 call_deferred("check")

func check():
 var b=Battle.new(Battle.Hero.NYX)
 assert(is_inf(b.seconds_to_line()))
 b.threats.assign([709.0,542.0])
 b.head=1
 assert(b.seconds_to_line()==2)
 b.boss=10
 b.boss_y=677
 assert(b.seconds_to_line()==1)
 b.charge=1
 b.activate()
 assert(b.seconds_to_line()>2)
 b.lane=0
 b.small_hp=1
 b.shoot()
 assert(b.small_max==5 and b.small_hp==5)
 b.lane=2
 b.cache_hp=1
 b.shoot()
 assert(b.cache_max==b.cache_hp and b.cache_max>72)
 var game=Game.new()
 root.add_child(game)
 game.menu.deploy.emit()
 game._physics_process(1.0/60)
 var tap:=InputEventScreenTouch.new()
 tap.pressed=true
 tap.position=Vector2(50,25)
 game._input(tap)
 var time=game.b.time
 for i in 60: game._physics_process(1.0/60)
 assert(game.paused and game.b.time==time and game.history.size()==1)
 tap.position=Vector2(270,470)
 game._input(tap)
 assert(not game.paused and game.b.lane==1)
 game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
 assert(game.paused)
 var key:=InputEventKey.new()
 key.keycode=KEY_ESCAPE
 key.pressed=true
 game._input(key)
 assert(not game.paused)
 print("Passed line timing, target health and pause tests.")
 quit()
