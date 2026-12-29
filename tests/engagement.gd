extends SceneTree
const Battle=preload("res://src/battle.gd")

func run(pilot:int,engage:float)->Dictionary:
 var b=Battle.new(pilot,true)
 b.engage_y=engage
 b.set_assault(false)
 var alive:=[]
 var last:=-9.0
 var tick:=0
 while b.result=="" and b.time<160:
  # Decide every 1.5 seconds, about as late as a relaxed player.
  if b.time-last>=1.5:
   last=b.time
   b.lane=1 if b.time>=71 or b.seconds_to_line()<1.8 else (0 if b.recruits<8 else 2)
  b.tick(1.0/60)
  tick+=1
  if tick%30==0 and b.time>15 and b.time<72: alive.append(b.threats.size()-b.head)
 alive.sort()
 return {"won":b.result=="Bridge secured","median":alive[alive.size()/2],"low":alive[alive.size()/10],"spawned":b.kills+b.passed+b.threats.size()-b.head}

func _init():
 # Old shared-track rules keep unlimited range.
 assert(Battle.new().engage_y==0 and Battle.new(0,true).engage_y==Battle.ENGAGE_Y)
 # She fires from the first raider on the bridge. Rounds that fall short do no harm.
 var b=Battle.new(0,true)
 b.threats.append(Battle.ENGAGE_Y-10)
 for i in 3: b.tick(1.0/60)
 assert(b.shot_number==1 and b.kills==0 and b.impact_count==0)
 while b.threats.size()>b.head and b.threats[b.head]+Battle.MARCH_SPEED/60<Battle.ENGAGE_Y: b.tick(1.0/60)
 for i in 12: b.tick(1.0/60)
 assert(b.kills==1)
 # A strong volley stops at the edge of its range.
 b=Battle.new(0,true)
 b.recruits=200
 b.threats.append_array([500.0,460.0,Battle.ENGAGE_Y,Battle.ENGAGE_Y-1,200.0])
 b.shoot()
 assert(b.kills==3 and b.impact_count==3 and b.threats.size()-b.head==2)
 # The Dreadnought is always in range, including over a distant horde.
 b=Battle.new(0,true)
 b.threats.append(200.0)
 b.boss=100
 assert(b.has_target())
 b.shoot()
 assert(b.assault and b.boss==99 and b.kills==0 and b.target==b.boss_y)
 # Pickups never depend on the horde.
 b=Battle.new(0,true)
 b.lane=0
 assert(b.has_target())
 for pilot in 2:
  var before:=run(pilot,0)
  var after:=run(pilot,Battle.ENGAGE_Y)
  assert(before.won and after.won)
  assert(before.spawned==after.spawned)
  assert(after.low>60 and after.median>150 and after.median>8*before.median)
  print("Pilot ",pilot," median horde ",before.median," to ",after.median)
 print("Passed hold fire, range edge, boss, pickup and horde density checks.")
 quit()
