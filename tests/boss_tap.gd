extends SceneTree
const Battle=preload("res://src/battle.gd")
# One tap on the boss, then everybody fires at him for the whole fight (151). The troops
# go on with the raiders before that, and older recordings know nothing of it.
func boss_fight(stage:int,taps:bool)->Battle:
 var b:=Battle.new(0,true)
 for flag in ["swift","second_wind","guns","fair","bites","drops","rally","warded","elites","shop","payout","showy","straight"]: b.set(flag,true)
 b.taps_boss=taps
 b.stages=3
 b.hazards=true
 b.set_level(1)
 b.opening=Battle.Opening.NONE
 b.set_assault(true)
 b.set_fierce(true)
 b.recruits=60
 b.time=60
 for i in stage: b.advance_stage()
 b.stage_from=b.time-1
 b.boss_at=b.time+.1
 return b

func fight(b:Battle,seconds:float):
 for i in roundi(seconds*60):
  b.health=5
  b.recruits=60
  b.tick(1.0/60)

func _init():
 for stage in 3:
  var b:=boss_fight(stage,true)
  assert(not b.wants_tap())
  b.mark(b.BOSS_TAP)
  assert(not b.boss_locked,"locked before he is out")
  fight(b,1.6)
  var full:float=b.boss
  assert(full>0 and b.wants_tap())
  # With somebody in front they fire, without anybody they wait.
  b.threats.clear()
  b.head=0
  b.gone.clear()
  b.foes.active.clear()
  assert(not b.has_target(),"they fire at a boss nobody has tapped")
  b.threats.append(400.0)
  assert(b.has_target())
  fight(b,1.0)
  assert(b.boss==full,"he is hurt without a tap")
  b.mark(b.BOSS_TAP)
  assert(b.boss_locked and not b.wants_tap())
  fight(b,2.5)
  assert(b.boss<full,"nobody fires at the locked boss")
  # An older recording: fire at will.
  var old:=boss_fight(stage,false)
  fight(old,1.6)
  var was:float=old.boss
  old.threats.clear()
  old.head=0
  fight(old,2.5)
  assert(not old.wants_tap() and old.boss<was)
 # The next boss wants his own tap.
 var c:=boss_fight(0,true)
 fight(c,1.0)
 c.mark(c.BOSS_TAP)
 c.advance_stage()
 assert(not c.boss_locked)
 print("boss tap ok")
 quit()
