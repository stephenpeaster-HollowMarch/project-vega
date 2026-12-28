extends SceneTree
const Game=preload("res://src/main.gd")
func _init():
 call_deferred("run")
func run():
 var game=Game.new()
 root.add_child(game)
 game.menu.deploy.emit()
 game.select(1)
 game.steer(Vector2(270,700),true)
 var b=game.b
 b.recruits=256
 for tick in 20: game.formation.follow(270,b.recruits)
 for i in 2048: b.threats.append(695-i*.28)
 for phase in 3:
  if phase==1:
   b.charge=1
   b.activate()
  if phase==2: b.boost=0
  var samples=[]
  for i in 210:
   var start=Time.get_ticks_usec()
   game.battlefield.sync(b,270,game.formation)
   if i>=30: samples.append(Time.get_ticks_usec()-start)
  samples.sort()
  print(["March","Repulse","Recovery"][phase], " median/p95 us ",samples[90],"/",samples[171])
 quit()
