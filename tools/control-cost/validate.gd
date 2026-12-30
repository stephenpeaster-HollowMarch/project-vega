extends SceneTree
const Pilot=preload("res://src/pilot.gd")
const Battle=preload("res://src/battle.gd")
const Formation=preload("res://src/formation.gd")
func _init():
 for level in [0,1]:
  var b=Battle.new(0,true)
  b.set_level(level)
  for key in ["second_wind","hive","yard","shop","guns","drops","fair","bites","swift","payout","brews","wears"]: b.set(key,true)
  var x:=270.0
  var formation=Formation.new()
  b.open_run(true)
  formation.row=Formation.ROW_LOW
  formation.goal_row=Formation.ROW_LOW
  var dt:=1./60
  while b.result=="" and b.time<480:
   formation.goal_row=b.WEAPON_SPOT.y if b.bare() else Formation.HOME
   formation.goal=Pilot.choose(b,x)
   b.lane=0 if formation.goal<138 else 2 if formation.goal>402 else 1
   b.goal_x=formation.goal
   if b.charge>=1 and (b.strike_left>0 or b.seconds_to_line()<1.3): b.activate()
   if b.powers.strikes>0 and (b.boss>0 or b.alive()>90): b.orbital()
   b.stand_x=x
   b.stand_y=formation.row
   b.tick(dt)
   x=formation.run(x,dt)
   formation.step(dt,b.nearest_row())
   formation.row=b.pulled(formation.row)
   if roundi(b.time*60)%600==0: print([level,roundi(b.time),b.stage,b.alive(),b.recruits])
  print([level,b.result,b.stage,b.time,b.health,b.recruits])
 quit()
