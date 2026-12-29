extends SceneTree
const Battle=preload("res://src/battle.gd")

# The black hole keeps the line in order, crushes most of what it caught, throws
# the rest and the boss back, and never lands the last blow on him.
func _init():
 var b:=Battle.new(1,true)
 b.recruits=60
 while b.time<16:
  b.health=5
  b.recruits=60
  b.tick(1.0/60)
 for i in 120: b.threats.append(115)
 for i in 60*4: b.tick(1.0/60)
 b.health=5
 b.charge=1
 var before:=b.alive()
 var kills:=b.kills
 b.activate()
 assert(b.well_open() and b.charge<.01)
 while b.well_open():
  b.tick(1.0/60)
  for i in range(b.head+1,b.threats.size()): assert(b.threats[i]<=b.threats[i-1]+.001)
 assert(b.weak() and b.kills-kills>=before)
 assert(b.head==b.threats.size() or b.threats[b.head]<Battle.WELL_ROW)
 var plain:=b.shot_damage()
 for i in ceili(60*(Battle.WEAK_TIME+1)): b.tick(1.0/60)
 assert(not b.weak() and b.shot_damage()<plain)
 b.boss=5
 b.boss_max=5000
 b.boss_y=500
 b.boss_at=b.time-5
 b.recruits=0
 b.volley=1e6
 b.charge=1
 b.activate()
 var held:float=b.boss_y
 while b.well_open():
  b.health=5
  b.volley=1e6
  b.tick(1.0/60)
 assert(b.boss>0 and b.boss_y<held-150)
 # Pain charges the next one, a life far more than a soldier.
 var hit:=Battle.new(0,true)
 hit.recruits=50
 hit.volley=1e6
 hit.threats.append(Battle.LINE)
 var was:=hit.charge
 hit.tick(1.0/60)
 assert(hit.casualties==1 and hit.charge>was+Battle.PAIN)
 print("Passed order, crush, throw and weakness checks.")
 quit()
