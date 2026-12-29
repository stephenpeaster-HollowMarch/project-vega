extends SceneTree
const Battle=preload("res://src/battle.gd")
const Cycle=preload("res://src/attack_cycle.gd")
const Formation=preload("res://src/formation.gd")

func route(stage:int,seed_value:int,blocked:bool,escape:bool,inputs:Array=[])->Array:
 var b=Battle.new(0,true)
 b.stage=stage
 b.boss=1
 b.boss_max=100
 if blocked: b.threats.append(Battle.LINE-1)
 var cycle=Cycle.for_wave(Cycle.VERSION,stage,seed_value)
 var f=Formation.new()
 b.stand_x=Formation.MIN_X if seed_value%2 else Formation.MAX_X
 f.row=maxf(Formation.ROW_TOP,b.nearest_row())
 b.stand_y=f.row
 var path:=[]
 var outcomes:=[]
 var hits:=[]
 for tick in 1100:
  if inputs:
   b.stand_x=inputs[tick].x
   b.stand_y=inputs[tick].y
  elif cycle.serial>0:
   f.goal=b.stand_x
   f.goal_row=f.row
   if cycle.phase!=Cycle.Phase.RECOVERY:
    match cycle.kind:
     "dive":
      var r:Rect2=cycle.zones[0].rect
      if escape: f.goal=Formation.MIN_X if r.position.x>Formation.MIN_X else Formation.MAX_X
     "scythe","magnet": f.goal_row=Formation.ROW_LOW if escape else Formation.ROW_TOP
     "acid","drones": f.goal=Formation.MIN_X if escape else 270.0
     "roll","saws": f.goal=cycle.gap_x if escape else Formation.MIN_X
     "furnace": f.goal=cycle.gap_x if escape else 270.0
   f.row=cycle.pull_row(f.row,b.nearest_row())
   f.step(1.0/60,b.nearest_row())
   b.stand_x=f.run(b.stand_x,1.0/60)
   b.stand_y=f.row
  path.append(Vector2(b.stand_x,b.stand_y))
  assert(b.stand_y>=b.nearest_row())
  var hit=cycle.step(b)
  if cycle.serial==5: break
  if hit: hits.append(cycle.kind)
  outcomes.append([cycle.kind,cycle.phase,cycle.zones.duplicate(true),hit])
 assert(cycle.serial==5)
 if escape: assert(hits.is_empty(),str(hits))
 elif not blocked: assert(hits.size()==4,str(hits))
 return [path,outcomes]

func _init():
 assert(Cycle.for_wave(0,0,1)==null and Cycle.for_wave(2,0,1)==null)
 for stage in [1,2]:
  for seed_value in 8:
   for blocked in [false,true]:
    for escape in [false,true]:
     var run=route(stage,seed_value,blocked,escape)
     assert(run==route(stage,seed_value,blocked,escape,run[0]))
 var b=Battle.new()
 var drones=Cycle.new(1,[Cycle.QUEEN[3]])
 drones.step(b)
 assert(not drones.intercept(76))
 for x in [146,270,394]: assert(drones.intercept(x))
 for tick in 120: assert(not drones.step(b))
 var magnet=Cycle.new(1,[Cycle.THRESHER[2]])
 for tick in 80: magnet.step(b)
 assert(magnet.pull_row(790,743)==787 and magnet.pull_row(743,743)==743)
 print("64 Queen and Thresher routes replayed, with horde limits, interceptions and magnet pull.")
 quit()
