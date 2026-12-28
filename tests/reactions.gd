extends SceneTree
const Battle=preload("res://src/battle.gd")
const Reactions=preload("res://src/reactions.gd")

func _init():
 check_fire()
 var b=Battle.new()
 var fx=Reactions.new()
 b.lane=0
 b.small_hp=1
 b.threats.assign([709.0,709.0,540.0])
 b.tick(1.0/60)
 fx.tick(b)
 assert(b.recruits==0 and b.health==4)
 assert(fx.lost==1 and fx.injured==1 and fx.left_gain==1)
 assert(b.passed==2)
 b.lane=1
 b.volley=0
 b.tick(1.0/60)
 assert(b.impact_id==2 and b.impact_count==1)
 assert(is_equal_approx(b.impact_y[0],b.target))
 assert(b.gained==0 and b.casualties==0 and b.wounds==0)
 b.lane=2
 b.volley=0
 b.cache_hp=1
 b.recruits=249
 b.tick(1.0/60)
 fx.tick(b)
 assert(b.opened and b.recruits==256 and fx.right_gain==7)
 b.recruits=0
 b.cache_hp=1
 b.volley=0
 b.tick(1.0/60)
 fx.tick(b)
 assert(b.opened and fx.right_gain==0)
 b.lane=1
 for i in 90:
  b.tick(1.0/60)
  fx.tick(b)
 assert(fx.right_until<b.time and fx.left_until<b.time and fx.loss_until<b.time)
 print("Passed simultaneous payout, loss, damage, targeting, cap and expiry checks.")
 quit()

func check_fire():
 var squad=preload("res://src/formation.gd").new()
 var b=Battle.new()
 var fx=Reactions.new()
 b.lane=2
 b.cache_hp=1
 b.shoot()
 fx.capture(b,100,squad)
 assert(b.recruits==33 and fx.origins.size()==1)
 for count in [1,4,11,33,256]:
  b.recruits=count
  b.shoot()
  fx.capture(b,270,squad)
  assert(fx.origins.size()==mini(count+1,Battle.MAX_TRACERS))
  for i in range(1,fx.origins.size()):
   var slot=squad.points.find(fx.origins[i]+Vector2(0,5))
   assert(slot>=0 and slot<count and fx.origins.find(fx.origins[i])==i)
  var frozen=fx.origins.duplicate()
  squad.follow(246)
  fx.capture(b,246,squad)
  assert(frozen==fx.origins)
 b.charge=1
 b.activate()
 b.shoot()
 fx.capture(b,270,squad)
 assert(fx.shot_color==Reactions.AMBER)
 var nyx=Battle.new(Battle.Hero.NYX)
 fx=Reactions.new()
 nyx.shoot()
 fx.capture(nyx,270,squad)
 assert(fx.shot_color==Reactions.VIOLET)
