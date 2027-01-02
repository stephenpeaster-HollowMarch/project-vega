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
# Identity of the first queued raider. Aimed fire can fell raiders behind the
# front, so fallen ones stay queued as gaps until the front reaches them.
var first_id:=0
var gone:={}
var manual:=false
# Where the commander stands. The game sets it; scripts fall back to the lane.
var stand_x:=INF
var stand_y:=731.0
# Metres from the lens' ground line to a row, and across for one unit of x.
static func depth(y:float)->float: return (y-480)/(10.886*(.56+(y-480)*.0017957))
const ACROSS:=.047474
# Is she inside a round danger zone? The zones are a fifth shorter than wide.
func on_spot(x:float,y:float,wide:float)->bool:
 var dx:=(stand()-x)/wide
 var dz:=(depth(stand_y)-depth(y))/(wide*ACROSS*.8)
 return dx*dx+dz*dz<=1
# The horde keeps her from walking into it.
func nearest_row()->float:
 return threats[head]+34 if head<threats.size() else 0.0
var mark_y:=731.0
var hazards:=false
const Foes=preload("res://src/foes.gd")
var foes:=Foes.new()
var aimed_foe:Foes.Foe
var trap_hit:=-10.0
const Powers=preload("res://src/powers.gd")
# Each boss alternates its own blow with attacks from a list that grows as
# it weakens: one more at full health, two below two thirds, three below one.
const AttackCycle=preload("res://src/attack_cycle.gd")
# Bosses whose new attacks are finished and approved. The rest keep their own blow.
var guns:=false # off for older recordings
# Big robots drop weapon cores, and the third wave has its own killers. Off for older recordings.
var drops:=false
var cores:=preload("res://src/cores.gd").new()
# Laser and mortar soldiers in the squad. Off for older recordings.
var elites:=false
var heavies:=preload("res://src/heavies.gd").new()
# He cannot be hurt again before he really attacks, and overdrive takes runners
# down by itself. Off for older recordings.
var fair:=false
var drew_blade:=false
# A trap in her lane always hurts, fewer of them can be bought, and a weapon core
# takes runners down by itself. Off for older recordings.
var bites:=false
# Stephen, December 31: traps never cost health, only soldiers, some few, some
# many. Off for older recordings.
var mild:=false
func armored()->bool: return warding() if warded else fair and swords() and not drew_blade
func tank_fell(foe):
 if drops: cores.fall(self,foe.x,foe.y)
# The test menu shows unfinished moves before they are approved.
var preview:=false
# The Queen has her big set: sky dive, acid rain, laser drones. Off for older recordings.
var hive:=false
func sky()->bool: return hive and fierce and stage==1
# The same for the Thresher: twin saws, furnace blast, bull charge.
var yard:=false
func big_guns()->bool: return guns and fierce and stage==0
func works()->bool: return yard and fierce and stage==2
func grown()->bool: return sky() or works()
var only_move:=-1 # the test menu can ask for one move again and again
const SPECIAL_HIT:=[.17,.18,.20]
const SPECIAL_MISS:=[.030,.035,.030]
var special:AttackCycle
var special_stage:=-1
var special_on:=false
var special_hit:=false
var special_at:=-10.0 # when the last one began to strike
var special_end:=-10.0
# A breath between two attacks, so only one danger is ever on the road.
const LULL:=1.2
var lull:=0.0
const UPRIGHT:={"chop":1.04,"sweep":1.14,"charge":.9} # seconds after a keen blow until he stands again
var coming:=false
var drone_down:=-10.0

# He alternates: the twin beams, then one of the big moves once they are in.
var cycles:={}
func open_special(light:=false):
 special_on=true
 var key:=stage*2+int(light)
 special_stage=stage
 if cycles.has(key):
  special=cycles[key]
  return
 if light:
  special=AttackCycle.new(hash([stage,kills,roundi(time*60),3]),AttackCycle.TWINS)
  special.serial=1000
  special.pace=[.75,.95,1.15][level]
  special.first=1
  temper(special,[36,18,4][level])
  cycles[key]=special
  return
 var list:Array=AttackCycle.ARTILLERY if stage==0 else AttackCycle.SKY if sky() else AttackCycle.YARD if works() else AttackCycle.SETS[stage].slice(1)
 if only_move>=0: list=[list[only_move]]
 special=AttackCycle.new(hash([stage,kills,roundi(time*60)]),list)
 cycles[key]=special
 special.first=1
 if stage==0 or grown():
  # The whole set from the start, beginning with a different move each run.
  special.first=list.size()
  special.index=absi(hash([kills,roundi(time*60),7]))%list.size()
 temper(special,[36,18,4][level])

# The harder the level, the less time there is to react to a boss. Easy keeps
# all of it. Off for older recordings.
var swift:=false
func temper(cycle,mercy:int):
 cycle.keen=keen
 cycle.grade=level
 cycle.mercy=mercy
 if swift and level!=Level.EASY:
  cycle.mercy=[0,8,0][level]
  cycle.haste=[1.0,.88,.72][level]

func open_melee():
 drew_blade=true
 if keen:
  melee.next=plan.pop_front() if not plan.is_empty() else ""
  # Each shield charge is harder to dodge than the one before.
  melee.press=clampi(drill,0,2)
  if melee.next=="charge": drill+=1
  blows+=1
 special_on=true
 special_stage=stage
 special=melee

func tick_special():
 var phase:=special.phase
 var hit:=special.step(self)
 if special.phase==AttackCycle.Phase.ACTIVE and phase!=special.phase:
  special_at=time
  special_hit=false
 if hit:
  # A volley can catch her more than once, but costs one life at most.
  var again:=special_hit
  special_hit=true
  land_special(FIERCE_HIT[stage] if special.kind=="twins" else (KEEN_HIT if keen else SWORD_HIT) if swords() else SPECIAL_HIT[stage]*(.5 if special.kind=="volley" else 1.0))
  if recruits+casualties>0 and not again: wound()
 if special.phase==AttackCycle.Phase.RECOVERY and phase==AttackCycle.Phase.ACTIVE:
  if not special_hit:
   evaded_at=time
   land_special(SPECIAL_MISS[stage])
  special.ready()
  special_end=time
  special_on=false
  lull=SWORD_LULL if swords() else LULL
  if warded and swords() and ward==Ward.UP: lull=WARD_LOOK+.6
  if keen and swords():
   if ward==Ward.UP: lull=KEEN_GAP[level] if not plan.is_empty() else KEEN_LOOK+.6
   # Without his shield he comes in threes, blow after blow, then he needs a breath.
   else: lull=KEEN_BREATH[level] if blows%3==0 else KEEN_CHAIN[level]
   # First he has to be out of the last blow: the next one cut him off in the middle of the bend, he jumped upright
   # in a single picture.
   lull=maxf(lull,UPRIGHT.get(special.kind,0.0)-(time-special_at))
  coming=not swords() and preview and only_move>=0 or special.kind=="twins" and (big_guns() or preview)

func land_special(share:float):
 hit_x=stand()
 if recruits>0: hurt(maxi(FIERCE_LEAST,ceili(recruits*share*tune.strike)),stand())
 elif special_hit: hurt(1,stand())

# The Dreadnought comes back. His guns are beaten and he goes down on one knee.
# The road is empty, the music sinks, it looks won. Then his eyes light up, he
# rises, and a sword grows out of his broken arm.
enum Bout { GUNS, DOWN, SWORD }
const FALL_TIME:=3.25
const SILENCE:=2.4
const RISES_AT:=FALL_TIME+SILENCE
const DOWN_TIME:=10.8 # until he roars and can be hurt again
const ROAR_TIME:=4.2 # before his first blow
const WALKS_AFTER:=3.9 # then he closes in
const WALK:=150.0
const SWORD_LULL:=2.5 # his recovery, and her chance
const SWORD_HP:=.62 # share of his first health
const SWORD_HIT:=.19
var second_wind:=false # off for older recordings
var bout:=Bout.GUNS
var down_at:=-10.0
var melee:AttackCycle
var go_soon:=false # the test menu skips his first round

# THE SHIELD (Stephen, December 30). While he gets up and the sword grows, a
# shield of blue energy grows out of his other arm, and he holds it before him.
# Everyone fires at it and nothing gets through. He lowers it only to strike.
# After a blow time slows down, she stands, and the weak spots on his body light
# up one after the other, the last one the source of the shield on his arm. Tap
# them all and it shatters: now he can be hurt, until he raises the next one.
# Too slow, and he strikes back. What is cracked stays cracked.
enum Ward { OFF, UP, SIGHTS, BROKEN }
enum Spot { SHOULDER, KNEE, HEAD, STUMP, FAR_SHOULDER, FOOT, FAR_FOOT, CORE }
# Three rounds, one after each of his blows, every time in other places. The
# glass cracks a step further with each. The last spot of the last round is the
# source of the shield (Stephen: "there should be a few rounds of having to do this").
const SPOTS:=[
 [[Spot.SHOULDER,Spot.KNEE],[Spot.HEAD,Spot.STUMP],[Spot.FAR_SHOULDER,Spot.FOOT,Spot.CORE]],
 [[Spot.SHOULDER,Spot.KNEE],[Spot.HEAD,Spot.STUMP],[Spot.FAR_SHOULDER,Spot.FOOT,Spot.CORE]],
 [[Spot.SHOULDER,Spot.KNEE,Spot.FAR_SHOULDER],[Spot.HEAD,Spot.FOOT,Spot.STUMP],[Spot.FAR_FOOT,Spot.SHOULDER,Spot.CORE]]]
const SPOT_TIME:=[3.0,2.5,2.0] # real seconds for each, easy, medium, hard
const SIGHTS_IN:=.9 # the camera comes closer before the first one opens
const SPOT_GAP:=.38
const SIGHTS_OUT:=.7
const SLOW:=.14 # how fast the world runs meanwhile
const WARD_BACK:=3.9 # after a blow began: his film is over and the shield stands again
const WARD_LOOK:=5.0 # and now the spots
const LIFT:=1.6 # how long he takes to raise it
const OPEN_TIME:=[18.0,15.0,12.0]
const WARDS:=[1,1,2] # so many shields he had in older recordings
# The hornets of the second level (Stephen, 115). Off until he has seen them.
var squadrons:=false
var squadron:=preload("res://src/squadron.gd").new()
func obstacle_free()->bool: return not obstacle.active(time) and marked<0
var grabs:=false # a canister straight ahead of her jumps into her hands; off for older recordings
var one_ward:=false # broken once, broken for good (Stephen); off for older recordings
const WARD_BLOW:=.10 # what a late tap costs the squad
const GRAZE:=.12 # he strikes and holds the shield low: hardly anything gets past
const WARD_HP:=.95 # the shield already takes its time
const PLACES:=240 # taps on the spots are recorded from here on
var warded:=false # off for older recordings
# One great cinematic attack decides about the shield.
const Duel:=preload("res://src/duel.gd")
const REELS:=4.0 # so long he only takes it after his shield is gone
var duels:=false # off for older recordings
var duel:=Duel.new()
var duel_soon:=false # the test menu does not wait for his first blow
var bare_soon:=false # and here his shield breaks at once, as after a won duel
# HIS SECOND HALF (Stephen, December 31, 168, 170 and 174): "snappy and lethal". He shows
# his shield charge three times, harder to dodge each time, with other blows between. The
# next one cannot be dodged at all: that is the duel. Lost: ten to twenty seconds more of
# the same, then the next try. Won: he is thrown back and kneels, hardly anything hurts
# him there, and then he comes hard and fast. Off for older recordings.
var keen:=false
const DRILL:=["charge","chop","charge","sweep","charge"]
const AGAIN:=[["sweep","charge","chop","charge"],["chop","charge","sweep","charge"]]
const KEEN_GAP:=[1.5,1.05,.85] # between two blows while he has the shield
const KEEN_CHAIN:=[.80,.36,.24] # between two of the three blows without it
const KEEN_BREATH:=[2.2,1.35,.75] # and after the third
const KEEN_BACK:=1.7 # after a blow began his shield stands again
const KEEN_LOOK:=2.1 # and then the charge nobody can dodge
const KEEN_HIT:=.27 # share of the squad a blow costs
const KNEELS:=3.6 # so long he is down after a won duel
const KNEEL_HURT:=.22 # share of the damage that gets through meanwhile
var plan:=[]
var drill:=0
var blows:=0
# When the sweep of his sword begins to mow, and how long it takes to the other side.
var solid:=false # his body is solid once the shield is broken (185): the blade is across in a blink
func mows()->Vector2: return Vector2(0,.10) if solid and ward==Ward.BROKEN else Vector2(0,.29) if keen else Vector2(.05,.42)
func beaten_back()->bool: return keen and ward==Ward.BROKEN and time-ward_at<KNEELS
func dueling()->bool: return duels and aiming() and result=="" # her last life: down she goes, no film over it
func tick_duel(dt:float):
 match duel.tick(dt):
  "broken": bonus_points+=PASS_POINTS
  "landed":
   # His blow always costs a life, and soldiers with it.
   hit_x=stand()
   if recruits>1 and not shielded:
    var lost:=clampi(ceili(recruits*WARD_BLOW*tune.strike),1,recruits-1)
    recruits-=lost
    casualties+=lost
   wound()
 if not duel.ended(): return
 ward=Ward.UP
 if duel.all_hit():
  # Won once and the shield is gone for good ("That's the whole point", Stephen).
  if level==Level.EASY and health<5:
   health+=1
   bonus="+1 HP"
  ward=Ward.BROKEN
  ward_at=time
  blows=0
  lull=maxf(lull,REELS if not keen else KNEELS+.35)
 else: keep_ward()
# He keeps it and comes again, from then on in the shorter version.
func keep_ward():
 if keen: plan=AGAIN[bout_round%2].duplicate()
 bout_round=mini(bout_round+1,Duel.ROUNDS.size()-1)
 lull=maxf(lull,1.6)
var ward:=Ward.OFF
var ward_at:=-10.0 # when it broke
var ward_up_at:=0.0 # when the next one stands
var wards:=0 # how many he has raised
var cracks:=0 # spots already hit in this round
var bout_round:=0 # which of the three
var broken_spots:=[] # all that are cracked, for the eye
var sights:=0.0 # real seconds since time slowed down
var spot_from:=0.0 # when the open spot lit up, in the same seconds
var spot_hit:=-10.0
var spot_missed:=-10.0
var last_spot:=-1
var struck_since:=false # he has swung since the last try
func warding()->bool: return swords() and (ward==Ward.SIGHTS or ward==Ward.UP and shield_held())
# He holds it up, except from the moment he draws back until he has it up again.
func shield_held()->bool: return ward==Ward.UP and not special_on and time>=raised_at()
func raised_at()->float: return maxf(ward_up_at,special_at+(KEEN_BACK if keen else WARD_BACK) if special_at>down_at else 0.0)
func aiming()->bool: return ward==Ward.SIGHTS
func spots()->Array: return SPOTS[level][bout_round]
func last_round()->bool: return bout_round==SPOTS[level].size()-1
# All of them hit: the glass goes.
func shattering()->bool: return aiming() and last_round() and cracks>=spots().size()
# The one that is lit now, or -1.
func open_spot()->int:
 if duels: return duel.first_open() if aiming() else -1
 return spots()[cracks] if aiming() and cracks<spots().size() and sights>=spot_from and spot_missed<0 else -1
func spot_left()->float: return clampf(1-(sights-spot_from)/SPOT_TIME[level],0,1)
func poke(spot:int):
 if duels:
  if duel.hit(spot): bonus_points+=PASS_POINTS
  return
 if spot!=open_spot(): return
 last_spot=spot
 spot_hit=sights
 cracks+=1
 if not broken_spots.has(spot): broken_spots.append(spot)
 spot_from=sights+SPOT_GAP
 bonus_points+=PASS_POINTS
 if cracks==spots().size():
  if last_round(): ward_at=time
  spot_from=sights+SIGHTS_OUT
func tick_ward(dt:float):
 match ward:
  Ward.UP:
   if bare_soon and shield_held() and boss_y>=LINE and boss>0:
    bare_soon=false
    ward=Ward.BROKEN
    ward_at=time
    blows=0
    lull=maxf(lull,KNEELS+.35)
    return
   if special_on: struck_since=true
   if duel_soon and shield_held(): struck_since=true
   if struck_since and shield_held() and (duel_soon or time-special_at>=(KEEN_LOOK if keen else WARD_LOOK) and (not keen or plan.is_empty())) and boss_y>=LINE and not well_open() and boss>0:
    ward=Ward.SIGHTS
    duel.start(level,bout_round)
    duel_soon=false
    struck_since=false
    sights=0
    spot_from=SIGHTS_IN
    spot_hit=-10
    spot_missed=-10
    last_spot=-1
  Ward.SIGHTS:
   sights+=dt
   if duels:
    tick_duel(dt)
    return
   if spot_missed>=0:
    if sights-spot_missed>=SIGHTS_OUT:
     ward=Ward.UP
     lull=maxf(lull,1.2)
   elif cracks>=spots().size():
    if sights>=spot_from and level==Level.EASY and health<5:
     # The fight has more blows now. On easy a finished round mends a life.
     health+=1
     bonus="+1 HP"
    if sights<spot_from: pass
    elif last_round():
     ward=Ward.BROKEN
     ward_at=time
     lull=maxf(lull,3.4)
    else:
     ward=Ward.UP
     bout_round+=1
     cracks=0
     lull=maxf(lull,1.2)
   elif sights-spot_from>=SPOT_TIME[level]:
    # He was quicker. It costs soldiers, never a life.
    spot_missed=sights
    if recruits>1 and not shielded:
     hit_x=stand()
     var lost:=clampi(ceili(recruits*WARD_BLOW*tune.strike),1,recruits-1)
     recruits-=lost
     casualties+=lost
  Ward.BROKEN:
   if not duels and not one_ward and wards<WARDS[level] and time-ward_at>=OPEN_TIME[level] and not special_on:
    ward=Ward.UP
    wards+=1
    cracks=0
    bout_round=0
    broken_spots=[]
    ward_up_at=time+LIFT
    struck_since=false
    lull=maxf(lull,2.6)

func is_down()->bool: return bout==Bout.DOWN
# Nobody fires while he lies there. As soon as he moves, everyone does.
func hushed()->bool: return is_down() and not (warded and down_for()>=RISES_AT)
func swords()->bool: return bout==Bout.SWORD
# Seconds since he went down, or -1.
func down_for()->float: return time-down_at if bout!=Bout.GUNS else -1.0

func go_down():
 bout=Bout.DOWN
 down_at=time
 boss=1
 special_on=false
 strike_left=0
 interrupted_strike=0
 boss_push=0
 # Nothing is left on the road but him, her and her squad.
 kills+=alive()
 first_id+=threats.size()-head
 threats.clear()
 gone.clear()
 head=0
 repulse_offsets.clear()
 foes=Foes.new()
 if belt: belt.set_empty(true)

func rise_again():
 drew_blade=false
 bout=Bout.SWORD
 boss_max*=SWORD_HP*(SECOND_WIND_HP[level] if rally else 1.0)*(WARD_HP if warded else 1.0)
 boss=boss_max
 lull=ROAR_TIME
 coming=false
 melee=AttackCycle.new(hash([kills,roundi(time*60),11]),AttackCycle.MELEE)
 # All three from the start, beginning with a different one each run.
 melee.first=AttackCycle.MELEE.size()
 melee.index=absi(hash([kills,roundi(time*60),13]))%AttackCycle.MELEE.size()
 melee.serial=2000
 temper(melee,[40,16,2][level])
 if keen:
  plan=DRILL.duplicate() if warded and duels else []
  drill=0
  blows=0
 if warded:
  ward=Ward.UP
  ward_up_at=0
  wards=1
  cracks=0
  bout_round=0
  broken_spots=[]
  struck_since=false
 if belt:
  belt.set_empty(false)
  belt.relief(time)

# The magnet drags her up the road for as long as it runs.
func pulled(row:float)->float:
 return special.pull_row(row,nearest_row()) if special_on and boss>0 else row

func special_wind()->float: return special.warning() if special_on and special.phase==AttackCycle.Phase.WARNING else 0.0

# His finished set of long-range moves is on.
func artillery()->bool: return fierce and stage==0 and not swords() and not is_down() and (guns or preview)

# He stands his ground while the missiles are in the air.
func kneeling()->bool: return special_on and stage==0 and special.kind=="missiles"

func special_blow()->float: return 1-clampf((time-special_at)/.45,0,1) if special_at>boss_at and time>=special_at else 0.0

# Laser gates roll down the road once in every wave.
const Hazards=preload("res://src/hazards.gd")
const OBSTACLE_AT:=25.0 # seconds before the boss
const PASS_POINTS:=500
var obstacle:=Hazards.new()
var obstacle_stage:=-1
var late_gates:=false # none before the second level (Stephen); off for older recordings
var obstacle_hit:=-10.0
var obstacle_passed:=-10.0

func tick_obstacle():
 if not fierce or not hazards: return
 if late_gates and stage==0: return
 if obstacle_stage<stage and boss<=0 and time>=boss_at-OBSTACLE_AT and time<boss_at-8:
  obstacle_stage=stage
  obstacle.begin(stage,time,hash([stage,kills,roundi(time*60)]))
 if not obstacle.active(time): return
 run_over()
 var z:=depth(stand_y)
 if not obstacle.struck and obstacle.touches(time,stand(),z):
  obstacle.struck=true
  obstacle_hit=time
  hurt(foe_value(.20,6),stand())
  if recruits+casualties>0: wound()
 elif not obstacle.struck and not obstacle.cleared and obstacle.front(time)-obstacle.length()>z+1:
  obstacle.cleared=true
  obstacle_passed=time
  bonus_points+=PASS_POINTS

# The train cares for nobody: raiders on its track go down.
func run_over():
 if not obstacle.train or time<obstacle.born+obstacle.warn: return
 var lead:=obstacle.front(time)
 var taken:=0
 for i in range(head,threats.size()):
  if gone.has(first_id+i-head): continue
  var at:=depth(threats[i])
  if at<lead-obstacle.length()-1: break
  if obstacle.touches(time,enemy_x(first_id+i-head,true),at):
   gone[first_id+i-head]=true
   taken+=1
 kills+=taken
 close_gaps()

func obstacle_ahead()->bool: return fierce and hazards and obstacle.active(time) and not obstacle.struck and not obstacle.cleared

# The road empties a little so the obstacle can be read.
func obstacle_calm()->float:
 var ahead:=boss_at-OBSTACLE_AT-time
 return .22 if fierce and hazards and ahead<4.0 and ahead>-7.0 else 1.0

var powers:=Powers.new()
# The gates roll down the deck after a boss falls. Her lane chooses.
const GATE_REST:=6.6
const GATE_FROM:=1.1
const GATE_AT:=6.0
# The deck waits while she celebrates, then the rewards roll in.
# First the knockout, then a slow celebration.
const CHEER_REST:=6.6
const REFILL:=2.5 # the belts fill again just before the next wave
func rest()->float: return rest_before()+(barracks.LASTS if hires and shop and fierce else 0.0)
func rest_before()->float: return (CHEER_REST if fierce else 0.0)+((SHOW_REST if payout else SHOP_REST) if shop else 0.0)+(CHEST_MORE[ranks[-1]]-(2.0 if straight else 0.0) if showy and shop and not ranks.is_empty() else 0.0)
# Special soldiers for coins. Off for older recordings and until he has seen it.
var hires:=false
# A blow across the whole road is always dodged away from him, never toward him.
var step_back:=false
var barracks:=preload("res://src/barracks.gd").new()
# The treasure chest after a boss (docs/payout.md, Stephen, December 30). It
# falls from the sky, a tap opens it, and the better the rank the longer and
# brighter it pays. A tap shortens the real waiting, not only the picture.
var showy:=false
var CHEST_LANDS:=5.9 # seconds after he fell
var CHEST_OPENS:=8.4 # by itself, if nobody taps
var CHEST_POPS:=9.35 # after three jolts
const CHEST_PAYS:=[11.08,9.23,7.38,5.54] # as long as its tune, for S, A, B and C
var CHEST_REST:=3.0 # the last chord, and the coins fly to her
# Boss down, straight to the chest, and the score runs up while it pays (Stephen,
# 147). Off for older recordings.
var straight:=false:
 set(on):
  straight=on
  CHEST_LANDS=3.3 if on else 5.9
  CHEST_OPENS=4.6 if on else 8.4
  CHEST_POPS=5.55 if on else 9.35
  CHEST_REST=4.8 if on else 3.0
# The chest stays shut until he taps it, for as long as he likes (Stephen, 180). Its own clock stands still
# just before it would open; chest_held counts on, so it keeps moving. Off for older recordings.
var sparing:=false # the overdrive fills slower on medium and hard (Stephen, 196); older recordings keep their old pace
func filling()->float: return tune.charge if sparing else 1.0
var patient:=false
var chest_held:=0.0
const CHEST_MORE:=[14.55,12.7,10.85,9.0]
const HURRY:=142 # how the tap is recorded

# A boss is a large enemy like the others: one tap on him, then everybody fires at him,
# for the whole fight (Stephen, December 31, 151). Off for older recordings.
var taps_boss:=false
var boss_locked:=false
const BOSS_TAP:=148
func on_boss()->bool: return boss_locked or not taps_boss
func wants_tap()->bool: return taps_boss and not boss_locked and boss>0 and result=="" and not is_down()

# From the fall of the boss until the last coin is hers: she stands in the middle of the road and only looks (Stephen, 199).
func at_chest()->bool:
 var age:=chest_age()
 return age>=0 and age<rest()-.1 # the last coin is hers (Jackpot.hop)
func chest_age()->float: return time-cleared_at if showy and shop and fierce and stage>0 and result=="" and not ranks.is_empty() else -1.0
func hurry():
 var age:=chest_age()
 var to:=-1.0
 if age>=3.25 and age<CHEST_LANDS-.5 and not straight: to=CHEST_LANDS-.5
 elif age>=CHEST_LANDS+.25 and age<CHEST_OPENS: to=CHEST_OPENS
 elif age>=CHEST_POPS+.5 and age<CHEST_POPS+CHEST_PAYS[ranks[-1]]: to=CHEST_POPS+CHEST_PAYS[ranks[-1]]
 if to>=0: skip(to-age)

func skip(won:float):
 cleared_at-=won
 stage_from-=won
 boss_at-=won
 foes.next_walker-=won
 foes.next_runner-=won
 belt.traps_from-=won

# The coin shop. A fallen boss pays by rank, then the power gates cost coins,
# two rows of them after the first boss and three after the second.
var shop:=false
var coins:=0
var coins_won:=0
var gate_no:=0 # which row of gates is coming
var missed_at:=-10.0 # she ran through one she could not pay
const SHOP_REST:=1.4 # the coins need a moment
# The rules of December 29: the score counts up, shakes and bursts, runners take
# more troops, and only what hits her costs a life. Off for older recordings.
var payout:=false
# The rules of December 30: he comes back with more health after his fall, no
# repairs during a boss on medium and hard, and troops ride in when she uses her
# great power against him or when hardly anybody is left.
var rally:=false
const SECOND_WIND_HP:=[1.0,1.25,1.5] # easy, medium, hard
const RESCUE_LONG:=[10.0,8.0,6.0]
const FEW_LEFT:=[45,30,18]
const FEW_AID:=[2,2,4] # so often a container gets through then
const SHOW_REST:=2.5
const ROWS:=[1,2,3]
const ROW_TIME:=6.0
const PURSE:=[160,110,80,50] # for S, A, B and C
func rows()->int: return 1 if hires else ROWS[mini(stage,2)] if shop else 1
func since_row()->float: return since_clear()-gate_no*ROW_TIME
func price(at:int)->int:
 if not shop: return 0
 var full:int=powers.price(powers.offers[at],stage)
 # Behind the barracks stands one gate only: its cheapest power is hers for what is left.
 if hires and full>coins and at==cheapest() and range(3).all(func(i): return powers.price(powers.offers[i],stage)>coins): return coins
 return full
func cheapest()->int:
 var best:=0
 for i in 3: if powers.price(powers.offers[i],stage)<powers.price(powers.offers[best],stage): best=i
 return best
func can_pay(at:int)->bool: return price(at)<=coins
func new_row():
 powers.disarms=bites and level!=Level.EASY
 powers.once=swift
 powers.draw(hash([kills,roundi(time*60),recruits,gate_no]))
 powers.fair(coins,stage)
func since_clear()->float: return time-cleared_at-rest()
var picked:=-1
var picked_at:=-10.0
var orbital_at:=-10.0
const ORBITAL_TIME:=.55
const ORBITAL_BOSS:=1500.0

func gate_progress()->float:
 return clampf((since_row()-GATE_FROM)/(GATE_AT-GATE_FROM),0,1)

func orbital():
 if result!="" or powers.strikes<=0 or time-orbital_at<1.2: return
 powers.strikes-=1
 orbital_at=time

# The beam lands a moment after the call and sweeps the visible horde.
func land_orbital():
 var taken:=0
 for i in range(head,threats.size()):
  if threats[i]<300 or taken>=110: break
  var id:=first_id+i-head
  if gone.has(id): continue
  gone[id]=true
  taken+=1
 kills+=taken
 close_gaps()
 for foe in foes.active:
  foes.burst(3 if foe.kind==Foes.Kind.WALKER else 2,foe.x,foe.y,time,false)
  if foe.kind==Foes.Kind.WALKER: tank_fell(foe)
  kills+=1
 foes.active.clear()
 foes.shells.clear()
 # It never lands the last blow, so every boss falls to the squad.
 if boss>0 and not armored(): boss=maxf(1,boss-ORBITAL_BOSS)

func tick_powers(dt:float):
 if not hazards: return
 if not powers.offers.is_empty() and since_row()>=GATE_AT:
  if can_pay(lane):
   coins-=price(lane)
   picked=powers.take(lane)
   picked_at=time
  else:
   missed_at=time
   powers.offers.clear()
  if gate_no+1<rows():
   gate_no+=1
   new_row()
 if orbital_at>0 and time-orbital_at>=ORBITAL_TIME and time-dt-orbital_at<ORBITAL_TIME: land_orbital()
 if powers.count(Powers.REINFORCE) and recruits<cap():
  powers.join_in-=dt*powers.count(Powers.REINFORCE)
  if powers.join_in<=0:
   powers.join_in+=Powers.JOIN_TIME
   recruits+=1
   gained+=1
 if not powers.count(Powers.BARRICADE): return
 if powers.wall<=0:
  if time-powers.wall_down_at>=Powers.WALL_RETURN: powers.wall=Powers.WALL_HP*powers.count(Powers.BARRICADE)
  return
 # Raiders pile up behind the wall in ranks and grind it down.
 var pushing:=0
 for i in range(head,threats.size()):
  var limit:=Powers.WALL_Y-(i-head)*.55
  if threats[i]<limit: break
  threats[i]=limit
  pushing+=1
 for foe in foes.active:
  if foe.kind==Foes.Kind.RUNNER and foe.y>=Powers.WALL_Y:
   foes.active.erase(foe)
   foes.burst(2,foe.x,foe.y,time,false)
   powers.wall-=45
   break
 powers.wall-=minf(pushing,60)*.5*dt
 # It runs down by itself too (Stephen, December 29).
 if wears: powers.wall-=Powers.WALL_HP*powers.count(Powers.BARRICADE)/Powers.WALL_LIFE*dt
 if powers.wall<=0:
  powers.wall=0
  powers.wall_down_at=time
var wave := 0.0
var volley := 0.0
var small_hp := 3
var cache_hp := 72
var cache_number := 0
var small_max := small_hp
var cache_max := cache_hp
const FLASH_TIME := .075
const CHARGE_TIME := 25.0 # on easy. Medium takes 50 s, hard 71 s: it came too fast (Stephen, 196, January 1)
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
enum Boss { DREADNOUGHT, HIVE_QUEEN, THRESHER }
const STAGE_REST:=4.5
const RAILGUN:=1.2
const BOSS_NAMES:=["DREADNOUGHT","HIVE QUEEN","THRESHER"]
const STAGE_LENGTH:=52.0
# Longer waves that ramp up more slowly (Stephen, December 30), the first one
# above all: raiders, their armor, their killers and the squad's upgrades all
# start thin and grow. A new rule, so old recordings go on without it.
var slow:=false:
 set(on):
  if on!=slow and stage==0: boss_at+=(LONG_FIRST-BOSS_AT)*(1 if on else -1)
  slow=on
const LONG_FIRST:=92.0
const LONG_STAGE:=66.0
const SLOW_KILLERS:=24.0 # the first runner and shell of the first wave
const SPARSE:=[.38,.55,.62] # the share of the upgrades that come at first
const FULL_BELTS:=.62 # and how far into the wave all of them come
func wave_length()->float: return (LONG_FIRST if stage==0 else LONG_STAGE) if slow else (BOSS_AT if stage==0 else STAGE_LENGTH)
# The age the old rules would give this moment: it creeps at first and has
# caught up when the boss comes.
func ripe(age:float)->float:
 if not slow or age<=0: return age
 var long:=wave_length()
 return (BOSS_AT if stage==0 else STAGE_LENGTH)*pow(age/long,1.45 if stage==0 else 1.3)
const STAGE_HEAL:=2
const QUEEN_HP:=16000.0
const QUEEN_SPEED:=46.0
const QUEEN_STRIKE_TIME:=1.9
# She dives at the lane the commander held when the mark appeared.
const DIVE_HIT:=.36
const DIVE_MISS:=.08
# The Thresher rolls a drum over the whole deck. Only its gap is safe, a
# clipped shoulder costs less, and he is open to fire while it is rolling.
const THRESHER_HP:=36000.0
const THRESHER_SPEED:=58.0
const THRESHER_STRIKE_TIME:=3.1
const ROLL_TIME:=1.35
const GAP_HALF:=40.0
const GAP_NEAR:=78.0
const ROLL_HIT:=.34
const ROLL_CLIP:=.13
const EXPOSED:=1.5
const GAPS:=[92.0,182.0,270.0,358.0,448.0]
# Fierce rules: a boss attacks from his entrance to his fall. Soldiers are lost
# to every attack. Dodging only spares the commander and part of the squad.
var fierce:=false
# The most soldiers she can lead. Older recordings were made at 256.
const SQUAD_MOST:=300
func cap()->int: return SQUAD_MOST if fierce else 256
const FIRST_STRIKE:=1.5
const APPROACH_PACE:=1.3
const FIERCE_TIME:=[3.6,2.6,3.4]
const FIERCE_HIT:=[.14,.20,.24]
const FIERCE_MISS:=[.04,.07,.06]
const FIERCE_LEAST:=4
const MARK_HALF:=88.0
var mark_x:=270.0
var gap_x:=270.0
var last_gap:=270.0
var last_loss:=0
var strikes_made:=0

# Always a real move away from where she stands, never a full-deck sprint.
func choose_gap():
 var options:=[]
 for spot in GAPS:
  var away:=absf(spot-stand())
  if away>70 and away<280: options.append(spot)
 gap_x=options[absi(hash([strikes_made,roundi(cleared_at*60)]))%options.size()]

func rolling()->bool: return stage==Boss.THRESHER and boss>0 and strike_left>0 and strike_left<=ROLL_TIME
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
# The last telegraphed attack she stepped out of.
var evaded_at:=-10.0
# Raiders across her line, counted together while they keep coming.
var breach_at:=-10.0
var breach_count:=0
var breach_from:=-10.0

const BELT_CLEAR:=7.5
# Plasma bolts pass through more of a dense horde than tracers do.
const PIERCE:=1.35
# No soldiers arrive during a boss fight, so every boss carries less armor.
const LEAN:=[.68,.70,.72]
# The first wave meets killers too, later and less often than the second.
const EARLY_KILLERS:=12.0
const EARLY_PACE:=1.7
func killer_pace()->float: return tune.pace*(EARLY_PACE if stage==0 else LATE_PACE if stage==2 else 1.0)
const LATE_PACE:=1.2 # the last wave is dense enough already
# Set by the test menu, so that it can place killers in any wave.
var dev_foes:=false
func has_killers()->bool: return dev_foes or hazards and (stage==1 or stage==0 and fierce or stage==2 and drops)

# Score. Every wave is ranked on its own, against a par for that wave.
const KILL_POINTS:=10
const BOSS_POINTS:=3000
const FAST_BOSS:=60.0 # seconds under which a boss kill pays extra
const TROOP_POINTS:=10
const LIFE_POINTS:=400
const PAR:=[51000,46500,51000]
# The longer waves bring more kills: measured, so that a rank is worth the same.
const LONG_PAR:=[55000,54000,56600]
const GRADES:=["S","A","B","C"]
var scored:=0
var bonus_points:=0
var banked:=0
var kills_banked:=0
var ranks:=PackedInt32Array()
var wave_score:=0

func live_score()->int: return (kills-kills_banked)*KILL_POINTS+bonus_points
func score()->int: return banked+live_score()

static func rank_for(points:int,wave:int,long:=false)->int:
 var part:=points/float((LONG_PAR if long else PAR)[wave])
 return 0 if part>=1.0 else 1 if part>=.85 else 2 if part>=.7 else 3

func close_wave():
 wave_score=live_score()+BOSS_POINTS+maxi(0,roundi((FAST_BOSS-(time-boss_at-(DOWN_TIME if swords() else 0.0)))*60))+recruits*TROOP_POINTS+health*LIFE_POINTS
 ranks.append(rank_for(wave_score,mini(stage,2),slow))
 banked+=wave_score
 kills_banked=kills
 bonus_points=0

func advance_stage():
 kills+=alive()
 close_wave()
 stage+=1
 cleared_at=time
 bout=Bout.GUNS
 special_on=false
 stage_from=time+(GATE_REST+rest()+(rows()-1)*ROW_TIME if hazards else STAGE_REST)
 gate_no=0
 if hazards and shop:
  coins_won=roundi(PURSE[ranks[-1]]*(1.0+.25*(stage-1))/5.0)*5
  coins+=coins_won
  new_row()
 elif hazards: powers.draw(hash([kills,roundi(time*60),recruits]))
 boss_at=stage_from+wave_length()
 has_waited=false
 first_id+=threats.size()-head
 gone.clear()
 threats.clear()
 head=0
 repulse_offsets.clear()
 wave=0
 carried=recruits
 healed=mini(5-health,STAGE_HEAL)
 health+=healed
 boss=0
 boss_locked=false
 boss_y=BOSS_START
 boss_push=0
 strike_left=0
 interrupted_strike=0
 boss_max=[ASSAULT_BOSS_HP,QUEEN_HP,THRESHER_HP][stage]*tune.boss*(LEAN[stage] if fierce else 1.0)
 boss_speed=[BOSS_SPEED,QUEEN_SPEED,THRESHER_SPEED][stage]
 strike_time=[ASSAULT_STRIKE_TIME,QUEEN_STRIKE_TIME,THRESHER_STRIKE_TIME][stage]
 if fierce: strike_time=FIERCE_TIME[stage]
 foes=Foes.new()
 # Barrels belong to the second wave alone. Its killers come at full pace.
 if hazards and fierce and stage==2: belt.trap_every=tune.traps+1
 if fairer:
  belt.fairer=true
  if hazards and stage==2: belt.trap_every=FAIR_TRAPS[level]
 cores.clear()
 heavies.clear()
 if drops and stage==2: foes.begin(stage_from,killer_pace())
 if hazards and stage==1:
  foes.begin(stage_from,tune.pace)
  belt.traps_from=stage_from
  belt.traps_until=boss_at-4 if not fierce else INF
  belt.trap_every=tune.traps
  belt.trap_scale=tune.strike
  if fairer:
   belt.trap_every=FAIR_TRAPS[level]
   belt.trap_scale=FAIR_COST[level]

# One trap in so many, and what it costs: easy, medium, hard (Stephen, 182). Off for older recordings.
var fairer:=false
const FAIR_TRAPS:=[17,10,8]
const FAIR_COST:=[.6,.6,.7]
# Medium is the reference tuning. The others scale the same rules.
enum Level { EASY, MEDIUM, HARD }
const LEVELS:=["EASY","MEDIUM","HARD"]
const TUNING:=[
 {"spawn":.72,"tough":.55,"boss":.5,"strike":.6,"price":.78,"pace":1.35,"traps":17,"aid":3,"rush":1.75,"mortar":1.7,"charge":1.0},
 {"spawn":1.0,"tough":1.0,"boss":1.0,"strike":1.0,"price":1.0,"pace":1.0,"traps":5,"aid":5,"rush":1.0,"mortar":1.0,"charge":.50},
 {"spawn":1.0,"tough":1.08,"boss":1.0,"strike":1.2,"price":1.06,"pace":.88,"traps":4,"aid":11,"rush":1.0,"mortar":1.0,"charge":.35}]
var level:=Level.MEDIUM
var tune:Dictionary=TUNING[Level.MEDIUM]

# Call before the first tick.
# In the middle of a run: what stands on the road keeps its place, the boss
# keeps the share of strength he has left.
func change_level(value:int):
 var was:float=tune.boss
 level=clampi(value,0,2) as Level
 tune=TUNING[level]
 boss_max*=tune.boss/was
 if boss>0: boss*=tune.boss/was
 if belt: belt.price_scale=tune.price

func set_level(value:int):
 level=clampi(value,0,2) as Level
 tune=TUNING[level]
 if not assault: return
 boss_max=ASSAULT_BOSS_HP*tune.boss*(LEAN[0] if fierce else 1.0)
 belt.price_scale=tune.price
 belt.advance(time,recruits)
 sync_targets()

func set_assault(on:bool):
 assault=on
 stages=3 if on else 1
 hazards=on
 fierce=on
 boss_max=ASSAULT_BOSS_HP*LEAN[0] if on else BOSS_HP
 strike_time=FIERCE_TIME[0] if on else STRIKE_TIME
 if belt: belt.scaled=on

# --- the calm before ---------------------------------------------------------
# A run opens without enemies. First she runs onto her weapon, then she takes
# a power-up or two from the belts in peace. Only then do they come. Nothing
# is explained: the road itself shows how it works.
enum Opening { NONE, BARE, CALM }
const WEAPON_SPOT:=Vector2(352,640) # ahead and to the side, so she does not hide it
const WEAPON_REACH:=62.0
const TAKE:=2 # power-ups that end the calm at once
const PATIENCE:=6.0 # after the first one
const LONGEST:=22.0 # and at the latest, once she is armed
var opening:=Opening.NONE
var opened_as:=Opening.NONE
var prologue:=0.0 # how long the calm lasted; the enemies' clock starts after it
var armed_at:=-10.0
var taken:=0
var taken_at:=0.0

# Call before the first tick.
func open_run(bare:bool):
 opening=Opening.BARE if bare else Opening.CALM
 opened_as=opening
 armed_at=-10.0 if bare else time

func bare()->bool: return opening==Opening.BARE

# She walks in, strikes a pose and says her line, and only then is she yours. The
# belts stay empty until she has her weapon (Stephen, December 30). A new rule,
# so old recordings go on without it.
var walks_in:=false
const WALK_IN:=1.55
const POSE_TIME:=1.95
const BELTS_AFTER:=.5
func entering()->bool: return walks_in and bare() and prologue<WALK_IN+POSE_TIME
func belts_wait()->bool: return walks_in and opened_as==Opening.BARE and stage==0 and (bare() or time-armed_at<BELTS_AFTER)

func tick_opening(dt:float):
 prologue+=dt
 boss_at+=dt
 if bare():
  if not entering() and on_spot(WEAPON_SPOT.x,WEAPON_SPOT.y,WEAPON_REACH):
   opening=Opening.CALM
   armed_at=time
   volley=.25
  return
 if taken>=TAKE and time-taken_at>.8 or taken>0 and time-taken_at>PATIENCE or time-armed_at>LONGEST: opening=Opening.NONE

# Fire needed to drop one raider, rising to about 2.4 in the final wave.
func toughness()->float:
 if not assault: return 1.0
 return 1+tune.tough*((ripe(time-prologue) if slow else time)/TOUGH_SPAN if stage==0 else 1.3+.8*(stage-1)+ripe(maxf(0,time-stage_from))/TOUGH_SPAN)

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
var impact_ids:=PackedInt32Array()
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
 impact_ids.resize(MAX_TRACERS)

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
 var index:=first_id+i-repulse_first
 if index<0 or index>=repulse_offsets.size(): return y
 # Only presentation is spread. Rejoin the simulation before the two-second alert.
 var offset:=repulse_offsets[index]
 var spread:=offset.y*clampf((LINE-2*MARCH_SPEED-y)/400.0,0,1)
 if boost<=0: return y+spread
 var t:=boost/REPULSE_TIME
 return y+lerpf(spread,offset.x,t*t)

func repel():
 repulse_first=first_id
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

func alive()->int: return threats.size()-head-gone.size()

# Drop fallen raiders once they reach the front of the queue.
func close_gaps():
 while head<threats.size() and gone.has(first_id):
  gone.erase(first_id)
  head+=1
  first_id+=1

func fell_raider(i:int):
 kills+=1
 if i==head:
  head+=1
  first_id+=1
 else: gone[first_id+i-head]=true

func stand()->float: return stand_x if stand_x<INF else 74.0+196*lane

# The road spans the raiders' columns, so her place on it picks a column.
func beam_x()->float:
 var at:=goal_x if reticle() and goal_x<INF else stand()
 return 270+clampf((at-270)/132.0,-1,1)*72

func set_manual(on:bool): manual=on

# The reticle: a column that comes from where she is heading, and a row up the
# road. Without one, aim falls back to the column she stands in.
const RETICLE_FAR:=300.0
const RETICLE_NEAR:=590.0
const RETICLE_REACH:=74.0
var goal_x:=INF
var aim_row:=-1.0
func reticle()->bool: return manual and aim_row>0

func in_reticle(i:int,wide:float)->bool:
 return absf(threats[i]-aim_row)<=RETICLE_REACH and absf(enemy_x(first_id+i-head,true)-beam_x())<=wide

# Losses from a blast. A commander without a squad takes the hit herself.
# at_x is where it landed, in the commander's own coordinates. The view uses
# it to pick which soldiers are thrown.
var hit_x:=270.0
func hurt(count:int,at_x:float):
 if shielded: return
 hit_x=at_x
 if recruits>0:
  var loss:=mini(recruits,ceili(count*powers.loss_scale()))
  recruits-=loss
  casualties+=loss
  rail_time=0
 else:
  if not invincible: health-=1
  wounds+=1
  if health<=0: fall()

# A hornet's bomb: soldiers only, never a life, and the last one stays.
func bombed(count:int,at_x:float)->int:
 if shielded: return 0
 hit_x=at_x
 var loss:=mini(maxi(0,recruits-1),ceili(count*powers.loss_scale()))
 recruits-=loss
 casualties+=loss
 return loss

# DEV, Invincible: she loses soldiers, never a life (Stephen, for his little son).
var invincible:=false
# DEV, No defeat: she can lose everything but the last life.
var unbeaten:=false
# After what would have been the last blow nothing can touch her until she has
# a squad again. Then the next last blow starts it over.
var shielded:=false
const SQUAD_BACK:=12
func fall():
 if unbeaten:
  health=1
  shielded=recruits<SQUAD_BACK
 else: result="Vega fell"

# CONTINUE (Stephen, January 1): "you should get back up from where you died and keep playing the same wave at the same
# spot where you died." The battle has stood still since the blow. She is whole again, a handful of soldiers is with her,
# whoever was upon her is blown away, and for a moment nothing can touch her. Dying is no drama, but it costs: "getting a
# Continue screen seriously hurts your overall score for the run." Half of it, every time.
var continues:=0
var spared_until:=-1.0
const SPARED:=3.5
const HELP:=12
const ELBOW_ROOM:=300.0
func after_continue()->int: return score()/2
func get_up():
 if result=="" or result=="Bridge secured": return
 banked-=score()-after_continue()
 continues+=1
 result=""
 health=5
 recruits=mini(cap(),maxi(recruits,HELP))
 shielded=true
 spared_until=time+SPARED
 crowded=true
 flash=0.0
 # What the last blow did was shown when she fell, it does not hang over the road while she gets up.
 casualties=0
 wounds=0
 gained=0
 bonus=""
 opened=false
 if ward==Ward.SIGHTS:
  ward=Ward.UP
  keep_ward()
 if boss>0:
  special_on=false
  coming=false
  strike_left=0
  # The blow that felled her is long over, he stands there and waits.
  special_at=minf(special_at,time-3)
  special_end=minf(special_end,time-3)
  last_strike=minf(last_strike,time-3)
  lull=maxf(lull,SPARED*.6)

# With her first shot when the battle goes on, not before: until she stands, they stand as well.
var crowded:=false
func make_room():
 crowded=false
 var taken:=0
 for i in range(head,threats.size()):
  if threats[i]<LINE-ELBOW_ROOM: break
  if gone.has(first_id+i-head): continue
  gone[first_id+i-head]=true
  taken+=1
 for foe in foes.active:
  foes.burst(3 if foe.kind==Foes.Kind.WALKER else 2,foe.x,foe.y,time,false)
  taken+=1
 foes.active.clear()
 foes.shells.clear()
 # They are gone, but she gets no points for them.
 kills+=taken
 kills_banked+=taken
 close_gaps()

func wound():
 if result!="" or wounds>0 or shielded: return
 if not invincible: health-=1
 wounds+=1
 if health<=0: fall()

func foe_value(share:float,extra:int)->int: return ceili((extra+recruits*share)*tune.strike)

func tick_foes(dt:float):
 if not has_killers(): return
 if stage==0 and foes.next_runner==INF: foes.begin(prologue+(SLOW_KILLERS if slow else EARLY_KILLERS),killer_pace())
 while not foes.blasts.is_empty() and time-foes.blasts[0].at>1.2: foes.blasts.pop_front()
 if boss>0 or time>=boss_at-3:
  # A boss has the deck to itself.
  if boss>0 and not foes.active.is_empty():
   for foe in foes.active: foes.burst(3 if foe.kind==Foes.Kind.WALKER else 2,foe.x,foe.y,time,false)
   foes.active.clear()
 else:
  var rate:=shot_damage()/shot_interval()
  if time>=foes.next_walker:
   foes.next_walker+=Foes.WALKER_GAP*killer_pace()*(tune.mortar if fierce else 1.0)
   foes.enlist(Foes.Kind.WALKER,time,roundi(rate*(1.9 if fierce else 1.5)))
  if time>=foes.next_runner:
   if fierce:
    # Which lane comes from the count alone, so a replay sees the same ones.
    # Never the same lane twice in a row: she has to move.
    foes.next_runner+=Foes.RUSH_GAP*killer_pace()*tune.rush
    rushes+=1
    rush_lane=(rush_lane+1+hash([stage,rushes,level])%2)%3
    foes.enlist(Foes.Kind.RUNNER,time,roundi(rate*.30),115.0,rush_lane)
    if rushes%Foes.PAIR_EVERY==0 and level>0: foes.enlist(Foes.Kind.RUNNER,time-.0001,roundi(rate*.22),115.0,(rush_lane+1+rushes/Foes.PAIR_EVERY%2)%3)
   else:
    foes.next_runner+=Foes.RUNNER_GAP*killer_pace()
    foes.enlist(Foes.Kind.RUNNER,time,roundi(rate*.34),threats[head] if head<threats.size() else 330.0)
 for foe:Foes.Foe in foes.active.duplicate():
  if foe.kind==Foes.Kind.WALKER:
   foe.y=minf(Foes.HOLD_Y,foe.y+dt*MARCH_SPEED)
   # One danger at a time: no shells just before or during an obstacle.
   if obstacle_ahead() or fierce and hazards and obstacle_stage<stage and time>boss_at-OBSTACLE_AT-Foes.SHELL_TIME: foe.fire_at=maxf(foe.fire_at,time+.8)
   if time>=foe.fire_at and time<boss_at-3:
    foe.fire_at=time+Foes.RELOAD*tune.pace
    var shell:=Foes.Shell.new()
    shell.from=Vector2(foe.x,foe.y)
    shell.x=stand()
    shell.y=stand_y
    shell.fired=time
    shell.lands=time+Foes.SHELL_TIME
    foes.shells.append(shell)
  else:
   foe.y+=dt*Foes.RUN_SPEED
   if foe.y>=Foes.BURST_Y:
    foes.active.erase(foe)
    foes.burst(1,foe.x,foe.y,time,true)
    var beside:=absf(270+(foe.x-270)*132.0/72-stand())<58
    # Runners tear a real hole into the squad. Without a squad only whoever
    # stands in his lane has something to lose.
    if payout:
     if recruits>0 or beside: hurt(foe_value(.20,6),270+(foe.x-270)*132.0/72)
    else: hurt(foe_value(.12,3),270+(foe.x-270)*132.0/72)
    if fierce and beside and wounds==0: wound()
 for shell:Foes.Shell in foes.shells.duplicate():
  if time<shell.lands: continue
  foes.shells.erase(shell)
  var close:=on_spot(shell.x,shell.y,Foes.RADIUS)
  if not close: evaded_at=time
  foes.burst(0,shell.x,shell.y,time,close)
  if fierce:
   # Shrapnel always finds someone. A direct hit also wounds the commander.
   if recruits>0 or close or not payout: hurt(foe_value(.13 if close else .05,3),shell.x)
   if close and recruits+casualties>0: wound()
  elif close: hurt(foe_value(.16,4),shell.x)

# Auto fire deals with the nearest danger. Aimed fire takes what is in the beam.
# Enemies that hang back are out of auto fire's reach. A tap marks one, and
# everyone fires on it until it falls or a second tap lets it go.
var marked:=-1
var waiting_mark:=-1 # the one she was on before a runner cut in
static func hangs_back(foe:Foes.Foe)->bool: return foe.kind==Foes.Kind.WALKER
# Everyone who kills soldiers on his own has to be tapped. A runner also needs
# her on his lane: the tap sends her there.
static func special_foe(foe:Foes.Foe)->bool: return foe.kind in [Foes.Kind.WALKER,Foes.Kind.RUNNER]
static func can_mark(foe:Foes.Foe)->bool: return special_foe(foe) and foe.y>=(MARK_FROM if hangs_back(foe) else RUNNER_FROM)

func mark(index:int):
 if index==BOSS_TAP:
  if taps_boss and boss>0: boss_locked=true
  return
 if showy and index==HURRY:
  hurry()
  return
 if elites and index>=heavies.TAP and index<heavies.TAP+2:
  heavies.volley(self,index-heavies.TAP)
  return
 if hires and index>=barracks.TAP and index<barracks.TAP+3:
  barracks.tap(self,index-barracks.TAP)
  return
 if squadrons and index>=squadron.TAP and index<squadron.TAP+5:
  squadron.hit(self,index-squadron.TAP)
  return
 if index>=PLACES and index<RELEASE and aiming():
  poke(index-PLACES)
  return
 if index==RELEASE:
  marked=-1
  waiting_mark=-1
 if index>=PICK and index<RELEASE:
  # A tapped power-up: the guns let go of everyone else.
  marked=-1
  waiting_mark=-1
  if belt: belt.choose((index-PICK)/PICK_ROW*2,(index-PICK)%PICK_ROW)
  return
 if index<0 or index>=foes.active.size(): return
 var foe:Foes.Foe=foes.active[index]
 if not can_mark(foe): return
 if not hangs_back(foe):
  # Only a mortar is worth going back to.
  var now:=marked_foe()
  if now and hangs_back(now): waiting_mark=marked
 else: waiting_mark=-1
 marked=foe.id

var rushes:=0
var rush_lane:=1
# A runner only falls to someone standing on its lane.
func lined_up(foe:Foes.Foe)->bool: return absf(stand()-Foes.lane_at(foe.x))<=Foes.LINED_UP
const MARK_FROM:=175.0
const RUNNER_FROM:=118.0
const OVER_FROM:=165.0 # where overdrive reaches a runner
# Stored in a recording when a tap on the front line calls everyone back.
const RELEASE:=254
# From here on it is a power-up: its place in the lane, the right lane after the left.
const PICK:=150
const PICK_ROW:=50
func marked_foe()->Foes.Foe:
 if marked<0: return null
 for foe:Foes.Foe in foes.active:
  if foe.id==marked: return foe
 marked=-1
 if waiting_mark>=0:
  marked=waiting_mark
  waiting_mark=-1
  return marked_foe()
 return null

func pick_foe()->Foes.Foe:
 if fierce:
  var chosen:=marked_foe()
  if chosen and (hangs_back(chosen) or lined_up(chosen)): return chosen
 if foes.active.is_empty() or aim_lane()!=1: return null
 var best:Foes.Foe=null
 for foe:Foes.Foe in foes.active:
  if fierce and special_foe(foe): continue
  if manual:
   if absf(foe.x-beam_x())>Foes.BEAM+4: continue
  elif foe.kind==Foes.Kind.WALKER and head<threats.size() and threats[head]>LINE-190: continue
  if foe.y<200: continue
  if best==null or foe.kind>best.kind or (foe.kind==best.kind and foe.y>best.y): best=foe
 return best

func strike_foe(foe:Foes.Foe,damage:int):
 aimed_foe=foe
 foe.hp-=damage
 foe.hit_at=time
 target=foe.y
 if foe.hp>0: return
 foes.active.erase(foe)
 kills+=1
 if foe.kind==Foes.Kind.WALKER:
  foes.burst(3,foe.x,foe.y,time,false)
  tank_fell(foe)
  return
 foes.burst(2,foe.x,foe.y,time,false)
 var taken:=0
 for i in range(head,threats.size()):
  if threats[i]<foe.y-62 or taken>=18: break
  if threats[i]>foe.y+62 or gone.has(first_id+i-head): continue
  if absf(enemy_x(first_id+i-head,true)-foe.x)>44: continue
  gone[first_id+i-head]=true
  taken+=1
 kills+=taken
 close_gaps()

# Nyx's black hole. It flies up the road, drags the horde into one ball and
# goes off: most of the ball is crushed, the rest and the boss are hurled
# back, and whatever is left on the road takes more damage for a while.
const PAIN:=.006 # charge for each soldier lost
const PAIN_LIFE:=.15 # and for a life
const WELL_ROW:=395.0
const WELL_LAND:=.70 # the ball's flight from her cannon
const WELL_BLAST:=3.9
const WELL_CRUSH:=.92 # share of the caught raiders that dies
const WELL_MOST:=420
const WELL_PUSH:=260.0
const WELL_BITE:=.10 # of the boss's full health
const WEAK_TIME:=6.0
const WEAK:=1.25
var well_at:=-10.0
var blast_at:=-10.0
# Her gun draws the power in first (Stephen, December 29). A new rule, so old
# recordings go on without it.
const WELL_BREW:=2.0
var brews:=false
var wears:=false # the barricade loses strength by itself
var brew_at:=-10.0
func brewing()->bool: return brew_at>=0 and time-brew_at<WELL_BREW
func well_open()->bool: return fierce and time-well_at<WELL_BLAST and time>=well_at
func weak()->bool: return time-blast_at<WEAK_TIME and time>=blast_at

func open_well():
 well_at=time
 charge=0
 # Whatever the boss was winding up falls apart.
 interrupted_strike=strike_left
 strike_left=0
 special_on=false
 if special:
  special.phase=AttackCycle.Phase.RECOVERY
  special.zones.clear()
  special.ready()
 foes.shells.clear()

func tick_well(dt:float):
 if brew_at>=0 and time+dt-brew_at>=WELL_BREW:
  brew_at=-10.0
  if not is_down(): open_well()
 if not well_open(): return
 if time-well_at<WELL_LAND: return
 # The line turns round and slides into the hole without changing its order.
 var pull:=1-exp(-dt*4.2)
 var limit:=INF
 var n:=threats.size()-head
 for k in n:
  var i:=head+k
  var y:=threats[i]
  y=lerpf(y,WELL_ROW+26-52*minf(1,k/90.0),pull)
  y=minf(y,limit)
  threats[i]=y
  limit=y
 for foe in foes.active:
  if foe.kind==Foes.Kind.RUNNER: foe.y=lerpf(foe.y,WELL_ROW,pull)
 if time+dt-well_at>=WELL_BLAST: burst_well()

func burst_well():
 blast_at=time
 well_at=-10.0
 var caught:=[]
 for i in range(head,threats.size()):
  if threats[i]<WELL_ROW-90: break
  if not gone.has(first_id+i-head): caught.append(first_id+i-head)
 var taken:=mini(WELL_MOST,ceili(caught.size()*WELL_CRUSH))
 # Spread through the ball, so survivors fly out of every part of it.
 for k in taken: gone[caught[int(k*caught.size()/float(taken))]]=true
 kills+=taken
 close_gaps()
 for foe in foes.active.duplicate():
  if foe.kind==Foes.Kind.RUNNER:
   foes.active.erase(foe)
   foes.burst(2,foe.x,foe.y,time,false)
   kills+=1
 repel()
 boss_push=0.0
 push_time=time
 if boss>0:
  boss_push=clampf(boss_y-BOSS_START,0,WELL_PUSH)
  boss_y=maxf(BOSS_START,boss_y-WELL_PUSH)
  # It never lands the last blow.
  if not armored(): boss=maxf(1,boss-boss_max*WELL_BITE)
 boost=REPULSE_TIME
 if belt: sync_targets()

# A special move is played to its end before the boss comes: his clock stands still for it, belts and horde go on
# (Stephen, January 1, 205: he came out during a black hole, and camera and picture fought over the screen).
# And while he walks in, a special move waits until he stands. Older recordings keep their old order.
var orderly:=false
const BOSS_WAITS:=8.0 # so long before him everything is still as in the battle: belts open, no count, no quiet
func special_runs()->bool: return boost>0 or brewing() or well_open()
# He waits for ONE move, not for the next one as well: with two Overcharges on easy it is full again after ten seconds, he waited thirteen,
# and whoever fired at every chance never met him while the horde grew without end (January 2, found by a careless test player in the real
# game's setup, a hint of Ember's). What is tapped after that is kept and fires as soon as he stands.
var punctual:=false
var has_waited:=false
func boss_enters()->bool:
 if not orderly or not fierce or go_soon: return false
 if punctual and has_waited and boss<=0 and time<boss_at and boss_at-time<=BOSS_WAITS+.1 and not special_runs(): return true
 return time>=boss_at-.6 and time<boss_at+1.5
func hold_boss(dt:float):
 if orderly and boss<=0 and special_runs() and time<boss_at and time+BOSS_WAITS>boss_at:
  boss_at=maxf(boss_at+dt,time+BOSS_WAITS)
  has_waited=true

func activate():
 if boss_enters(): return
 if result == "" and charge >= 1:
  if rally and boss>0 and belt and not is_down(): belt.rescue(time,RESCUE_LONG[level])
  if hero == Hero.VEGA:
   boost = OVERDRIVE_TIME
  elif fierce:
   if brews: brew_at=time
   else: open_well()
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

# A trap goes off: under her fire, or because it rolled into her.
func spring(item,at_lane:int):
 var at:=74.0+196*at_lane
 item.hp=0
 trap_hit=time
 foes.burst(5 if item.deadly else 4,at,item.y,time,true)
 hurt(item.cost,at)
 if not mild and (item.deadly or item.bites) and recruits+casualties>0: wound()

func hit_pickup(damage:int):
 var item:=belt.hit(fired_lane,damage,time)
 if item.trap:
  if item.hp==0: spring(item,fired_lane)
  sync_targets()
  return
 if item.hp==0 and opening!=Opening.NONE:
  taken+=1
  taken_at=time
 if item.hp==0 and item.gem:
  scored=item.points()
  bonus_points+=scored
 elif item.hp==0:
  var before:=recruits
  recruits=item.total(before,cap())
  if item.special>=0: heavies.join(self,item.special)
  gained=recruits-before
  item.gave=gained # so many run to her, and the first takes the first free place
  item.stood=before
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
 if belt: return belt.focus[2].total(recruits,cap()) if belt.focus[2] else recruits
 return mini(256,recruits+33 if reward()=="+33" else recruits*2)

# A full squad once ended all shopping. Now the lanes pay score instead.
func full()->bool: return recruits==256 and not fierce

func aim_lane() -> int:
 if fierce and marked>=0 and marked_foe(): return 1
 return 1 if full() or (belt and lane!=1 and not belt.focus[lane]) else lane

func charge_rail(dt:float):
 if not rails_enabled or rails==MAX_RAILS: return
 # Score lanes replaced the rail bonus for a full squad.
 if recruits<256 or fierce:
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
 if weak(): damage=roundi(damage*WEAK)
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
 if eta<=reserve or boss_countdown()>0 or boss>0 or recruits>=cap() or not cache_total():
  return CacheWindow.DEFEND
 var gaps:=ceili(float(cache_hp)/shot_damage())-1
 if belt and belt.focus[2] and belt.focus[2].trap: return CacheWindow.DEFEND
 var fast:=0
 if hero==Hero.VEGA and boost>volley:
  fast=mini(gaps,floori((boost-volley)/shot_interval()))
 var duration:=volley+fast*shot_interval()+(gaps-fast)/(3.0 if hero==Hero.NYX else 6.0)
 return CacheWindow.FINISH if duration+3.0<eta else CacheWindow.CHIP

# The Dreadnought towers over the raiders, so it can be hit at any distance.
func has_target()->bool:
 # Everyone holds their fire: he does not move any more.
 if hushed() or aiming(): return false
 if is_down() or warded and armored(): return true
 if armored() and aim_lane()==1 and head>=threats.size() and foes.active.is_empty(): return false
 # She fires as soon as anyone is on the bridge. Rounds that fall short do no harm.
 if fierce and (head<threats.size() or not foes.active.is_empty()): return true
 if fierce and marked_foe(): return true
 if reticle() and aim_lane()==1 and first_marked()>=0: return true
 if aim_lane()==1 and pick_foe(): return true
 if aim_lane()!=1 or boss>0 and on_boss() or engage_y<=0: return true
 return head<threats.size() and threats[head]>=engage_y

# Index of the first raider standing in the laser, or -1.
func first_marked()->int:
 var wide:=Foes.BEAM*powers.beam_scale()
 for i in range(head,threats.size()):
  if threats[i]<maxf(RETICLE_FAR,aim_row-RETICLE_REACH): return -1
  if not gone.has(first_id+i-head) and in_reticle(i,wide): return i
 return -1

func in_beam()->int:
 var line:=beam_x()
 var wide:=Foes.BEAM*powers.beam_scale()
 for i in range(head,threats.size()):
  if threats[i]<engage_y: return -1
  var id:=first_id+i-head
  if not gone.has(id) and absf(enemy_x(id,true)-line)<=wide: return i
 return -1

func shoot():
 aimed_foe=null
 # A round straight up the road also takes a drone out of the air.
 if special_on and special.intercept(stand()): drone_down=time
 var damage:=shot_damage()
 shot_number += 1
 firing_squad = recruits
 flash = FLASH_TIME
 fired_lane = 1 if is_down() else aim_lane()
 impact_count = 0
 boss_damage = 0
 target = 327
 if manual: damage=roundi(damage*Foes.STEADY)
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
 elif pick_foe():
  strike_foe(pick_foe(),damage)
 else:
  target = threats[head] if head < threats.size() and threats[head]>=engage_y else boss_y if boss > 0 else 115.0
  # Raiders are ordered front to back. Stop at the first one out of range.
  var hit := 0
  var reach:=maxi(1,floori(damage*powers.reach_scale()*((RAILGUN*(PIERCE if fierce else 1.0)) if stages>2 and hero==Hero.NYX else 1.0)/toughness()))
  var line:=beam_x()
  var wide:=Foes.BEAM*powers.beam_scale()
  var i:=head
  # Whatever sits under the reticle falls first, at longer range than usual.
  if reticle():
   while hit<reach and i<threats.size() and threats[i]>=maxf(RETICLE_FAR,aim_row-RETICLE_REACH):
    if not gone.has(first_id+i-head) and in_reticle(i,wide):
     if hit<MAX_TRACERS:
      impact_ids[hit]=first_id+i-head
      impact_y[hit]=enemy_y(i-head)
     fell_raider(i)
     hit+=1
    i+=1
   i=head
  while hit<reach and i<threats.size() and threats[i]>=engage_y:
   var id:=first_id+i-head
   if gone.has(id) or (manual and absf(enemy_x(id,true)-line)>wide):
    i+=1
    continue
   if hit<MAX_TRACERS:
    impact_ids[hit]=id
    impact_y[hit]=enemy_y(i-head)
   # Felling the front raider moves the head up to the next index.
   fell_raider(i)
   hit+=1
   i+=1
  # Allies spend what the beam leaves over on whoever is closest.
  if manual and hit<reach:
   var spare:=ceili((reach-hit)*.6)
   i=head
   while spare>0 and i<threats.size() and threats[i]>=engage_y:
    if gone.has(first_id+i-head):
     i+=1
     continue
    if hit<MAX_TRACERS:
     impact_ids[hit]=first_id+i-head
     impact_y[hit]=enemy_y(i-head)
    fell_raider(i)
    hit+=1
    spare-=1
    i+=1
  impact_count=hit
  close_gaps()
  damage = maxi(0,damage-ceili(hit*toughness())) if assault else damage-hit
  if boss > 0 and on_boss() and not is_down() and not armored():
   damage+=roundi(damage*rails*RAIL_PERCENT/100.0)
   # Her railgun pierces boss armor, making up for a skill without damage.
   if stages>1 and hero==Hero.NYX: damage=roundi(damage*RAILGUN)
   if hazards: damage=roundi(damage*powers.boss_scale())
   if rolling(): damage=roundi(damage*EXPOSED)
   if warded and swords() and ward==Ward.UP: damage=ceili(damage*GRAZE)
   if beaten_back(): damage=maxi(1,ceili(damage*KNEEL_HURT))
   boss_damage=mini(int(boss),damage)
   boss = maxf(0, boss - damage)
   if boss == 0:
    if second_wind and stage==0 and bout==Bout.GUNS: go_down()
    elif stage+1<stages: advance_stage()
    else:
     close_wave()
     result = "Bridge secured"
     if fierce:
      # Nothing is left on the bridge but her and her squad.
      threats.clear()
      gone.clear()
      head=0
      foes=Foes.new()
      belt.set_empty(true)

func tick(dt: float):
 if result != "":
  return
 gained=0
 scored=0
 bonus=""
 opened=false
 casualties=0
 wounds=0
 # Her first shot clears the front, or else half a second: nobody bursts before somebody has fired.
 if crowded and (flash>0 or time>=spared_until-SPARED+.5): make_room()
 if shielded and time>=spared_until and (recruits>=SQUAD_BACK or not unbeaten): shielded=false
 if warded and swords():
  tick_ward(dt)
  # Under the film the battle stands still.
  if dueling(): return
  if aiming(): dt*=SLOW
 time += dt
 hold_boss(dt)
 if patient:
  var shut:=chest_age()
  if shut>=CHEST_OPENS-.02 and shut<CHEST_OPENS:
   skip(-dt)
   chest_held+=dt
  elif shut<CHEST_LANDS: chest_held=0
 if opening!=Opening.NONE: tick_opening(dt)
 if not bare(): charge = minf(1, charge + dt * powers.charge_scale() * filling() / CHARGE_TIME)
 if belt:
  # Closed early enough that the last soldiers roll past before he arrives.
  if fierce:
   belt.aid=mini(FEW_AID[level],tune.aid) if rally and boss>0 and recruits<FEW_LEFT[level] else tune.aid
   belt.no_heal=rally and level!=Level.EASY
   belt.set_closed(time>=boss_at-BELT_CLEAR)
   belt.most=cap()
   belt.mixed=true
   belt.set_maxed(recruits>=cap())
   # Easy keeps the first wave free of traps. Later ones see very few.
   belt.peaceful=level==Level.EASY and stage==0
   belt.set_empty(stage>0 and time<stage_from-REFILL or is_down() or belts_wait())
  if slow:
   var from:=prologue if stage==0 else stage_from
   belt.thin_out(SPARSE[mini(stage,2)],from,from+wave_length()*FULL_BELTS)
  belt.bites=bites
  belt.mild=mild
  belt.share=powers.trap_share()
  belt.advance(time,recruits)
  if bites:
   for side in [0,2]:
    if absf(stand()-(74.0+196*side))<70:
     var trap=belt.biter(side)
     if trap: spring(trap,side)
  sync_targets()
 charge_rail(dt)
 flash -= dt
 boost = maxf(0, boost - dt)
 if opening!=Opening.NONE: pass
 elif time < boss_at:
  var age0:=ripe(time-prologue)
  if stage==0: wave += dt * (3.0 + age0 * 1.2 + maxf(0, sin(age0 * 0.6)) * age0) * (tune.spawn if assault else 1.0)*obstacle_calm()
  elif time>=stage_from:
   var age:=ripe(time-stage_from)
   var warm:=lerpf(.4,1.0,clampf((time-stage_from)/20.0,0,1)) if slow else 1.0
   wave += dt * ((24.0 + 12.0 * (stage - 1))*warm + age * 1.5 + maxf(0, sin(age * 0.7)) * age) * tune.spawn*obstacle_calm()
  while wave >= 1:
   # Behind a barricade the queue can reach back past the gate. Join its end.
   threats.append(minf(115,threats[-1]) if fierce and head<threats.size() else 115.0)
   wave -= 1
 elif boss == 0:
  boss = boss_max
  boss_entry=Vector2i(recruits,rails)
  if go_soon and second_wind:
   go_soon=false
   boss_y=360
   go_down()
 if not well_open() or time-well_at<WELL_LAND:
  for i in range(head,threats.size()): threats[i] += dt * MARCH_SPEED
 if boss > 0:
  if is_down():
   if down_for()>=DOWN_TIME: rise_again()
  elif swords():
   if down_for()>DOWN_TIME+WALKS_AFTER and not well_open(): boss_y=move_toward(boss_y,LINE,WALK*dt)
  elif not well_open() and not kneeling(): boss_y += dt * boss_speed
 tick_well(dt)
 tick_powers(dt)
 if drops: cores.tick(self,dt)
 if elites: heavies.tick(self,dt)
 if squadrons: squadron.tick(self)
 if hires:
  barracks.tick(self)
  belt.inside=barracks.inside if barracks.owned() else Callable()
 # Overdrive or a weapon core: no runner gets past her fire.
 if fair and hero==Hero.VEGA and boost>0 or bites and cores.arm>=0:
  for foe in foes.active.duplicate():
   if foe.kind!=Foes.Kind.RUNNER or foe.y<OVER_FROM: continue
   foes.active.erase(foe)
   foes.burst(2,foe.x,foe.y,time,false)
   kills+=1
   if marked==foe.id: marked=-1
 if opening==Opening.NONE:
  tick_foes(dt)
  tick_obstacle()
 if result!="": return
 volley -= dt
 if bare(): volley=0
 elif volley <= 0:
  if has_target():
   shoot()
   volley += shot_interval()
  else: volley=0 # Ready to fire on the tick a raider comes into range.
 if recruits==256 and rail_lane<0 and rails_enabled and not fierce:
  rail_lane=0 if lane==2 else 2
 while head < threats.size() and threats[head] >= LINE:
  head += 1
  first_id+=1
  passed+=1
  if shielded:
   close_gaps()
   continue
  if time-breach_at>.9:
   breach_count=0
   breach_from=time
  breach_count+=1
  breach_at=time
  close_gaps()
  if recruits > 0:
   rail_time=0
   casualties+=1
   hit_x=stand()
   recruits -= 1
  else:
   wounds+=1
   health -= 1
   if health <= 0:
    fall()
    return
 if head == threats.size():
  threats.clear()
  head = 0
 elif head >= 256 and head*2 >= threats.size():
  threats = threats.slice(head)
  head = 0
 if boss>0 and not is_down() and not well_open() and (boss_y>=LINE or (fierce and time-boss_at>=FIRST_STRIKE)):
  if not last_stand_enabled:
   result = "Boss broke through"
   return
  boss_y=minf(boss_y,LINE)
  if swords() and boss_y<LINE: lull=maxf(lull,.5)
  if fierce and lull>0:
   lull-=dt
   if lull<=0 and coming:
    coming=false
    open_special(only_move==3 and stage==0)
  elif fierce and special_on: tick_special()
  elif fierce and preview and only_move>=0 and (stage==0 or grown()): open_special(only_move==3 and stage==0)
  elif fierce and swords(): open_melee()
  elif fierce and stage==0: open_special(true)
  elif strike_left<=0:
   if fierce: strike_time=strike_pace()
   strike_left=strike_time
   mark_x=stand()
   mark_y=stand_y
   strike_lane=lane
   if stage==Boss.THRESHER: choose_gap()
  else:
   strike_left-=dt
   if strike_left<=.000001:
    var loss:=0 if shielded else strike_loss()
    last_loss=loss
    recruits-=loss
    casualties+=loss
    hit_x=mark_x if stage==Boss.DREADNOUGHT else 74.0+196*strike_lane if stage==Boss.HIVE_QUEEN else (stand()+ (190.0 if gap_x<270 else -190.0))
    rail_time=0
    if struck() and not shielded:
     if not invincible: health-=1
     wounds+=1
    else:
     last_dodge=time
     evaded_at=time
    last_strike=time
    dive_lane=strike_lane
    strike_lane=lane
    last_mark=mark_x
    mark_x=stand()
    mark_y=stand_y
    if fierce: strike_time=strike_pace()
    strike_left=strike_time
    strikes_made+=1
    if fierce and boss>0 and (big_guns() or preview and stage==0 or grown()):
     coming=true
     lull=LULL
     strike_left=0
    if stage==Boss.THRESHER:
     last_gap=gap_x
     choose_gap()
    if health==0: result="Boss broke through"

 # Every blow she takes feeds her power, unless it is already running.
 if fierce and boost<=0 and not well_open(): charge=minf(1,charge+(casualties*PAIN+wounds*PAIN_LIFE)*filling())
 if belt and (casualties or wounds): sync_targets()

# The Dreadnought blankets the deck. The Queen can be sidestepped.
var last_mark:=270.0
# Turns the fierce rules off for older recordings and single-rule tests.
func set_fierce(on:bool):
 fierce=on
 if stage==0 and assault: boss_max=ASSAULT_BOSS_HP*tune.boss*(LEAN[0] if on else 1.0)
 strike_time=FIERCE_TIME[stage] if on else [ASSAULT_STRIKE_TIME,QUEEN_STRIKE_TIME,THRESHER_STRIKE_TIME][stage]

func strike_pace()->float:
 return FIERCE_TIME[stage]*(1.0 if boss_y>=LINE else APPROACH_PACE)*(1.15 if level==Level.EASY else [1.0,.95,.84][level] if swift else 1.0)

func fierce_loss()->int:
 if recruits==0: return 0
 var share:float=FIERCE_HIT[stage] if struck() else FIERCE_MISS[stage]
 if stage==Boss.THRESHER and not struck() and absf(stand()-gap_x)>GAP_HALF: share=(FIERCE_HIT[stage]+FIERCE_MISS[stage])*.5
 return mini(recruits,maxi(FIERCE_LEAST,ceili(recruits*share*tune.strike*powers.loss_scale())))

func struck()->bool:
 if fierce and stage==Boss.DREADNOUGHT: return on_spot(mark_x,mark_y,MARK_HALF)
 if stage==Boss.THRESHER: return absf(stand()-gap_x)>GAP_NEAR
 return stage==0 or lane==strike_lane

func strike_loss()->int:
 if fierce: return fierce_loss()
 if stage==Boss.THRESHER:
  var off:=absf(stand()-gap_x)
  if off<=GAP_HALF: return 0
  return ceili(recruits*(ROLL_HIT if off>GAP_NEAR else ROLL_CLIP)*tune.strike*powers.loss_scale())
 if stage==1: return ceili(recruits*(DIVE_HIT if struck() else DIVE_MISS)*tune.strike*powers.loss_scale())
 return ceili(recruits*(ASSAULT_STRIKE_SHARE*tune.strike*powers.loss_scale() if assault else .25))

func boss_eta() -> float:
 return maxf(0.0,(LINE-boss_y)/boss_speed) if boss>0 else INF

func boss_countdown() -> int:
 return ceili(boss_at-time) if time>=boss_at-5 and time<boss_at else 0

func seconds_to_line() -> float:
 var crowd_time := (LINE-threats[head])/MARCH_SPEED if head<threats.size() else INF
 return maxf(0.0,minf(crowd_time,boss_eta()))
