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
 squad.follow(246)
 assert(is_equal_approx(squad.points[0].x,initial[0].x-24) and squad.points[255]==initial[255])
 for x in [100,440,270]:
  for tick in 5: squad.follow(x)
  var settled=squad.revision
  squad.follow(x)
  assert(settled==squad.revision)
  for i in 256:
   var slot=squad.points[i]
   assert(slot.x>=10 and slot.x<=530 and slot.y>=748 and slot.y<=852)
   assert(is_equal_approx(slot.x,initial[i].x+x-270))
   for j in i: assert(slot.distance_to(squad.points[j])>7)
 # At capacity the commander still steers while the rear fans toward center.
 for x in [440,100,270]:
  for tick in 20:
   squad.follow(x,256)
   for slot in squad.points: assert(slot.x>=10 and slot.x<=530)
  assert(squad.spread==1)
  assert(absf(squad.points[0].x-x)<11)
  assert(absf(squad.points[255].x-squad.points[254].x)>260)
  var settled=squad.revision
  squad.follow(x,256)
  assert(squad.revision==settled)
 for tick in 20: squad.follow(270,40)
 assert(squad.points==initial)
 # Check both extremes and reversals while the rear files are still moving.
 for count in [40,80,160,256]:
  var moving=Formation.new()
  var x:=270.0
  for lane in [0,2,0,1]:
   var before=x
   var ticks:=0
   while x!=270+(lane-1)*Formation.REACH and ticks<20:
    x=Formation.advance(x,lane,1.0/60)
    moving.follow(x,count)
    for i in count:
     var slot=moving.points[i]
     assert(slot.x>=12 and slot.x<=528)
    ticks+=1
   assert(ticks==(15 if absf(x-before)>200 else 8))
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
 quit()
