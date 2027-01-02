extends SceneTree
const Battle=preload("res://src/battle.gd")

func to_second_stage(level:=1)->Battle:
 var b:Battle=Battle.new(0,true)
 b.set_fierce(false)
 b.set_level(level)
 b.recruits=120
 b.health=2
 b.time=Battle.BOSS_AT+5
 b.boss=1
 b.charge=.4
 for i in 30: b.threats.append(300.0)
 b.volley=0
 b.tick(1.0/60)
 return b

# Scripted player: reacts late, avoids barrels, steps out from under shells
# and dives when dodging, and takes the gate it prefers.
# Balance runs can hand out one power every time, to compare them.
var forced:=-1
func fight(level:int,delay:float,dodges:bool,pilot:=0,gate:=1,manual:=false)->Dictionary:
 var b:=Battle.new(pilot,true)
 b.set_level(level)
 b.set_manual(manual)
 var last:=-delay*.5
 var hits:=0
 var dodged:=0
 var entry:=0
 var killed:=[0,0,0]
 var wounds:=0
 var third:=0
 var at:=270.0
 var clean:=0
 var clipped:=0
 var crushed:=0
 var scores:=[]
 var aside:=false
 var read:=-1
 var read_at:=0.0
 var chase:=INF
 while b.result=="" and b.time<480:
  var bossy:bool=b.boss>0 or b.time>=b.boss_at-1
  if b.time-last>=delay:
   last=b.time
   b.lane=1 if bossy or b.seconds_to_line()<1.9 or b.time<b.stage_from else (0 if b.recruits<8 else 2)
   # Score only while the horde is thin.
   if b.recruits>=b.cap() and not bossy: b.lane=int(b.time/2)%2*2 if b.seconds_to_line()>=2.4 and b.alive()<150 else 1
   if forced>=0 and not b.powers.offers.is_empty(): b.powers.offers=PackedInt32Array([forced,forced,forced])
   if not b.powers.offers.is_empty(): b.lane=gate
   if dodges:
    if b.lane!=1 and b.belt.focus[b.lane] and b.belt.focus[b.lane].trap: b.lane=1
    if b.foes.active.any(func(foe): return foe.kind==1 and foe.y>330): b.lane=1
    for shell in b.foes.shells:
     if b.time-shell.fired>delay and absf(b.stand()-shell.x)<95: b.lane=0 if b.lane==1 else 1
  if dodges and b.stage==0 and b.strike_left>0 and b.strike_time-b.strike_left>delay and b.struck():
   # Two steps aside is enough, and the center lane keeps firing.
   b.stand_x=b.mark_x+(120 if b.mark_x<270 else -120)
  if dodges and b.stage==1 and b.strike_left>0 and b.strike_time-b.strike_left>delay and b.lane==b.strike_lane:
   b.lane=0 if b.strike_lane!=0 else 1
   last=b.time
  if manual and b.lane==1:
   # Sweep the laser across the road, or hold it on a squad killer.
   b.stand_x=270+110*sin(b.time*2.1)
   for foe in b.foes.active: b.stand_x=270+(foe.x-270)/72*132
  elif not (b.stage==0 and b.boss>0 and dodges): b.stand_x=INF
  if b.stage==2 and not (dodges and b.boss>0 and b.special_on):
   # Runs at the commander's real speed toward the gap, after a late start.
   var goal:float=[74.0,270.0,466.0][b.lane]
   if dodges and b.boss>0 and b.strike_left>0 and b.strike_time-b.strike_left>delay: goal=b.gap_x
   at=move_toward(at,goal,560.0/60)
   b.stand_x=at
   if b.boss>0: b.lane=0 if at<138 else 2 if at>402 else 1
  # A runner only falls to someone on its lane: go there, a moment late.
  if dodges and not bossy and not manual and b.powers.offers.is_empty():
   var rush=null
   for foe in b.foes.active:
    if foe.kind==1 and b.time-foe.born>delay+.6 and foe.y<600 and (rush==null or foe.y>rush.y): rush=foe
   if rush:
    if b.marked!=rush.id: b.mark(b.foes.active.find(rush))
    if chase==INF: chase=b.stand()
    chase=move_toward(chase,b.Foes.lane_at(rush.x),560.0/60)
    b.stand_x=chase
    b.lane=0 if chase<138 else 2 if chase>402 else 1
   elif chase!=INF:
    chase=INF
    if b.stage!=2: b.stand_x=INF
  if b.charge>=1 and (b.strike_left>0 or (b.boss<=0 and b.seconds_to_line()<1.3)): b.activate()
  if b.powers.strikes>0 and (b.boss>0 or b.threats.size()-b.head>90): b.orbital()
  if dodges and b.marked<0 and b.marked_foe()==null and b.seconds_to_line()>2.2:
   for k in b.foes.active.size():
    if b.hangs_back(b.foes.active[k]) and b.foes.active[k].y>=200: b.mark(k)
  if dodges and b.obstacle_ahead() and b.time-b.obstacle.born>delay:
   # Runs for the marked way at the commander's real speed.
   if not aside: at=b.stand()
   aside=true
   at=move_toward(at,clampf(b.obstacle.way(b.time,b.depth(b.stand_y)),76,464),560.0/60)
   b.stand_x=at
  elif aside and not b.special_on:
   aside=false
   b.stand_x=INF
  if dodges and b.boss>0 and b.special_on:
   if b.special.serial!=read: 
    read=b.special.serial
    read_at=b.time
   if b.special.serial>0 and b.time-read_at>delay*.5:
    var here:=Vector2(b.stand(),b.stand_y)
    var way:Vector2=b.special.refuge(here) if b.special.covers(here,b) else here
    if not aside: at=here.x
    aside=true
    b.lane=1
    at=move_toward(at,way.x,560.0/60)
    b.stand_x=at
    b.stand_y=move_toward(b.stand_y,maxf(way.y,b.nearest_row()),330.0/60)
  else: b.stand_y=move_toward(b.stand_y,731.0,330.0/60)
  b.stand_y=b.pulled(b.stand_y)
  var act:=b.stage
  b.tick(1.0/60)
  if b.boss>0: killed[act]+=b.casualties
  wounds+=b.wounds
  if b.ranks.size()>scores.size(): scores.append([b.wave_score,Battle.GRADES[b.ranks[-1]]])
  if b.boss>0 and b.stage==1 and entry==0: entry=b.recruits
  if b.boss>0 and b.stage==2 and third==0: third=b.recruits
  if b.stage==2 and b.last_strike==b.time:
   if b.last_dodge!=b.time: crushed+=1
   elif b.last_loss: clipped+=1
   else: clean+=1
  if b.stage==1 and b.last_strike==b.time:
   if b.last_dodge==b.time: dodged+=1
   else: hits+=1
 return {"won":b.result=="Bridge secured","stage":b.stage,"time":snappedf(b.time,.1),"hits":hits,"dodged":dodged,"killed":killed,"wounds":wounds,"hp":b.health,"entry":entry,"third":third,"drums":[clean,clipped,crushed],"squad":b.recruits,"picked":b.picked,"scores":scores}

func _init():
 # Single-wave recordings predate the Nyx boss damage bonus.
 for count in [1,2]:
  var nyx_run:=Battle.new(Battle.Hero.NYX,true)
  nyx_run.stages=count
  nyx_run.recruits=40
  nyx_run.boss=1000
  var base:=nyx_run.shot_damage()
  nyx_run.shoot()
  assert(nyx_run.boss_damage==(base if count==1 else roundi(base*Battle.RAILGUN)))
  nyx_run.health=3+count
  nyx_run.advance_stage()
  assert(nyx_run.health==5 and nyx_run.healed==2-count and nyx_run.carried==40)
 # Survivors, charge and identities carry over. The fallen wave is counted.
 var b:Battle=to_second_stage()
 assert(b.stage==1 and b.result=="" and b.recruits==120 and b.health==4 and b.charge>.39)
 assert(b.kills==30 and b.alive()==0 and b.boss==0 and b.boss_max==Battle.QUEEN_HP)
 var quiet:=b.stage_from
 assert(b.powers.offers.size()==3 and quiet-b.time>6)
 while b.time<quiet-.05: b.tick(1.0/60)
 assert(b.powers.offers.is_empty() and b.powers.count(b.picked)==1)
 assert(b.threats.size()==b.head)
 while b.time<quiet+2: b.tick(1.0/60)
 assert(b.threats.size()>b.head)
 # She marks the lane held when the timer starts. Leaving it saves health.
 b.head=b.threats.size()
 b.time=b.boss_at
 b.tick(1.0/60)
 assert(b.boss>0)
 b.boss=INF
 b.lane=1
 b.boss_y=Battle.LINE
 b.recruits=100
 b.tick(1.0/60)
 assert(b.strike_left>0 and b.strike_lane==1)
 var health:=b.health
 b.lane=2
 while b.last_strike<b.boss_at: b.tick(1.0/60)
 assert(b.health==health and b.last_dodge==b.last_strike and b.dive_lane==1 and b.strike_lane==2)
 var before:=0
 var hit_at:=b.last_strike
 while b.last_strike==hit_at:
  before=b.recruits
  b.tick(1.0/60)
 # Pickups may heal or recruit meanwhile, so read the strike itself.
 assert(b.wounds==1 and b.casualties>=floori(before*.33))
 # The third wave: no squad killers or barrels, a second gate, then the drum.
 b.boss=1
 b.strike_left=0
 b.volley=0
 b.recruits=100
 b.lane=1
 while b.stage==1: b.tick(1.0/60)
 assert(b.stage==2 and b.boss_max==Battle.THRESHER_HP and b.powers.offers.size()==3)
 while b.time<b.boss_at-.1:
  b.threats.clear()
  b.head=0
  b.gone.clear()
  b.tick(1.0/60)
  assert(b.foes.active.is_empty() and b.foes.shells.is_empty())
  for side in [0,2]:
   for item in b.belt.tracks[side]: assert(not item.trap or item.lap<=floori((354-145+110*10+b.stage_from*62)/1100.0))
 var owned:=0
 for n in b.powers.owned: owned+=n
 assert(owned==2)
 b.time=b.boss_at
 b.threats.clear()
 b.head=0
 b.powers=Battle.Powers.new()
 b.stand_x=270
 b.tick(1.0/60)
 b.boss=INF
 b.boss_y=Battle.LINE
 b.tick(1.0/60)
 for trial in 24:
  assert(absf(b.gap_x-b.stand())>70 and absf(b.gap_x-b.stand())<280)
  b.recruits=100
  b.health=5
  var offset:float=[0.0,60.0,120.0][trial%3]
  b.stand_x=b.gap_x+(offset if b.gap_x<270 else -offset)
  hit_at=b.last_strike
  while b.last_strike==hit_at:
   b.recruits=100
   b.tick(1.0/60)
  match trial%3:
   0: assert(b.last_loss==0 and b.wounds==0)
   1: assert(b.last_loss==13 and b.wounds==0)
   2: assert(b.last_loss==34 and b.wounds==1)
 # Difficulty scales the same rules in order.
 var spawned:=[]
 var bosses:=[]
 for level in 3:
  var run:Battle=Battle.new(0,true)
  run.set_level(level)
  bosses.append(run.boss_max)
  while run.time<20 and run.result=="": run.tick(1.0/60)
  spawned.append(run.kills+run.passed+run.threats.size()-run.head)
 assert(bosses[0]<bosses[1] and bosses[1]<=bosses[2])
 assert(spawned[0]<spawned[1])
 var ready:=fight(1,.8,true)
 var stubborn:=fight(1,.8,false)
 var easy:=fight(0,.8,true)
 var hard:=fight(2,.55,true)
 var nyx:=fight(2,.35,true,1)
 for row in [["medium dodge",ready],["medium still",stubborn],["easy dodge",easy],["hard dodge",hard],["hard Nyx",nyx]]: print(row)
 # Good play on Medium wins, yet every boss leaves a mark on the squad.
 # Runners now need her on their lane, so a slow hand takes a few hits.
 assert(ready.won and ready.wounds<=3 and ready.hp>=3)
 # The first boss teaches, the other two bite.
 for act in 3: assert(ready.killed[act]>=[15,60,60][act])
 assert(not stubborn.won and stubborn.wounds>=5)
 assert(easy.won and hard.won)
 # The same hand on the same road: Hard has to cost more than Medium, and Medium more than Easy (until January 2 nobody asked; Wren by reading, Relay 1334).
 var same:=fight(2,.8,true)
 var price:=[]
 for run in [easy,ready,same]: price.append(run.killed[0]+run.killed[1]+run.killed[2]+(0 if run.won else 1000))
 print("soldiers the bosses cost the same hand: easy %d, medium %d, hard %d"%price)
 assert(price[0]<price[1] and price[1]<price[2],"Hard is not harder: "+str(price))
 # Bosses open fire on arrival. Dodging saves her life, never the whole squad.
 for act in 3:
  for dodge in [false,true]:
   var f:Battle=Battle.new(0,true)
   for n in act: f.advance_stage()
   f.powers=Battle.Powers.new()
   f.foes=Battle.Foes.new()
   f.time=f.boss_at
   f.recruits=100
   f.stand_x=270
   f.volley=INF
   f.tick(1.0/60)
   assert(f.boss>0 and f.boss_y<200)
   if act==0:
    twin_beams(f,dodge)
    continue
   while f.strike_left<=0: f.tick(1.0/60)
   assert(f.time-f.boss_at<2 and f.boss_y<Battle.LINE-300)
   if act==2: f.stand_x=f.gap_x if dodge else f.gap_x+(130 if f.gap_x<270 else -130)
   elif dodge:
    f.stand_x=466
    f.lane=2
   f.recruits=100
   var life:=f.health
   var lost:=0
   var was:=f.last_strike
   while f.last_strike==was:
    f.volley=INF
    f.tick(1.0/60)
    lost=f.last_loss
   assert(f.health==life-(0 if dodge else 1))
   var share:float=Battle.FIERCE_MISS[act] if dodge else Battle.FIERCE_HIT[act]
   assert(absi(lost-roundi(100*share))<=5 and lost>=Battle.FIERCE_LEAST,"act %d dodge %s lost %d"%[act,dodge,lost])
 print("Passed carry-over, rest, lane marking, dodge and difficulty checks.")
 quit()

# The first boss opens with a beam from each arm. Standing still costs a life
# and part of the squad, stepping out of their way only the small share.
func twin_beams(f:Battle,dodge:bool):
 while not f.special_on: f.tick(1.0/60)
 while f.special.phase!=f.special.Phase.WARNING: f.tick(1.0/60)
 assert(f.special.kind=="twins" and f.special.zones.size()==2 and f.time-f.boss_at<2)
 assert(f.special.ticks_left>=84 and f.strike_left<=0)
 f.recruits=100
 var life:=f.health
 var lost:=0
 var gap:=INF
 while f.special_on:
  f.volley=INF
  var here:=Vector2(f.stand(),f.stand_y)
  if dodge and f.special.covers(here,f):
   var way:Vector2=f.special.refuge(here)
   f.stand_x=move_toward(here.x,way.x,560.0/60)
   f.stand_y=move_toward(here.y,way.y,330.0/60)
  f.tick(1.0/60)
  lost+=f.casualties
  if f.special_on and f.special.zones.size()==2: gap=minf(gap,f.special.zones[0].center.distance_to(f.special.zones[1].center))
 assert(f.health==life-(0 if dodge else 1))
 var share:float=Battle.SPECIAL_MISS[0] if dodge else Battle.FIERCE_HIT[0]
 assert(absi(lost-roundi(100*share))<=5 and lost>=Battle.FIERCE_LEAST)
 # The two never close in on the same spot.
 assert(gap>40)
