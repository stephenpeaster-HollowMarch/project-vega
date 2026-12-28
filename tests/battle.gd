extends SceneTree
const Battle=preload("res://src/battle.gd")
func _init():
 for pilot in 2: check_rails(pilot)
 for strategy in [0,1,2,3,4]:
  var b=Battle.new(1 if strategy==4 else 0)
  for frame in 6000:
   if strategy == 1:
    b.lane=0
   elif strategy >= 2:
    b.lane=1 if b.time>=72 or (b.head < b.threats.size() and b.threats[b.head]>560) else (0 if b.recruits<4 else 2)
    if strategy>=3:b.activate()
   b.tick(1.0/60)
   if b.result!="":break
  assert(b.recruits<=256)
  assert(b.result == ("Vega fell" if strategy<2 else "Bridge secured"))
  print(strategy," ",b.result," ",b.time," ",b.recruits," ",b.kills)
 for index in 2:
  for size in [0,4,128,250,255]:
   var game=Battle.new()
   game.cache_number=index
   game.recruits=size
   game.lane=2
   game.cache_hp=1
   var expected=mini(256,size+33 if index==0 else size*2)
   assert(game.cache_total()==expected)
   game.shoot()
   assert(game.recruits==expected and game.gained==expected-size)
 var gate=Battle.new()
 gate.recruits=37
 gate.cache_number=1
 gate.cache_hp=529
 assert(gate.cache_window()==Battle.CacheWindow.CHIP)
 gate.boost=5
 assert(gate.cache_window()==Battle.CacheWindow.FINISH)
 gate.boost=.1
 assert(gate.cache_window()==Battle.CacheWindow.CHIP)
 gate.threats.assign([Battle.LINE-4*Battle.MARCH_SPEED])
 assert(gate.cache_window()==Battle.CacheWindow.DEFEND)
 gate.lane=2
 assert(gate.cache_window()==Battle.CacheWindow.CHIP)
 gate.threats[0]=Battle.LINE-3*Battle.MARCH_SPEED
 assert(gate.cache_window()==Battle.CacheWindow.DEFEND)
 gate.threats.clear()
 gate.time=Battle.BOSS_AT-4
 assert(gate.cache_window()==Battle.CacheWindow.DEFEND)
 var nyx=Battle.new(Battle.Hero.NYX)
 nyx.threats.assign([650.0,300.0])
 nyx.charge=1
 nyx.activate()
 assert(nyx.threats[0]==320 and nyx.threats[1]==115 and nyx.charge==0)
 nyx.activate()
 assert(nyx.threats[0]==320)
 quit()

func check_rails(pilot:int):
 var b=Battle.new(pilot)
 b.recruits=256
 b.lane=2
 for frame in 100: b.tick(1.0/60)
 assert(b.rail_lane==0 and b.rails==0)
 b.lane=0
 for frame in 89: b.tick(1.0/60)
 assert(b.rails==0 and b.rail_time>1.4)
 b.lane=1
 b.tick(1.0/60)
 assert(b.rail_time==0)
 for level in Battle.MAX_RAILS:
  b.lane=b.rail_lane
  for frame in 90: b.tick(1.0/60)
  assert(b.rails==level+1 and b.rail_lane!=b.lane and b.fired_lane==1)
 b.lane=b.rail_lane
 for frame in 100: b.tick(1.0/60)
 assert(b.rails==6)
 b.threats.assign([220.0,200.0])
 b.head=0
 b.boss=5300
 b.shoot()
 assert(b.impact_count==2 and b.boss_damage==roundi((b.shot_damage()-2)*1.3))
 b.recruits=255
 assert(b.aim_lane()==b.lane and b.rails==6)
