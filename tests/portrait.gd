extends SceneTree
const Game = preload("res://src/main.gd")
const Face = preload("res://src/portrait.gd").Face

func _init():
 call_deferred("check")

func check():
 var game = Game.new()
 root.add_child(game)
 game.menu.deploy.emit()
 var b = game.b
 var p = game.portrait
 assert(p.expression(b)==Face.SIGNATURE)
 b.time=2
 assert(p.expression(b)==Face.FOCUSED)
 b.cache_number=1
 p.update(b,5,0)
 assert(p.expression(b)==Face.CURIOUS)
 b.health=4
 p.update(b,5,1)
 assert(p.expression(b)==Face.WARNING)
 b.time+=2
 assert(p.expression(b)==Face.FOCUSED)
 b.charge=1
 assert(p.expression(b)==Face.SIGNATURE)
 b.health=2
 assert(p.expression(b)==Face.WARNING)
 var tap = InputEventScreenTouch.new()
 tap.position=Vector2(55,910)
 tap.pressed=true
 game._input(tap)
 game._physics_process(1.0/60)
 assert(b.lane==1 and b.boost>0 and p.expression(b)==Face.OVERDRIVE)
 b.result="Bridge secured"
 assert(p.expression(b)==Face.VICTORY)
 b.result="Boss broke through"
 assert(p.expression(b)==Face.WARNING)
 game.steer(Vector2(270,700),true)
 assert(game.portrait.expression(game.b)==Face.SIGNATURE)
 game.select(1)
 game.steer(Vector2(270,700),true)
 game.b.charge=1
 game._input(tap)
 game._physics_process(1.0/60)
 assert(game.b.boost>0 and game.portrait.expression(game.b)==Face.OVERDRIVE)
 var regions=[]
 for face in 6:
  var rect=game.portrait.nyx_region(face)
  assert(Rect2(Vector2.ZERO,game.portrait.NYX.get_size()).encloses(rect))
  assert(rect.size.x>=126)
  for prev in regions: assert(not rect.intersects(prev))
  regions.append(rect)
 print("Passed six portrait states, touch activation and retry.")
 game.free()
 await create_timer(0.6).timeout
 quit()
