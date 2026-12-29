extends SceneTree
const Formation=preload("res://src/formation.gd")
const Game=preload("res://src/main.gd")
const Battle=preload("res://src/battle.gd")

func _init():
 call_deferred("run")

func run():
 var squad=Formation.new()
 assert(squad.points.size()==256)
 var initial=squad.points.duplicate()
 for count in [1,24,256]:
  squad=Formation.new()
  squad.follow(270,count)
  for target in [76,464,76,270]:
   for frame in 100:
    var clocks=squad.stride.duplicate()
    squad.follow(target,count)
    for rank in 4:
     var delta=fposmod(squad.stride[rank]-clocks[rank],1.0)
     assert(delta>.009 and delta<.028)
     if absf(squad.speeds[rank])>85: assert(squad.jogging[rank]==1)
     if absf(squad.speeds[rank])<52: assert(squad.jogging[rank]==0)
 for count in [1,8,36,80,160,256]:
  squad=Formation.new()
  for tick in 16: squad.follow(270,count)
  var start=squad.points.duplicate()
  squad.follow(76,count)
  assert(absf(squad.points[0].x-start[0].x)<5)
  for tick in 18: squad.follow(76,count)
  var carry=squad.points[0].x
  squad.follow(464,count)
  assert(squad.points[0].x<carry)
  assert(squad.pace[0]>0)
  for target in [464,76,270]:
   for tick in 200:
    var prior=squad.points.duplicate()
    squad.follow(target,count)
    for i in count:
     var slot=squad.points[i]
     assert(slot.x>=33 and slot.x<=507 and slot.y>=758 and slot.y<=852)
     assert(slot.distance_to(prior[i])<6.7)
   assert(squad.pace[0]==0)
   assert(absf(squad.points[0].x-target)<125)
  assert(squad.points[0].distance_to(start[0])<.1)
  var revision=squad.revision
  squad.follow(270,count)
  assert(squad.revision==revision)
 for lane in [0,2]:
  var b=Battle.new()
  b.lane=lane
  b.recruits=256
  b.threats.append(420)
  b.shoot()
  assert(b.kills==1 and b.aim_lane()==1 and b.fired_lane==1 and b.lane==lane)
  b.recruits-=1
  b.shoot()
  assert(b.aim_lane()==lane or b.recruits==256)
  assert(b.fired_lane==lane)
 var game=Game.new()
 root.add_child(game)
 game.menu.deploy.emit()
 game.b.lane=2
 game.b.recruits=8
 game._physics_process(1.0/60)
 var during=game.formation.points.duplicate()
 assert(during!=initial)
 game.set_break(true)
 for i in 20: game._physics_process(1.0/60)
 assert(game.formation.points==during)
 game.set_break(false)
 game.b.result="Vega fell"
 game.steer(Vector2(270,700),true)
 assert(game.formation.points==initial and game.history.is_empty())
 print("Passed formation spacing, trail, idle cache and full-squad aiming.")
 game.free()
 await create_timer(0.6).timeout
 quit()
