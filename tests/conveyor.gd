extends SceneTree
# Base prices and pacing. tests/assault.gd covers the squad-scaled rules.
const Battle=preload("res://src/battle.gd")
const Belt=Battle.Conveyor

func _init():
 var b=Battle.new(0,true)
 b.set_assault(false)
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
    run.set_assault(false)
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
 # A tapped item is shot first, through whatever stands nearer, until it is
 # gone or out of reach. Then the nearest one takes over again.
 var picky=Battle.new(0,true)
 picky.set_assault(false)
 var nearest
 var other:=-1
 var clock:=0.0
 for turn in 60:
  clock=turn*.25
  picky.belt.advance(clock,0)
  nearest=picky.belt.focus[2]
  for i in Belt.ROWS:
   var item=picky.belt.tracks[2][i]
   if item!=nearest and item.hp>0 and not item.trap and not item.blocked and item.y>=245 and item.y<500: other=i
  if nearest and other>=0: break
 assert(other>=0)
 var wanted=picky.belt.tracks[2][other]
 picky.mark(Battle.PICK+Battle.PICK_ROW+other)
 assert(picky.belt.focus[2]==wanted and picky.belt.still_chosen())
 picky.belt.advance(clock+.2,0)
 assert(picky.belt.focus[2]==wanted)
 picky.lane=2
 wanted.hp=1
 picky.shoot()
 assert(wanted.hp==0 and not picky.belt.still_chosen() and picky.belt.focus[2]!=wanted)
 # Nobody can ask for a trap.
 var bomb=picky.belt.tracks[0][3]
 bomb.trap=true
 picky.mark(Battle.PICK+3)
 assert(not picky.belt.still_chosen())
 var exhausted=Battle.new(0,true)
 exhausted.set_assault(false)
 exhausted.lane=0
 exhausted.recruits=150
 for i in 4: exhausted.shoot()
 assert(exhausted.aim_lane()==1)
 exhausted.belt.advance(2,exhausted.recruits)
 assert(exhausted.aim_lane()==0)
 for pilot in 2:
  for effect in [Belt.DOUBLE,Belt.HEAL,Belt.POWER]:
   var run=Battle.new(pilot,true)
   run.set_assault(false)
   run.lane=2
   run.charge=1
   var slot=Belt.DRUMS.find(effect)
   var special=run.belt.tracks[2][slot]
   run.time=(450-Belt.START+Belt.PITCH*(Belt.ROWS-slot))/Belt.SPEED
   run.belt.advance(run.time,0)
   run.belt.focus[2]=special
   run.sync_targets()
   assert(run.aim_lane()==2 and run.belt.focus[2]!=special)
   for item in run.belt.tracks[2]:
    if item!=special: item.hp=0
   special.hp=7
   run.belt.focus[2]=special
   # Check targeting alone. A held shot would hit as soon as it unblocks.
   run.volley=1
   run.tick(1.0/60)
   assert(run.aim_lane()==1 and special.blocked and special.hp==7)
   match effect:
    Belt.DOUBLE: run.recruits=1
    Belt.HEAL: run.health=4
    Belt.POWER: run.activate()
   run.tick(1.0/60)
   assert(run.aim_lane()==2 and not special.blocked and special.hp==7)
   if effect==Belt.POWER:
    run.charge=.88
    run.sync_targets()
    assert(special.caption()=="+12% SKILL")
    special.hp=1
    run.shoot()
    assert(run.charge==1 and run.bonus=="+12% SKILL")
 var old=Battle.new(0,true,false)
 old.set_assault(false)
 old.belt.advance(5.1,0)
 old.sync_targets()
 assert(old.belt.focus[2].effect==Belt.DOUBLE)
 print("Verified 20 unique pickups, independent damage, missed items, payouts, wrap and empty lane.")
 quit()
