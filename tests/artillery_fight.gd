extends "res://tests/waves.gd"
# The first boss with the new set switched on, the way the test
# menu's "All three" plays it: it has to end, and dodging has to win.
func _init():
 var all:={}
 for level in 3:
  for pilot in 2:
   var b:=Battle.new(pilot,true)
   b.set_level(level)
   b.preview=true
   # Straight to the boss with a usual squad, like the test menu does.
   b.recruits=140
   b.boss_at=1.5+level*.7+pilot*.3
   b.obstacle_stage=0
   var f:=preload("res://src/formation.gd").new()
   var moves:={}
   var known:=0.0
   var serial:=-1
   while b.result=="" and b.stage==0 and b.time<240:
    var bossy:bool=b.boss>0
    if not bossy:
     # Only the boss is on trial here.
     b.health=5
     b.wounds=0
     b.lane=1 if b.seconds_to_line()<2.4 or b.time>=b.boss_at-1 else 2
     b.stand_x=INF
    else:
     b.lane=1
     if not is_finite(b.stand_x): b.stand_x=270
     f.goal=b.stand_x
     f.goal_row=f.row
     var here:=Vector2(b.stand(),b.stand_y)
     if b.special_on and b.special.serial>0:
      if b.special.serial!=serial:
       serial=b.special.serial
       known=b.time
       moves[b.special.kind]=true
       all[b.special.kind]=true
      if b.time-known>.6 and b.special.covers(here,b):
       var to:Vector2=b.special.refuge(here)
       f.goal=to.x
       f.goal_row=to.y
     elif b.strike_left>0 and b.strike_time-b.strike_left>.6 and b.struck(): f.goal=b.mark_x+(120 if b.mark_x<270 else -120)
     f.step(1.0/60,b.nearest_row())
     b.stand_x=f.run(b.stand_x,1.0/60)
     b.stand_y=f.row
    b.tick(1.0/60)
   print("level ",level," pilot ",pilot," stage ",b.stage," result '",b.result,"' t ",snappedf(b.time,.1)," squad ",b.recruits," hp ",b.health," moves ",moves.keys())
   assert(b.stage==1)
 # The twin beams between them, and each of the three big ones.
 all.erase("")
 assert(all.size()==4 and all.has("twins"))
 print("Passed the first boss with the whole long-range set.")
 quit()
