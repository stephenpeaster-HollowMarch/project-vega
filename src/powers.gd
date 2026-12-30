extends RefCounted

# Powers picked at the gates between waves. They last for the run and stack,
# so later waves can simply offer more of them. Add a row to add a power.
enum { BARRICADE, SPREAD, ORBITAL, ARMOR, BREAKER, REINFORCE, OVERCHARGE, DISARM }
const LIST:=[
 {"name":"BARRICADE","hint":"Wall holds the rush","tint":Color("4fe3ff")},
 {"name":"SPREAD SHOT","hint":"Fire hits wider","tint":Color("ffc24a")},
 {"name":"ORBITAL STRIKE","hint":"3 uses","tint":Color("ff6df0")},
 {"name":"ALLY ARMOR","hint":"Lose fewer allies","tint":Color("6aa8ff")},
 {"name":"BOSS BREAKER","hint":"+25% boss damage","tint":Color("ff8a3c"),"strict":Color("ffd04a")},
 {"name":"REINFORCE","hint":"Allies keep joining","tint":Color("6affa0")},
 {"name":"OVERCHARGE","hint":"Skill charges faster","tint":Color("c08bff")},
 {"name":"FEWER TRAPS","hint":"40% fewer traps","tint":Color("c8ff5a")}]
const PRICES:=[75,90,120,60,60,45,45,60]
const STRIKES:=3
const WALL_Y:=585.0
const WALL_HP:=190.0
const WALL_RETURN:=16.0
const WALL_LIFE:=42.0 # seconds it lasts when nobody pushes
const JOIN_TIME:=.7

# Easy has hardly any traps, so there the last one is never offered.
var disarms:=false
# What she already has is not for sale again. An orbital strike is, once it is used up.
var once:=false
func on_sale(power:int)->bool:
 return not once or owned[power]==0 or power==ORBITAL and strikes==0
func choices()->int: return LIST.size() if disarms else DISARM

var owned:=PackedInt32Array()
var offers:=PackedInt32Array()
var strikes:=0
var wall:=0.0
var wall_down_at:=-100.0
var join_in:=JOIN_TIME

func _init():
 owned.resize(LIST.size())

func count(power:int)->int: return owned[power]

# Three different powers. The draw depends only on the run so far, so a
# recording always meets the same gates.
func draw(seed_value:int):
 var rng:=RandomNumberGenerator.new()
 rng.seed=seed_value
 var pool:=range(choices()).filter(on_sale)
 # Should there ever be fewer than three left, the rest may come twice.
 for power in choices():
  if pool.size()>=3: break
  if not pool.has(power): pool.append(power)
 offers.clear()
 for i in 3: offers.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))

# What it costs right now. A second one of the same kind is dearer.
func price(power:int,wave:int)->int:
 return roundi(PRICES[power]*(1+.5*owned[power])*(1.0+.25*maxi(0,wave-1))/5.0)*5

# At least one of the three must be within reach, if anything at all is.
func fair(coins:int,wave:int):
 var best:=-1
 for power in choices():
  if on_sale(power) and (best<0 or price(power,wave)<price(best,wave)): best=power
 for power in offers:
  if price(power,wave)<=coins: return
 if not offers.has(best): offers[0]=best

func take(lane:int)->int:
 var power:=offers[lane]
 owned[power]+=1
 if power==ORBITAL: strikes+=STRIKES
 if power==BARRICADE: wall=WALL_HP*owned[power]
 offers.clear()
 return power

func trap_share()->float: return pow(.6,owned[DISARM])
func loss_scale()->float: return pow(.62,owned[ARMOR])
# A wide volley also lands more rounds on something as big as a boss.
func boss_scale()->float: return 1+.25*owned[BREAKER]+.12*owned[SPREAD]
func charge_scale()->float: return 1+.7*owned[OVERCHARGE]
func reach_scale()->float: return 1+.60*owned[SPREAD]
func beam_scale()->float: return 1+.9*owned[SPREAD]
