extends SceneTree
const Battle=preload("res://src/battle.gd")

func _init():
 # A reinforcement and a broken pad can land on the same simulation tick.
 var combo:=Battle.new(0,true)
 combo.hazards=true
 combo.powers.owned[Battle.Powers.REINFORCE]=1
 combo.powers.join_in=0
 combo.fired_lane=0
 combo.tick_powers(1.0/60)
 combo.hit_pickup(99999)
 assert(combo.recruits>1 and combo.gained==combo.recruits)
 var slams=preload("res://src/slams.gd").new()
 slams.tick(combo)
 assert(slams.gain.amount==combo.recruits)
 # A full squad turns soldier pickups into score. They never add soldiers.
 var b:=Battle.new(0,true)
 b.recruits=256
 b.tick(1.0/60)
 assert(b.belt.maxed)
 var gems:=0
 for lane in [0,2]:
  for item in b.belt.tracks[lane]:
   assert(item.gem==(item.effect>0 or item.effect==b.belt.DOUBLE))
   if item.gem: gems+=1
 assert(gems>14)
 # Better gems pay more, take more hits, and all five kinds ride the belts.
 var armor:={}
 for lane in [0,2]:
  for item in b.belt.tracks[lane]:
   if item.gem and item.hp==item.maximum: armor[item.tier()]=item.maximum
 assert(armor.size()==5)
 for k in 4: assert(armor[k]<armor[k+1] and b.belt.GEM_POINTS[k]<b.belt.GEM_POINTS[k+1])
 b.lane=0
 var before:=b.score()
 var paid:=0
 for i in 60*8:
  b.health=5
  b.recruits=256
  b.wave=-1e6
  b.tick(1.0/60)
  paid+=b.scored
  assert(b.gained==0)
 assert(paid>0 and b.score()==before+paid+(b.kills-0)*Battle.KILL_POINTS)
 # Losing soldiers brings the soldier pickups back.
 b.recruits=200
 b.tick(1.0/60)
 for lane in [0,2]:
  for item in b.belt.tracks[lane]: assert(not item.gem)
 # Each wave gets its own grade, and points are banked once.
 var total:=b.score()
 b.time=Battle.BOSS_AT+20
 b.advance_stage()
 assert(b.ranks.size()==1 and b.stage==1 and b.live_score()==0)
 assert(b.score()==b.wave_score and b.wave_score>total)
 assert(Battle.rank_for(Battle.PAR[1],1)==0 and Battle.rank_for(int(Battle.PAR[1]*.86),1)==1 and Battle.rank_for(100,2)==3)
 # The reticle takes the raider under it before the front row.
 var aim:=Battle.new(0,true)
 aim.recruits=0
 aim.set_manual(true)
 aim.stand_x=270
 aim.goal_x=270
 aim.aim_row=470
 aim.wave=-1e6
 aim.threats.clear()
 aim.head=0
 for i in 40: aim.threats.append(600.0-i*6)
 for i in 30:
  aim.tick(1.0/60)
  if aim.impact_count>0: break
 assert(aim.impact_count>0 and absf(aim.impact_y[0]-aim.aim_row)<=Battle.RETICLE_REACH+4)
 print("Passed score lanes, wave grades and reticle checks.")
 quit()
