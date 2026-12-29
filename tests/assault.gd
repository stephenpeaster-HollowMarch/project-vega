extends SceneTree
const Battle=preload("res://src/battle.gd")

# Scripted players, not people. They guard the order of outcomes, so a tuning
# change that makes the run trivial again fails here.
func run(pilot:int,delay:float,retreat:float,want:int,skilled:bool)->Dictionary:
 var b=Battle.new(pilot,true)
 b.stages=1
 b.set_fierce(false)
 var last:=-delay*.5
 var strikes:=0
 var before:=0
 var worst:=1.0
 while b.result=="" and b.time<200:
  if b.time-last>=delay:
   last=b.time
   b.lane=1 if b.time>=71 or b.seconds_to_line()<retreat else (0 if b.recruits<want else 2)
   if b.recruits==256 and b.time<70: b.lane=b.rail_lane if skilled and b.rail_lane>=0 else 1
  if skilled and b.charge>=1 and (b.strike_left>0 or (b.boss<=0 and b.seconds_to_line()<1.3)): b.activate()
  before=b.recruits
  b.tick(1.0/60)
  if b.last_strike==b.time:
   strikes+=1
   if before>0: worst=minf(worst,float(b.recruits)/before)
 return {"won":b.result=="Bridge secured","time":b.time,"strikes":strikes,"left":worst,"squad":b.recruits}

func _init():
 var old=Battle.new()
 assert(not old.assault and old.boss_max==Battle.BOSS_HP and old.toughness()==1)
 # Tougher raiders absorb more of each volley. One always falls.
 var b=Battle.new(0,true)
 b.set_fierce(false)
 b.recruits=100
 b.time=50
 for i in 200: b.threats.append(500.0)
 b.shoot()
 assert(b.kills==floori(b.shot_damage()/2.0))
 b.recruits=0
 b.shoot()
 assert(b.kills==floori(29/2.0)+1)
 # Untouched rewards follow the squad. The first hit locks the price.
 var belt=Battle.new(0,true).belt
 var item=belt.tracks[2][3]
 belt.advance(0,0)
 var cheap:int=item.maximum
 belt.advance(.1,120)
 assert(item.maximum>8*cheap and item.hp==item.maximum)
 item.hp-=1
 var locked:int=item.maximum
 belt.advance(.2,200)
 assert(item.maximum==locked and item.hp==locked-1)
 var beginner:=run(0,3,1,20,false)
 var strong:=run(0,.8,1.9,8,true)
 print("Beginner ",beginner)
 print("Strong ",strong)
 assert(not beginner.won and beginner.time<=100.5)
 assert(strong.won and strong.strikes>=1 and strong.left<=.71 and strong.squad<200)
 print("Passed toughness, reward pricing, boss strike and difficulty order checks.")
 quit()
