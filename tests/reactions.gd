extends SceneTree
const Battle=preload("res://src/battle.gd")
const Reactions=preload("res://src/reactions.gd")

func _init():
 check_fire()
 check_hits()
 check_repulse()
 check_boss_push()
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
 assert(b.impact_ids[0]==2 and b.impact_count==1)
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

func check_boss_push():
 # The first full push should buy enough time for a 140-recruit clear.
 for wait in [false,true]:
  var run=Battle.new(Battle.Hero.NYX)
  run.time=Battle.BOSS_AT
  run.recruits=140
  run.charge=1
  var hud=Reactions.new()
  for frame in 1500:
   run.tick(1.0/60)
   if run.result!="": break
   if run.charge>=1 and (not wait or "MAX DELAY" in hud.ready_hint(run)):
    run.activate()
  assert(run.result==("Bridge secured" if wait else "Boss broke through"))
  assert((run.boss_push==Battle.PUSH_LIMIT)==wait)
 var fx=Reactions.new()
 var queen=Battle.new(Battle.Hero.NYX,true)
 queen.fierce=false # in the game of today she opens the black hole instead
 queen.advance_stage()
 queen.boss=queen.boss_max
 queen.boss_y=Battle.BOSS_START+46
 assert("DELAY 1.0 s   /   MAX PUSH IN 2.5 s"==fx.ready_hint(queen))
 queen.boss_y=Battle.LINE
 queen.charge=1
 assert("MAX DELAY 3.5 s" in fx.ready_hint(queen))
 queen.activate()
 assert(is_equal_approx(queen.boss_eta(),Battle.PUSH_LIMIT/Battle.QUEEN_SPEED))
 for distance in [0,66,160,380]:
  var b=Battle.new(Battle.Hero.NYX)
  b.boss=Battle.BOSS_HP
  b.time=80
  b.boss_y+=distance
  b.charge=1
  var before=b.boss_visual_y()
  var eta=b.boss_eta()
  var gain=minf(distance,160)/Battle.BOSS_SPEED
  assert("DELAY %.1f s"%gain in fx.ready_hint(b))
  if distance<Battle.PUSH_LIMIT:
   assert("MAX PUSH IN" in fx.ready_hint(b))
   b.threats.append(700)
   assert("PUSH BACK" in fx.ready_hint(b))
   b.threats.clear()
  else: assert("MAX DELAY" in fx.ready_hint(b))
  b.activate()
  assert(is_equal_approx(b.boss_eta(),eta+gain))
  assert(is_equal_approx(b.boss_visual_y(),before))
  var previous=b.boss_push
  for tick in 22:
   b.tick(1.0/60)
   var offset=b.boss_visual_y()-b.boss_y
   assert(offset>=0 and offset<=previous)
   previous=offset
  assert(b.boss_visual_y()==b.boss_y)
 var vega=Battle.new()
 vega.boss=Battle.BOSS_HP
 vega.boss_y=400
 vega.charge=1
 vega.recruits=256
 vega.rails=6
 vega.activate()
 assert(vega.boss_visual_y()==400 and vega.shot_interval()==1.0/18)
 fx.tick(vega)
 assert(fx.full_strength(vega.time)==1)
 vega.boss=4000
 vega.time+=.1
 fx.tick(vega)
 var trail=fx.trailing_hp
 assert(trail>4000 and trail<Battle.BOSS_HP)
 fx.tick(vega)
 assert(fx.trailing_hp==trail)
 vega.time+=1
 fx.tick(vega)
 assert(fx.trailing_hp<trail and fx.trailing_hp>=vega.boss)
 assert(fx.full_strength(vega.time)==0)

func check_hits():
 var squad=preload("res://src/formation.gd").new()
 var b=Battle.new()
 var fx=Reactions.new()
 b.shoot()
 fx.capture(b,270,squad)
 assert(fx.hits.is_empty())
 b.threats.assign([332.0])
 b.shoot()
 fx.capture(b,270,squad)
 var first=fx.hits[0]
 assert(first.x==Battle.enemy_x(0,true) and first.y==332)
 assert(is_equal_approx(first.z,fx.HIT_DELAY))
 b.threats.clear()
 b.head=0
 fx.capture(b,76,squad)
 assert(fx.hits.size()==1 and fx.hits[0]==first)
 b.recruits=256
 for shot in 12:
  b.time+=1./18
  for i in 80: b.threats.append(245.)
  b.shoot()
  fx.capture(b,270,squad)
  assert(fx.hits.size()==mini(1+3*(shot+1),fx.HIT_LIMIT))
 for hit in fx.hits:
  assert(hit.y==245 and hit.z>b.time-fx.HIT_LIFE)
