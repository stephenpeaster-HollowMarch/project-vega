extends SceneTree

# The calm before a run: no enemies until she is armed and has had time to
# take a power-up or two.
const Battle=preload("res://src/battle.gd")
func _initialize():
 for level in 3:
  # Armed from the start, taking two power-ups from the left belt.
  var b:=Battle.new(level%2,true)
  b.set_level(level)
  b.open_run(false)
  b.lane=0
  b.stand_x=82
  var most:=0
  while b.opening!=b.Opening.NONE:
   assert(b.threats.is_empty() and b.foes.active.is_empty() and b.health==5)
   b.tick(1.0/60)
   most+=1
   assert(most<60*30)
  assert(b.taken>=1 and b.recruits>0)
  assert(b.prologue<=b.LONGEST+.1)
  print("level ",level," calm for ",snappedf(b.prologue,.1)," s, ",b.taken," taken, squad ",b.recruits)
  # The enemies then keep their old timetable, counted from that moment.
  var from:=b.time
  while b.threats.is_empty(): b.tick(1.0/60)
  assert(b.time-from<1.0)
  assert(absf(b.boss_at-b.prologue-b.BOSS_AT)<.001)
 # Unarmed, nothing happens until she stands on her weapon: no shots, no enemies.
 var bare:=Battle.new(0,true)
 bare.open_run(true)
 bare.stand_x=270
 bare.stand_y=780
 for i in 60*40:
  bare.lane=0 if i%200<100 else 1
  bare.tick(1.0/60)
 assert(bare.bare() and bare.threats.is_empty() and bare.taken==0 and bare.charge==0)
 bare.stand_x=bare.WEAPON_SPOT.x-20
 bare.stand_y=650
 bare.tick(1.0/60)
 assert(not bare.bare() and bare.armed_at>0)
 for i in 60*30: bare.tick(1.0/60)
 assert(bare.opening==bare.Opening.NONE and bare.kills+bare.alive()>0)
 # She walks in, poses and says her line: nobody can take the weapon before that,
 # and the belts are empty until she has it. Then things ride in from far away.
 var walk:=Battle.new(0,true)
 walk.walks_in=true
 walk.open_run(true)
 walk.stand_x=walk.WEAPON_SPOT.x
 walk.stand_y=walk.WEAPON_SPOT.y
 while walk.entering():
  assert(walk.bare())
  walk.tick(1.0/60)
  for lane in [0,2]: for item in walk.belt.tracks[lane]: assert(item.hp==0)
 assert(absf(walk.prologue-walk.WALK_IN-walk.POSE_TIME)<.05)
 walk.tick(1.0/60)
 assert(not walk.bare() and walk.armed_at>0)
 var first:=-1.0
 while first<0 and walk.time-walk.armed_at<12:
  walk.tick(1.0/60)
  for lane in [0,2]:
   for item in walk.belt.tracks[lane]:
    if item.hp>0 and item.y>215 and first<0: first=walk.time-walk.armed_at
 print("the first power-up reaches the open road ",snappedf(first,.1)," s after she has her weapon")
 assert(first>.4 and first<5)
 # When a boss falls the road and the belts are empty until the next wave.
 var after:=Battle.new(0,true)
 after.lane=1
 after.stand_x=270
 while after.time<20:
  after.health=5
  after.recruits=60
  after.tick(1.0/60)
  assert(after.result=="")
 after.recruits=100
 after.advance_stage()
 after.tick(1.0/60)
 while after.time<after.stage_from-after.REFILL-.1:
  assert(after.threats.is_empty() and after.foes.active.is_empty())
  for lane in [0,2]:
   assert(after.belt.focus[lane]==null)
   for item in after.belt.tracks[lane]: assert(item.hp==0)
  after.tick(1.0/60)
 while after.time<after.stage_from+3:
  after.health=5
  after.tick(1.0/60)
 assert(after.belt.focus[0]!=null and after.alive()>0)
 # Easy: no traps in the first wave, few later, and fewer killers.
 var seen_traps:=[[0,0],[0,0]]
 var killers:=[[0,0],[0,0]]
 for level in 2:
  var run:=Battle.new(0,true)
  run.set_level(level)
  for act in 2:
   if act==1: run.advance_stage()
   var laps:={}
   var ids:={}
   var until:=run.boss_at-4.0
   while run.time<until:
    run.health=5
    run.recruits=300
    run.lane=1
    run.stand_x=270
    run.tick(1.0/60)
    for lane in [0,2]:
     for i in 10:
      var item=run.belt.tracks[lane][i]
      if item.trap and item.hp>0: laps[[lane,i,item.lap]]=true
    for foe in run.foes.active: ids[foe.id]=true
   seen_traps[level][act]=laps.size()
   killers[level][act]=ids.size()
 print("traps easy, medium ",seen_traps,", killers ",killers)
 assert(seen_traps[0][0]==0 and seen_traps[0][1]<=seen_traps[1][1]*.5)
 assert(killers[0][0]<killers[1][0] and killers[0][1]<=killers[1][1]*.75)
 print("Passed the calm before a run")
 quit()
