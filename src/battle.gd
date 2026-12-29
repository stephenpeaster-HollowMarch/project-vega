extends RefCounted

# Order of columns: recruits, horde, supply cache.
# Temporary loadouts for comparing sustained fire and burst damage.
const LINE := 710.0
const MARCH_SPEED := 84.0
const BOSS_AT := 72.0
const BOSS_SPEED := 33.0
const BOSS_HP := 5300.0
enum Hero { VEGA, NYX }
var hero: Hero
var lane := 1
var recruits := 0
var health := 5
var time := 0.0
var charge := 0.0
var boost := 0.0
var head := 0
var threats: Array[float] = []
var boss := 0.0
var boss_entry:=Vector2i(-1,-1)
const BOSS_START:=112.0
const PUSH_LIMIT:=160.0
var boss_y := BOSS_START
var boss_push:=0.0
const STRIKE_TIME:=1.25
var last_stand_enabled:=true
var strike_left:=0.0
var last_strike:=-10.0
var push_time:=-10.0
var interrupted_strike:=0.0
var result := ""
var kills := 0
var wave := 0.0
var volley := 0.0
var small_hp := 3
var cache_hp := 72
var cache_number := 0
var small_max := small_hp
var cache_max := cache_hp
const FLASH_TIME := .075
const CHARGE_TIME := 25.0
const OVERDRIVE_TIME := 5.0
const REPULSE_TIME := .35
# Hold fire until raiders reach this row, so the horde fills the road first.
# Zero keeps the unlimited range of shared-track games and older recordings.
# Assault rules: raiders shrug off more fire as the run goes on, and the
# Dreadnought lives to reach the squad. Older recordings keep the first rules.
const TOUGH_SPAN:=50.0
const ASSAULT_BOSS_HP:=13500.0
const ASSAULT_STRIKE_TIME:=2.0
const ASSAULT_STRIKE_SHARE:=.3
var assault:=false
var boss_max:=BOSS_HP
var strike_time:=STRIKE_TIME

# A run is a chain of stages. Each ends with its own boss, and survivors,
# skill charge and rails carry into the next.
enum Boss { DREADNOUGHT, HIVE_QUEEN }
const STAGE_REST:=4.5
const RAILGUN:=1.2
const BOSS_NAMES:=["DREADNOUGHT","HIVE QUEEN"]
const STAGE_LENGTH:=52.0
const STAGE_HEAL:=2
const QUEEN_HP:=16000.0
const QUEEN_SPEED:=46.0
const QUEEN_STRIKE_TIME:=1.9
# She dives at the lane the commander held when the mark appeared.
const DIVE_HIT:=.36
const DIVE_MISS:=.08
var stages:=1
var stage:=0
var stage_from:=0.0
var boss_at:=BOSS_AT
var boss_speed:=BOSS_SPEED
var healed:=0
var carried:=0
var cleared_at:=-10.0
var strike_lane:=1
var dive_lane:=1
var last_dodge:=-10.0

func advance_stage():
 stage+=1
 cleared_at=time
 stage_from=time+STAGE_REST
 boss_at=stage_from+STAGE_LENGTH
 # The last of the wave falls with its boss.
 kills+=threats.size()-head
 threats.clear()
 head=0
 repulse_offsets.clear()
 wave=0
 carried=recruits
 healed=mini(5-health,STAGE_HEAL)
 health+=healed
 boss=0
 boss_y=BOSS_START
 boss_push=0
 strike_left=0
 interrupted_strike=0
 boss_max=QUEEN_HP*tune.boss
 boss_speed=QUEEN_SPEED
 strike_time=QUEEN_STRIKE_TIME

# Medium is the reference tuning. The others scale the same rules.
enum Level { EASY, MEDIUM, HARD }
const LEVELS:=["EASY","MEDIUM","HARD"]
const TUNING:=[
 {"spawn":.72,"tough":.55,"boss":.5,"strike":.6,"price":.78},
 {"spawn":1.0,"tough":1.0,"boss":1.0,"strike":1.0,"price":1.0},
 {"spawn":1.05,"tough":1.1,"boss":1.04,"strike":1.2,"price":1.06}]
var level:=Level.MEDIUM
var tune:Dictionary=TUNING[Level.MEDIUM]

# Call before the first tick.
func set_level(value:int):
 level=clampi(value,0,2) as Level
 tune=TUNING[level]
 if not assault: return
 boss_max=ASSAULT_BOSS_HP*tune.boss
 belt.price_scale=tune.price
 belt.advance(time,recruits)
 sync_targets()

func set_assault(on:bool):
 assault=on
 stages=2 if on else 1
 boss_max=ASSAULT_BOSS_HP if on else BOSS_HP
 strike_time=ASSAULT_STRIKE_TIME if on else STRIKE_TIME
 if belt: belt.scaled=on

# Fire needed to drop one raider, rising to about 2.4 in the final wave.
func toughness()->float:
 if not assault: return 1.0
 return 1+tune.tough*(time/TOUGH_SPAN if stage==0 else 1.3+maxf(0,time-stage_from)/TOUGH_SPAN)

const ENGAGE_Y:=420.0
var engage_y:=0.0
var shot_number := 0
var firing_squad := 0
var flash := 0.0
var target := 0.0
var fired_lane := 1
# Visual identity must advance on a breach as well as a kill.
var passed := 0
var repulse_first := 0
var repulse_offsets := PackedVector2Array()
var boss_damage := 0
# Full squads keep defending while the commander powers alternating rails.
const RAIL_TIME:=1.5
const MAX_RAILS:=6
const RAIL_PERCENT:=5
var rails_enabled:=true
var rail_lane:=-1
var rail_time:=0.0
var rails:=0
var impact_id := -1
var impact_count := 0
var impact_y := PackedFloat32Array()
const MAX_TRACERS := 12
var gained := 0
var opened := false
var casualties := 0
var wounds := 0


const Conveyor=preload("res://src/conveyor.gd")
var belt:Conveyor
var bonus:=""

func _init(selected: Hero = Hero.VEGA,individual:=false,smart_targets:=true):
 if individual:
  belt=Conveyor.new()
  belt.smart_targets=smart_targets
  engage_y=ENGAGE_Y
  set_assault(true)
  sync_targets()
 hero = selected
 impact_y.resize(MAX_TRACERS)

# Each rank visits all 17 columns once. Uneven strides break up diagonal
# files. The two-column shift keeps adjacent spawns apart across seams.
const RANKS := [
 [0,8,2,15,5,1,11,6,14,9,3,13,7,16,12,4,10],
 [0,4,13,7,3,9,5,15,10,1,14,8,16,11,2,6,12],
 [0,12,7,14,5,1,8,3,11,16,4,10,15,2,9,13,6],
]

static func enemy_x(id:int,spatial:bool) -> int:
 var row:=floori(id/17.0)
 if not spatial:
  return 270+((id*7+absi(hash(row))%17)%17-8)*14
 # Identical lookup for the mesh, tracers and impact effects.
 var slot:int=RANKS[absi(hash(row))%RANKS.size()][id%17]
 return 270+((slot+row*2)%17-8)*9+absi(hash(id))%5-2

func enemy_y(i:int) -> float:
 var y:=threats[head+i]
 if repulse_offsets.is_empty(): return y
 var index:=kills+passed+i-repulse_first
 if index<0 or index>=repulse_offsets.size(): return y
 # Only presentation is spread. Rejoin the simulation before the two-second alert.
 var offset:=repulse_offsets[index]
 var spread:=offset.y*clampf((LINE-2*MARCH_SPEED-y)/400.0,0,1)
 if boost<=0: return y+spread
 var t:=boost/REPULSE_TIME
 return y+lerpf(spread,offset.x,t*t)

func repel():
 repulse_first=kills+passed
 repulse_offsets.resize(threats.size()-head)
 var stacked:=0
 for i in range(head,threats.size()):
  if threats[i]>445: continue
  stacked+=1
 # Give arrivals compressed at the spawn boundary enough depth for distinct rows.
 var depth:=minf(154,ceilf(stacked/11.0)*14)
 for i in repulse_offsets.size():
  var before:=threats[head+i]
  var after:=maxf(115,before-330)
  var back:=repulse_offsets.size()-1-i
  var spread:=minf(depth,depth*back/maxi(1,stacked))
  repulse_offsets[i]=Vector2(before-after,spread)
  threats[head+i]=after

func push_distance()->float:
 return clampf(boss_y-BOSS_START,0,PUSH_LIMIT) if boss>0 else 0.0

# Only presentation eases. Deadline checks and recordings use boss_y.
func boss_motion_y()->float:
 var y:=boss_y
 var remaining:=boost/REPULSE_TIME
 if hero==Hero.NYX and boost>0: y+=boss_push*remaining*remaining
 return y

func boss_visual_y()->float:
 # Reserve screen space for the hero without affecting the stride.
 var y:=boss_motion_y()
 return y-138*smoothstep(450,LINE,y) if last_stand_enabled else y

func activate():
 if result == "" and charge >= 1:
  if hero == Hero.VEGA:
   boost = OVERDRIVE_TIME
  else:
   # Repulse moves enemies back without changing their order.
   repel()
   boss_push=push_distance()
   push_time=time
   interrupted_strike=strike_left
   if boss > 0:
    strike_left=0
    boss_y = maxf(BOSS_START, boss_y - PUSH_LIMIT)
   boost = REPULSE_TIME
  charge = 0
  if belt: sync_targets()

func sync_targets():
 belt.refresh_rewards(recruits,health,charge)
 var pad:=belt.focus[0]
 var drum:=belt.focus[2]
 small_hp=pad.hp if pad else 0
 small_max=pad.maximum if pad else 1
 cache_hp=drum.hp if drum else 0
 cache_max=drum.maximum if drum else 1

func hit_pickup(damage:int):
 var item:=belt.hit(fired_lane,damage,time)
 if item.hp==0:
  var before:=recruits
  recruits=item.total(before)
  gained=recruits-before
  opened=fired_lane==2
  if opened: cache_number+=1
  if item.effect==Conveyor.HEAL:
   bonus="+1 HP" if health<5 else "FULL HP"
   health=mini(5,health+1)
  elif item.effect==Conveyor.POWER:
   bonus=item.caption()
   charge=minf(1,charge+.25)
 sync_targets()

func reward() -> String:
 if belt: return belt.focus[2].caption() if belt.focus[2] else "WAIT"
 return "+33" if cache_number % 2 == 0 else "×2"

func cache_total()->int:
 if belt: return belt.focus[2].total(recruits) if belt.focus[2] else recruits
 return mini(256,recruits+33 if reward()=="+33" else recruits*2)

func aim_lane() -> int:
 return 1 if recruits==256 or (belt and lane!=1 and not belt.focus[lane]) else lane

func charge_rail(dt:float):
 if not rails_enabled or rails==MAX_RAILS: return
 if recruits<256:
  rail_time=0
  return
 if rail_lane<0: rail_lane=0 if lane==2 else 2
 if lane!=rail_lane:
  rail_time=0
  return
 rail_time+=dt
 if rail_time+0.000001>=RAIL_TIME:
  rails+=1
  rail_lane=2-rail_lane
  rail_time=0

func shot_damage()->int:
 var damage := 1 + mini(recruits, 4) + maxi(0,recruits-4) / 4
 if hero == Hero.NYX:
  damage *= 2
 return damage

func shot_interval()->float:
 return 1.0 / (3 if hero == Hero.NYX else (18 if boost > 0 else 6))

# Compare the final shot with the lead enemy. Allow time for the player
# to return and fire in center. Never assume an unused ability.
enum CacheWindow { DEFEND, CHIP, FINISH }
func cache_window()->CacheWindow:
 var eta:=minf(seconds_to_line(),(LINE-115.0)/MARCH_SPEED)
 # Clear space before leaving center, then commit until the retreat threshold.
 var reserve:=3.0 if lane==2 else 5.5
 if eta<=reserve or boss_countdown()>0 or boss>0 or recruits==256 or not cache_total():
  return CacheWindow.DEFEND
 var gaps:=ceili(float(cache_hp)/shot_damage())-1
 var fast:=0
 if hero==Hero.VEGA and boost>volley:
  fast=mini(gaps,floori((boost-volley)/shot_interval()))
 var duration:=volley+fast*shot_interval()+(gaps-fast)/(3.0 if hero==Hero.NYX else 6.0)
 return CacheWindow.FINISH if duration+3.0<eta else CacheWindow.CHIP

# The Dreadnought towers over the raiders, so it can be hit at any distance.
func has_target()->bool:
 if aim_lane()!=1 or boss>0 or engage_y<=0: return true
 return head<threats.size() and threats[head]>=engage_y

func shoot():
 var damage:=shot_damage()
 shot_number += 1
 firing_squad = recruits
 flash = FLASH_TIME
 fired_lane = aim_lane()
 impact_count = 0
 boss_damage = 0
 target = 327
 if belt and fired_lane!=1:
  hit_pickup(damage)
 elif fired_lane == 0:
  small_hp -= damage
  if small_hp <= 0:
   gained=1
   recruits += 1
   small_hp = 3 + recruits * 2
   small_max = small_hp
 elif fired_lane == 2:
  cache_hp -= damage
  if cache_hp <= 0:
   opened=true
   var before:=recruits
   recruits = cache_total()
   gained=recruits-before
   cache_number += 1
   cache_hp = 85 + 12 * recruits
   cache_max = cache_hp
 else:
  target = threats[head] if head < threats.size() and threats[head]>=engage_y else boss_y if boss > 0 else 115.0
  # Raiders are ordered front to back. Stop at the first one out of range.
  var hit := 0
  var reach:=maxi(1,floori(damage/toughness()))
  while hit<reach and head+hit<threats.size() and threats[head+hit]>=engage_y: hit+=1
  impact_id=kills+passed
  impact_count=hit
  for i in mini(hit,MAX_TRACERS):
   impact_y[i]=enemy_y(i)
  head += hit
  kills += hit
  damage = maxi(0,damage-ceili(hit*toughness())) if assault else damage-hit
  if boss > 0:
   damage+=roundi(damage*rails*RAIL_PERCENT/100.0)
   # Her railgun pierces boss armor, making up for a skill without damage.
   if assault and stages>1 and hero==Hero.NYX: damage=roundi(damage*RAILGUN)
   boss_damage=mini(int(boss),damage)
   boss = maxf(0, boss - damage)
   if boss == 0:
    if stage+1<stages: advance_stage()
    else: result = "Bridge secured"

func tick(dt: float):
 if result != "":
  return
 gained=0
 bonus=""
 opened=false
 casualties=0
 wounds=0
 time += dt
 charge = minf(1, charge + dt / CHARGE_TIME)
 if belt:
  belt.advance(time,recruits)
  sync_targets()
 charge_rail(dt)
 flash -= dt
 boost = maxf(0, boost - dt)
 if time < boss_at:
  if stage==0: wave += dt * (3.0 + time * 1.2 + maxf(0, sin(time * 0.6)) * time) * (tune.spawn if assault else 1.0)
  elif time>=stage_from:
   var age:=time-stage_from
   wave += dt * (24.0 + age * 1.5 + maxf(0, sin(age * 0.7)) * age) * tune.spawn
  while wave >= 1:
   threats.append(115)
   wave -= 1
 elif boss == 0:
  boss = boss_max
  boss_entry=Vector2i(recruits,rails)
 for i in range(head,threats.size()):
  threats[i] += dt * MARCH_SPEED
 if boss > 0:
  boss_y += dt * boss_speed
 volley -= dt
 if volley <= 0:
  if has_target():
   shoot()
   volley += shot_interval()
  else: volley=0 # Ready to fire on the tick a raider comes into range.
 if recruits==256 and rail_lane<0 and rails_enabled:
  rail_lane=0 if lane==2 else 2
 while head < threats.size() and threats[head] >= LINE:
  head += 1
  passed+=1
  if recruits > 0:
   rail_time=0
   casualties+=1
   recruits -= 1
  else:
   wounds+=1
   health -= 1
   if health <= 0:
    result = "Vega fell"
    return
 if head == threats.size():
  threats.clear()
  head = 0
 elif head >= 256 and head*2 >= threats.size():
  threats = threats.slice(head)
  head = 0
 if boss_y >= LINE and boss > 0:
  if not last_stand_enabled:
   result = "Boss broke through"
   return
  boss_y=LINE
  if strike_left<=0:
   strike_left=strike_time
   strike_lane=lane
  else:
   strike_left-=dt
   if strike_left<=.000001:
    var loss:=strike_loss()
    recruits-=loss
    casualties+=loss
    rail_time=0
    if struck():
     health-=1
     wounds+=1
    else: last_dodge=time
    last_strike=time
    dive_lane=strike_lane
    strike_lane=lane
    strike_left=strike_time
    if health==0: result="Boss broke through"

 if belt and (casualties or wounds): sync_targets()

# The Dreadnought blankets the deck. The Queen can be sidestepped.
func struck()->bool:
 return stage==0 or lane==strike_lane

func strike_loss()->int:
 if stage==1: return ceili(recruits*(DIVE_HIT if struck() else DIVE_MISS)*tune.strike)
 return ceili(recruits*(ASSAULT_STRIKE_SHARE*tune.strike if assault else .25))

func boss_eta() -> float:
 return maxf(0.0,(LINE-boss_y)/boss_speed) if boss>0 else INF

func boss_countdown() -> int:
 return ceili(boss_at-time) if time>=boss_at-5 and time<boss_at else 0

func seconds_to_line() -> float:
 var crowd_time := (LINE-threats[head])/MARCH_SPEED if head<threats.size() else INF
 return maxf(0.0,minf(crowd_time,boss_eta()))
