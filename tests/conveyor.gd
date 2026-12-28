extends SceneTree
const Battle=preload("res://src/battle.gd")
const Belt=Battle.Conveyor

func _init():
 var b=Battle.new(0,true)
 var belt=b.belt
 var effects:={}
 var durability:={}
 for lane in [0,2]:
  for item in belt.tracks[lane]:
   effects[item.effect]=true
   durability[item.hp]=true
 assert(effects.size()==20 and durability.size()==20)
 var pad=belt.focus[0]
 var drum=belt.focus[2]
 b.lane=0
 b.shoot()
 b.lane=2
 b.shoot()
 assert(pad.hp==2 and drum.hp==31)
 belt.advance(1,0)
 assert(belt.focus[0]==pad and belt.focus[2]==drum)
 belt.advance(2.3,0)
 assert(pad.y>600 and belt.focus[0]!=pad and belt.focus[2]!=drum)
 for lane in [0,2]:
  assert(belt.focus[lane].hp==belt.focus[lane].maximum)
 assert(pad.hp==2 and drum.hp==31)
 belt.advance(13,0)
 assert(pad.hp==3 and drum.hp==32 and pad.y<240)
 for pilot in 2:
  for lane in [0,2]:
   for i in Belt.ROWS:
    var run=Battle.new(pilot,true)
    var item=run.belt.tracks[lane][i]
    run.belt.focus[lane]=item
    run.recruits=22
    run.health=3
    run.lane=lane
    item.hp=1
    run.shoot()
    assert(run.belt.last_hit==item and item.hp==0 and run.belt.focus[lane]!=item)
    assert(run.recruits==item.total(22))
    assert(run.health==(4 if item.effect==Belt.HEAL else 3))
    assert(run.charge==(.25 if item.effect==Belt.POWER else 0.0))
    assert(run.belt.focus[lane].hp==run.belt.focus[lane].maximum)
 var exhausted=Battle.new(0,true)
 exhausted.lane=0
 exhausted.recruits=150
 for i in 4: exhausted.shoot()
 assert(exhausted.aim_lane()==1)
 exhausted.belt.advance(2,exhausted.recruits)
 assert(exhausted.aim_lane()==0)
 print("Verified 20 unique pickups, independent damage, missed items, payouts, wrap and empty lane.")
 quit()
