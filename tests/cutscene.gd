extends SceneTree
const Game=preload("res://src/main.gd")
# The film of a boss's end: the battle waits, two taps skip it, the body is
# gone afterwards and the run goes on. Any film will do for the test.
const FILM:="res://assets/arcade/vega_rise.ogv"
func _init(): call_deferred("run")

func tap(g):
 var e:=InputEventScreenTouch.new()
 e.pressed=true
 e.position=Vector2(270,500)
 g._input(e)

func fell(film:bool):
 var g=Game.new()
 g.save_records=false
 root.add_child(g)
 g.set_physics_process(false)
 g.set_process(false)
 g.cutscene.films=[FILM,FILM] if film else ["res://none.ogv","res://none.ogv"]
 g.menu.hide()
 g.select(0)
 g.dev_jump(0,true)
 g.b.second_wind=false
 g.b.boss_locked=true
 var guard:=0
 while g.b.stage==0 and guard<1500:
  g.b.health=5
  g.b.recruits=120
  if g.b.boss>0: g.b.boss=1
  g._physics_process(1.0/60)
  guard+=1
 assert(g.b.stage==1,"the boss did not fall")
 return g

func run():
 # Without a film nothing changes.
 var plain=fell(false)
 for i in 60: plain._physics_process(1.0/60)
 assert(not plain.cutscene.on() and not plain.knockout.filmed)
 plain.queue_free()
 for skip in [true,false]:
  var g=fell(true)
  assert(g.film_due and g.cutscene.has(0) and not g.cutscene.on())
  var guard:=0
  while not g.cutscene.on() and guard<120:
   g._physics_process(1.0/60)
   guard+=1
  assert(g.cutscene.on() and g.knockout.filmed and g.cutscene.holds())
  var at:float=g.b.time
  for i in 20:
   g._physics_process(1.0/60)
   g.cutscene.advance(1.0/60)
  assert(g.b.time==at,"the battle must wait")
  # A finger that is still fighting does nothing, one tap only asks.
  g.cutscene.age=.3
  tap(g)
  assert(g.cutscene.on() and g.cutscene.asked<0)
  g.cutscene.age=1
  tap(g)
  assert(g.cutscene.on())
  if skip:
   tap(g)
   assert(not g.cutscene.on())
  else:
   # A break holds the film, then it plays on.
   g.cutscene.wait(true)
   var age:float=g.cutscene.age
   g.cutscene.advance(.5)
   assert(g.cutscene.age==age and not g.cutscene.visible)
   g.cutscene.wait(false)
   assert(g.cutscene.visible)
   g.cutscene.age=g.cutscene.length-g.cutscene.TAIL+.01
   assert(not g.cutscene.holds() and g.cutscene.on())
   g.cutscene.advance(2)
   assert(not g.cutscene.on())
  for i in 60: g.cutscene.advance(1.0/60)
  assert(not g.cutscene.visible)
  for i in 60: g._physics_process(1.0/60)
  assert(g.b.time>at and g.b.result=="")
  assert(g.knockout.body_time(.5)>5 and g.knockout.shake(.5)==0)
  assert(not g.knockout.told and not g.get_viewport().disable_3d)
  # A new run starts clean.
  g.begin_run()
  assert(not g.knockout.filmed and not g.film_due)
  g.queue_free()
 print("Passed film, waiting battle, skipping, break and clean restart.")
 quit()
