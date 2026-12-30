extends SceneTree
const Game=preload("res://src/main.gd")
func _init(): call_deferred("run")

func play(g,ticks:int):
 for i in ticks:
  if g.b.result!="": return
  g.b.health=5
  g._physics_process(1.0/60)
  g.knock.hold=0

func press(g,at:Vector2):
 var e:=InputEventScreenTouch.new()
 e.position=at
 e.pressed=true
 g._input(e)

# Every button of the test menu does what it says, in every wave.
func run():
 var g=Game.new()
 root.add_child(g)
 g.set_physics_process(false)
 g.set_process(false)
 g.menu.hide()
 for hero in 2:
  g.select(hero)
  g.steer(Vector2(270,700),true)
  g.lesson.done=true
  play(g,60)
  # The button opens it, and the battle stands still behind it.
  var time:float=g.b.time
  press(g,Vector2(478,30))
  assert(g.dev.visible)
  play(g,30)
  assert(g.b.time==time)
  # It asks first. No goes back, yes does it.
  var squad:int=g.b.recruits
  press(g,g.dev.cell(5).get_center())
  assert(g.dev.visible and g.dev.page=="sure" and g.b.recruits==squad)
  press(g,g.dev.cell(1).get_center())
  assert(g.dev.visible and g.dev.page=="home" and g.b.recruits==squad)
  press(g,g.dev.cell(5).get_center())
  press(g,g.dev.cell(0).get_center())
  assert(g.dev.visible and g.dev.page=="home" and g.b.recruits==g.b.cap() and g.dev_used)
  press(g,g.dev.cell(7).get_center())
  assert(not g.dev.visible)
  for wave in 3:
   g.dev_choice("wave",wave)
   assert(g.b.stage==wave and g.b.boss<=0)
   play(g,90)
   assert(g.b.boss<=0 and g.b.threats.size()>0)
   for what in 13:
    var foes:int=g.b.foes.active.size()
    g.dev_choice("spawn",what)
    if what in [1,2]: assert(g.b.foes.active.size()==foes+1)
    if what in [3,4]: assert(g.b.obstacle.active(g.b.time) and g.b.obstacle.train==(what==4))
    play(g,70)
   g.dev_choice("boss",wave)
   play(g,150)
   assert(g.b.stage==wave and g.b.boss>0)
   g.b.charge=1
   g.b.activate()
   play(g,360)
   g.dev_choice("spawn",0)
   play(g,30)
 # No defeat: she loses soldiers and health, and the run goes on.
 g.dev_choice("unbeaten",0)
 g.b.recruits=0
 g.b.health=1
 for i in 5: g.b.hurt(3,270)
 assert(g.b.health==1 and g.b.result=="" and g.b.unbeaten and g.b.shielded)
 # Nothing touches her until she has a squad again, and nothing stops the clock.
 for i in 300:
  g.b.tick(1.0/60)
  assert(g.b.wounds==0 and g.b.health>=1)
 g.b.recruits=20
 g.b.tick(1.0/60)
 assert(not g.b.shielded)
 g.b.recruits=0
 g.dev_choice("unbeaten",0)
 g.b.hurt(3,270)
 assert(g.b.result=="Vega fell")
 print("Passed every spawn, wave, boss and fill button for both commanders.")
 quit()
