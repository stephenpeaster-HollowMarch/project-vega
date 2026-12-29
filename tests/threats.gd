extends SceneTree
const Battle=preload("res://src/battle.gd")
const Conveyor=preload("res://src/conveyor.gd")
const Foes=preload("res://src/foes.gd")
const Powers=preload("res://src/powers.gd")

func wave_two(squad:=100)->Battle:
 var b:Battle=Battle.new(0,true)
 b.recruits=squad
 b.time=Battle.BOSS_AT+4
 b.boss=1
 b.volley=0
 b.tick(1.0/60)
 assert(b.stage==1)
 while b.time<b.stage_from: b.tick(1.0/60)
 # Start without the power her gate happened to offer.
 b.powers=Powers.new()
 b.foes.next_walker=INF
 b.foes.next_runner=INF
 b.recruits=squad
 return b

func alone(b:Battle):
 b.first_id+=b.threats.size()-b.head
 b.threats.clear()
 b.gone.clear()
 b.head=0
 b.wave=-1e6

func _init():
 # The first wave starts calm, then a few squad killers join. No barrels.
 var calm:Battle=Battle.new(0,true)
 var killers:=0
 while calm.time<60 and calm.result=="":
  calm.recruits=maxi(calm.recruits,40)
  calm.health=5
  calm.tick(1.0/60)
  if calm.time<Battle.EARLY_KILLERS: assert(calm.foes.active.is_empty() and calm.foes.shells.is_empty())
  killers=maxi(killers,calm.foes.count)
  for lane in [0,2]:
   for item in calm.belt.tracks[lane]: assert(not item.trap)
 assert(killers>=3 and killers<=9)
 # No soldiers ride in while a boss is up. Health and skill still do, and the
 # belts fill again after he falls.
 calm.time=Battle.BOSS_AT-Battle.BELT_CLEAR
 calm.boss=1e9
 var helpers:=0
 var aid:=0
 var seen:=0
 for i in 60*20:
  calm.health=5
  calm.recruits=60
  calm.strike_left=99
  calm.tick(1.0/60)
  if i<60*8: continue
  for lane in [0,2]:
   for item in calm.belt.tracks[lane]:
    if item.hp<=0 or item.y>560: continue
    if lane==0 or item.effect>0 or item.effect==Conveyor.DOUBLE: aid+=1
    else: helpers+=1
    seen+=1
 # A few soldiers still slip through on Medium, far fewer than usual.
 assert(helpers>0 and aid>0 and aid<calm.belt.tracks[0].size()*60*12*.6)
 assert(Battle.TUNING[0].aid<Battle.TUNING[1].aid and Battle.TUNING[1].aid<Battle.TUNING[2].aid)
 calm.belt.set_closed(false)
 for i in 60*6: calm.belt.advance(calm.time+i/60.0,60)
 assert(calm.belt.tracks[0].any(func(item): return item.hp>0))
 # A shell marks where she stood. Standing still costs allies, moving does not.
 for moves in [false,true]:
  var b:=wave_two()
  alone(b)
  b.foes.enlist(Foes.Kind.WALKER,b.time,999999)
  while b.foes.shells.is_empty(): b.tick(1.0/60)
  if moves: b.lane=2
  b.casualties=0
  var lost:=0
  while not b.foes.shells.is_empty():
   b.tick(1.0/60)
   lost+=b.casualties
   if b.foes.blasts.size()>0: break
  # Shrapnel always finds a few. Standing there costs far more, and a life.
  assert(lost>=4 and lost<=11 if moves else lost>=14)
  assert(b.health==(5 if moves else 4))
 # A runner that gets through hurts. One shot early takes raiders with it.
 var b:=wave_two()
 alone(b)
 b.foes.enlist(Foes.Kind.RUNNER,b.time,999999)
 var lost:=0
 while not b.foes.active.is_empty():
  b.tick(1.0/60)
  lost+=b.casualties
 assert(lost>=8)
 b=wave_two()
 alone(b)
 for i in 60: b.threats.append(400.0-i*.4)
 b.foes.enlist(Foes.Kind.RUNNER,b.time,1,450.0)
 # Off its lane nothing can stop it. On its lane it goes down at once.
 b.foes.active[0].y=360.0
 b.stand_x=Foes.lane_at(b.foes.active[0].x)+Foes.LINED_UP+8
 b.volley=0
 b.tick(1.0/60)
 assert(b.foes.active.size()==1)
 # Standing there is not enough either: he has to be tapped.
 b.stand_x=Foes.lane_at(b.foes.active[0].x)
 b.volley=0
 b.tick(1.0/60)
 assert(b.foes.active.size()==1)
 # Tapped from beside his lane he lives on, until she has run over.
 b.stand_x+=Foes.LINED_UP+8
 b.mark(0)
 b.volley=0
 b.tick(1.0/60)
 assert(b.marked==b.foes.active[0].id and b.foes.active.size()==1)
 b.stand_x=Foes.lane_at(b.foes.active[0].x)
 var before:=b.alive()
 b.volley=0
 b.tick(1.0/60)
 assert(b.foes.active.is_empty() and before-b.alive()>=5)
 # A runner cuts in while she shells a mortar: afterwards she goes back to it.
 b=wave_two()
 alone(b)
 b.foes.enlist(Foes.Kind.WALKER,b.time,999999)
 b.foes.active[0].y=240.0
 b.mark(0)
 var mortar:int=b.marked
 b.foes.enlist(Foes.Kind.RUNNER,b.time,1,300.0)
 b.stand_x=Foes.lane_at(b.foes.active[1].x)
 b.mark(1)
 assert(b.marked==b.foes.active[1].id)
 for i in 30: b.tick(1.0/60)
 assert(b.foes.active.size()==1 and b.marked==mortar)
 # Barrels: nothing happens when ignored, allies fall when shot open.
 b=wave_two()
 alone(b)
 b.lane=1
 var tries:=0
 while not (b.belt.focus[2] and b.belt.focus[2].trap) and tries<4000:
  alone(b)
  b.tick(1.0/60)
  tries+=1
 assert(b.belt.focus[2].trap)
 var cost:=b.belt.focus[2].cost
 b.lane=2
 before=b.recruits
 lost=0
 for i in 110:
  b.tick(1.0/60)
  lost+=b.casualties
  if lost>0: break
 assert(lost==cost)
 # Aimed fire favors the column she faces, and gaps close without miscounts.
 b=wave_two()
 alone(b)
 for i in 200: b.threats.append(560.0-i*.5)
 b.set_manual(true)
 b.stand_x=402
 var first:=b.first_id
 var total:=b.alive()+b.kills
 for i in 40:
  b.tick(1.0/60)
  assert(b.alive()+b.kills+b.passed==total+b.passed)
 var right:=0
 var left:=0
 for id in range(first,first+200):
  if id>=b.first_id and not b.gone.has(id): continue
  if Battle.enemy_x(id,true)>315: right+=1
  if Battle.enemy_x(id,true)<225: left+=1
 assert(right>left)
 # Auto fire leaves a mortar walker alone. A tap turns everyone on it, from
 # any lane, the horde walks on meanwhile, and a tap on the front line lets it go.
 b=wave_two()
 alone(b)
 b.foes.enlist(Foes.Kind.WALKER,b.time,99999)
 for i in 60*3: b.tick(1.0/60)
 var walker:Foes.Foe=b.foes.active[0]
 assert(walker.hp==99999 and b.marked<0)
 for i in 60: b.threats.append(500.0-i*2)
 b.mark(0)
 b.lane=2
 var crowd:=b.alive()
 for i in 40: b.tick(1.0/60)
 assert(b.marked==walker.id and b.aim_lane()==1 and walker.hp<99999 and b.alive()==crowd)
 # A second tap keeps the lock. Only a tap on the front line lets go.
 b.mark(0)
 assert(b.marked==walker.id)
 b.mark(Battle.RELEASE)
 assert(b.marked<0)
 b.lane=1
 var held:=walker.hp
 for i in 60: b.tick(1.0/60)
 assert(walker.hp==held and b.alive()<crowd)
 # Once it falls, fire returns to the front by itself.
 walker.hp=1
 b.mark(0)
 for i in 40: b.tick(1.0/60)
 assert(b.foes.active.is_empty() and b.marked<0 and b.pick_foe()==null)
 # Every power does its job.
 for power in Powers.LIST.size():
  b=wave_two(80)
  b.powers.offers=PackedInt32Array([power,power,power])
  b.powers.take(1)
  assert(b.powers.count(power)==1)
  match power:
   Powers.BARRICADE:
    alone(b)
    for i in 40: b.threats.append(560.0-i)
    b.recruits=0
    b.volley=INF
    for i in 60: b.tick(1.0/60)
    assert(b.threats[b.head]<=Powers.WALL_Y and b.powers.wall<Powers.WALL_HP)
   Powers.ORBITAL:
    alone(b)
    for i in 80: b.threats.append(500.0-i)
    b.volley=INF
    b.orbital()
    for i in 40: b.tick(1.0/60)
    assert(b.alive()==0 and b.powers.strikes==2)
   Powers.ARMOR: assert(b.powers.loss_scale()<.7)
   Powers.BREAKER: assert(b.powers.boss_scale()>1.2)
   Powers.REINFORCE:
    alone(b)
    var had:=b.recruits
    for i in 180: b.tick(1.0/60)
    assert(b.recruits>=had+2)
   Powers.OVERCHARGE: assert(b.powers.charge_scale()>1.5)
   Powers.SPREAD: assert(b.powers.reach_scale()>1.3 and b.powers.beam_scale()>1.8)
 # The three gates always differ, and the draw repeats for the same run.
 for seed_value in 40:
  var one:=Powers.new()
  var two:=Powers.new()
  one.draw(seed_value)
  two.draw(seed_value)
  assert(one.offers==two.offers)
  assert(one.offers[0]!=one.offers[1] and one.offers[1]!=one.offers[2] and one.offers[0]!=one.offers[2])
 print("Passed early killers, closed belts, shells, runners, barrels, aimed fire, powers and gate checks.")
 quit()
