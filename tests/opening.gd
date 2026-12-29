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
 bare.stand_y=650
 bare.tick(1.0/60)
 assert(not bare.bare() and bare.armed_at>0)
 for i in 60*30: bare.tick(1.0/60)
 assert(bare.opening==bare.Opening.NONE and bare.kills+bare.alive()>0)
 print("Passed the calm before a run")
 quit()
