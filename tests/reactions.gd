extends SceneTree
const Battle=preload("res://src/battle.gd")
const Reactions=preload("res://src/reactions.gd")

func _init():
 check_fire()
 check_repulse()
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
 assert(is_equal_approx(fx.full_strength(b.time),1) and fx.full_strength(b.time+1)==0)
 b.recruits=0
 b.cache_hp=1
 b.volley=0
 b.tick(1.0/60)
 fx.tick(b)
 assert(b.opened and fx.right_gain==0 and fx.full_strength(b.time)==0)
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

func check_repulse():
 var b=Battle.new(Battle.Hero.NYX)
 b.threats.append(700)
 b.head=1
 b.kills=1
 for j in 130: b.threats.append(430-j*2)
 b.charge=1
 b.activate()
 assert(b.enemy_y(0)==430 and b.threats[1]==115)
 b.boost=0
 assert(b.enemy_y(0)>b.enemy_y(11) and b.enemy_y(11)>b.enemy_y(22))
 var previous=INF
 for i in 130:
  assert(b.threats[b.head+i]==115)
  assert(b.enemy_y(i)<=previous)
  previous=b.enemy_y(i)
 var first=b.enemy_y(0)
 var survivor=b.enemy_y(2)
 b.shoot()
 assert(is_equal_approx(b.impact_y[0],first) and b.enemy_y(0)==survivor)
 b.threats.append(115)
 assert(b.enemy_y(128)==115)
 b.threats[b.head]=542
 assert(b.enemy_y(0)==542 and b.seconds_to_line()==2)
 var fx=Reactions.new()
 var squad=preload("res://src/formation.gd").new()
 b.lane=0
 b.shoot()
 fx.capture(b,100,squad)
 assert(fx.hit_strength(0,b.time)==1 and fx.hit_strength(0,b.time+.17)==0)
 assert(fx.hit_strength(1,b.time)==0)
 b.threats.clear()
 b.head=0
 b.lane=1
 b.boss=500
 b.shoot()
 fx.capture(b,270,squad)
 assert(b.boss_damage==2 and fx.hit_strength(1,b.time)==1)
