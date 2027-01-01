extends RefCounted

# A slot is reused only after it has travelled below the viewport.
const ROWS:=10
const ENTRY:=145.0
const PITCH:=110.0
const SPEED:=62.0
const START:=354.0
const DOUBLE:=-1
const HEAL:=-2
const POWER:=-3
const PADS:=[2,1,5,9,3,7,10,4,8,6]
const DRUMS:=[33,12,POWER,24,HEAL,18,40,15,DOUBLE,21]
const ARMOR:=[64,32,44,52,60,42,84,36,96,48]

const GEM_POINTS:=[150,300,500,750,1500]
const GEM_ARMOR:=[5,10,17,27,52]

class Pickup:
 var y:=0.0
 var hp:=0
 var maximum:=0
 var effect:=0
 # A special soldier rides along: 0 laser, 1 mortar.
 var special:=-1
 var blocked:=false
 # A trap costs squad members when shot, and nothing when left alone.
 var trap:=false
 # The worse kind also costs her a life.
 var deadly:=false
 # With a full squad, soldiers have nowhere to go, so the item pays score.
 var gem:=false
 var bites:=false
 var mild:=false
 var cost:=0
 var harm:=1.0
 var skill_percent:=25
 var lap:=-1
 var hit_at:=-10.0
 var broken_at:=-10.0
 # What it brought and how many stood in the squad before, only for show.
 var gave:=0
 var stood:=0

 # Five cuts of gem. A better one pays far more and takes longer to break.
 func tier()->int:
  if effect==DOUBLE: return 4
  if effect<=10: return [0,0,0,0,1,1,2,2,3,3,4][effect]
  return 0 if effect<=15 else 1 if effect<=21 else 2 if effect<=24 else 3 if effect<=33 else 4
 func points()->int: return GEM_POINTS[tier()]

 func caption()->String:
  if gem: return "+%d PTS"%points()
  if trap: return "−%d"%cost if mild or not (deadly or bites) else "−%d  −1 HP"%cost
  if blocked:
   match effect:
    DOUBLE: return "×2 EMPTY"
    HEAL: return "HP FULL"
    POWER: return "SKILL FULL"
  match effect:
   DOUBLE: return "×2"
   HEAL: return "+1 HP"
   POWER: return "+%d%% SKILL"%skill_percent
  return "+%d"%effect

 func total(count:int,most:=256)->int:
  if trap: return maxi(0,count-cost)
  if gem: return count
  return mini(most,count*2 if effect==DOUBLE else count+maxi(0,effect))

var tracks:=[[],[],[]]
var focus:Array[Pickup]=[null,null,null]
var mild:=false # traps cost soldiers only, from a few to very many
const HARM:=[.55,1.0,1.7,.8,2.4,1.3]
# FAIR TRAPS (Stephen, 182: "way too many traps", "unfair and not super fun"). With a full squad every second thing
# on the belts of wave 2 was a trap, often on both sides at once. Now one in trap_every, a little more often for a
# full squad, never two in a row and never on both sides at once. Off for older recordings.
var fairer:=false
const KINDER:=[.5,.8,1.3,.6,2.0,.9]
func between()->int: return maxi(5,trap_every-(2 if maxed else 0))
var last_hit:Pickup
var inside:=Callable() # which packs hold a special soldier
var smart_targets:=true
# Assault rules price each untouched item from the squad's current damage per
# shot, so a snowballing squad never finds rewards at beginner prices. The
# first hit locks the durability shown to the player.
var scaled:=false
var price_scale:=1.0
# Barrels only ride in on laps that begin after this moment.
var traps_from:=INF
# The gun picks the item nearest this row. A reticle can move it.
var prefer_y:=450.0
var traps_until:=INF
var trap_every:=5
var trap_scale:=1.0
const TRAP_SHOTS:=5
static func trap_cost(squad:int,scale:float)->int:
 return clampi(roundi((5+squad*.15)*scale),5,60)

# While a boss is up no soldiers ride in. Health and skill still do.
var closed:=false
var aid:=5
# Upgrades start sparse and grow over the wave. Which ones come is a fixed pattern.
var sparse:=1.0
var sparse_from:=0.0
var sparse_to:=0.0
func thin_out(share_:float,from:float,to:float):
 sparse=share_
 sparse_from=from
 sparse_to=to
func comes(turn:int,seconds:float,effect:int)->bool:
 if sparse>=1: return true
 var u:=clampf((seconds-sparse_from)/maxf(.1,sparse_to-sparse_from),0,1)
 # The small ones first, the big ones later, a doubling last of all.
 var need:=.9 if effect==DOUBLE else 0.0 if effect<=10 else .08 if effect<=15 else .3 if effect<=24 else .6
 if u<need*(1-sparse)/.62: return false
 return (turn*61+17)%100<roundi(lerpf(sparse,1.0,u)*100)
func set_closed(on:bool):
 if closed==on: return
 closed=on
 if on: return
 # Reopening fills the slots that have not reached the open road yet.
 for lane in [0,2]:
  for item:Pickup in tracks[lane]:
   if item.y<215: item.lap=-1

# After a boss falls the belts run empty: the moment is hers.
var empty:=false
func set_empty(on:bool):
 if empty==on: return
 empty=on
 for lane in [0,2]:
  for item:Pickup in tracks[lane]:
   if on:
    item.hp=0
    item.broken_at=-10
   elif item.y<215: item.lap=-1
  select_target(lane)

# A breather in the middle of a boss fight: for a while everything rides in
# again, without traps, and a repair is always among the first.
const RELIEF:=8.0
var relief_until:=-INF
var heal_due:=false
func relief(now:float):
 relief_until=now+RELIEF
 heal_due=not no_heal

# No repairs while a boss is up (Stephen, December 30: medium and hard).
var no_heal:=false
# Her great power calls for troops in the middle of a boss fight. What has not
# reached the open road yet is filled again, so help is there at once.
func rescue(now:float,long:float):
 relief_until=maxf(relief_until,now+long)
 for lane in [0,2]:
  for item:Pickup in tracks[lane]:
   if item.y<215: item.lap=-1

var peaceful:=false # no traps at all
var maxed:=false
var most:=256
# Current rules: two kinds of trap, and they keep coming at full strength.
var mixed:=false
func set_maxed(on:bool):
 if maxed==on: return
 maxed=on
 priced_squad=-1
 for lane in [0,2]:
  for i in ROWS:
   var item:Pickup=tracks[lane][i]
   var fresh:=item.hp==item.maximum
   item.gem=maxed and pays(item)
   if fresh and scaled and item.hp>0: price(item,lane,i,most if maxed else 200)

static func pays(item:Pickup)->bool: return not item.trap and (item.effect>0 or item.effect==DOUBLE)

# Current rules: a trap always costs her a life as well as soldiers, whether it
# is shot or rolls into her. Powers thin them out by a fixed pattern.
var bites:=false
var share:=1.0
const BITE_Y:=690.0
const BITE_DEEP:=36.0
func thinned(turn:int)->bool: return share<1 and (turn*37)%100>=roundi(share*100)

# The trap that has just reached whoever stands in this lane.
func biter(lane:int)->Pickup:
 for item:Pickup in tracks[lane]:
  if item.trap and item.hp>0 and item.y>=BITE_Y and item.y<BITE_Y+BITE_DEEP: return item
 return null

func is_trap(lap:int,i:int,lane:int,seconds:float)->bool:
 if seconds<traps_from or seconds>=traps_until: return false
 if fairer: return (lap*ROWS+i+(between()/2 if lane==2 else 0))%between()==0
 return (lap*ROWS+i+(2 if lane==2 else 0))%trap_every==0
static func armor_scale(squad:int,pad:bool)->float:
 var damage:=1+mini(squad,4)+maxi(0,squad-4)/4
 return .3+damage*(.21 if pad else .14)

func refresh_rewards(squad:int,health:int,charge:float):
 if not smart_targets: return
 for item:Pickup in tracks[2]:
  if item.trap:
   item.blocked=false
   continue
  match item.effect:
   DOUBLE: item.blocked=squad==0 and not item.gem
   HEAL: item.blocked=health>=5
   POWER:
    item.blocked=charge>=1
    item.skill_percent=clampi(roundi((1-charge)*100),1,25)
 select_target(2)

func _init():
 for lane in [0,2]:
  for i in ROWS:
   var item:=Pickup.new()
   item.effect=PADS[i] if lane==0 else DRUMS[i]
   tracks[lane].append(item)
 advance(0,0)

static func position_at(i:int,seconds:float)->float:
 return ENTRY+fposmod(START-ENTRY+PITCH*i+seconds*SPEED,ROWS*PITCH)

# Only untouched slots follow the squad's damage. A lap change always
# initializes the slot, even if the squad and tuning are unchanged.
var priced_squad:=-1
var priced_scale:=0.0
var priced_traps:=0.0

func advance(seconds:float,squad:int):
 var reprice:=scaled and (priced_squad!=squad or priced_scale!=price_scale or priced_traps!=trap_scale)
 priced_squad=squad if scaled else -1
 priced_scale=price_scale
 priced_traps=trap_scale
 for i in ROWS:
  var y:=position_at(i,seconds)
  var lap:=floori((START-ENTRY+PITCH*i+seconds*SPEED)/(ROWS*PITCH))
  for lane in [0,2]:
   var item:Pickup=tracks[lane][i]
   item.y=y
   if item.lap==lap:
    if reprice and item.hp>0 and item.hp==item.maximum: apply_price(item,lane,i,squad)
    continue
   item.lap=lap
   var easing:=seconds<relief_until
   if lane==2 and item.effect==HEAL and i<DRUMS.size() and DRUMS[i]!=HEAL: item.effect=DRUMS[i]
   if easing and heal_due and lane==2:
    item.effect=HEAL
    heal_due=false
   item.trap=is_trap(lap,i,lane,seconds)
   item.deadly=false
   if mixed:
    # A full squad still has to watch what it shoots. Repairs stay honest.
    var turn:=lap*ROWS+i+(3 if lane==2 else 0)
    item.trap=item.trap or not fairer and maxed and turn%maxi(3,trap_every-1)==1
    if item.effect==HEAL or closed or peaceful or easing or thinned(turn): item.trap=false
    item.deadly=item.trap and turn%3==0
    item.bites=item.trap and bites
    item.mild=mild
    item.harm=1.0 if not mild else KINDER[(turn*5+lap)%KINDER.size()] if fairer else HARM[(turn*5+lap)%HARM.size()]
   item.maximum=(1+item.effect*2 if lane==0 else ARMOR[i])
   item.hp=item.maximum if squad<most or maxed else 0
   item.gem=maxed and pays(item)
   # During a boss only the odd one gets through, fewer on harder levels.
   if closed and not easing and (lane==0 or item.effect>0 or item.effect==DOUBLE) and (lap*ROWS+i+lane*2)%aid!=0: item.hp=0
   if closed and no_heal and item.effect==HEAL: item.hp=0
   if not closed and not easing and not item.trap and not comes(lap*ROWS+i+(5 if lane==2 else 0),seconds,item.effect): item.hp=0
   item.special=-1
   if inside.is_valid() and lane==0 and item.hp>0 and not item.trap and not item.gem: item.special=inside.call(lap*ROWS+i)
   item.hit_at=-10
   item.broken_at=-10
   if empty: item.hp=0
   if scaled and item.hp>0: apply_price(item,lane,i,squad)
 for lane in [0,2]: select_target(lane)

func price(item:Pickup,lane:int,i:int,squad:int):
 # Full-squad conversions and developer overrides can price a single
 # slot using a different squad from the last advance.
 priced_squad=-1
 apply_price(item,lane,i,squad)

func apply_price(item:Pickup,lane:int,i:int,squad:int):
 if item.trap:
  # A brief stray burst is forgiven. Standing there is not.
  item.cost=maxi(1,roundi(trap_cost(squad,trap_scale)*(1.25 if item.deadly else 1.0)*item.harm))
  item.maximum=TRAP_SHOTS*(1+mini(squad,4)+maxi(0,squad-4)/4)
  item.hp=item.maximum
  return
 if item.gem:
  item.maximum=maxi(1,roundi(GEM_ARMOR[item.tier()]*armor_scale(squad,true)*price_scale))
  item.hp=item.maximum
  return
 item.maximum=maxi(1,roundi((1+item.effect*2 if lane==0 else ARMOR[i])*armor_scale(squad,lane==0)*price_scale))
 item.hp=item.maximum

# A tapped item comes first, for as long as the gun can reach it.
var chosen:Pickup
func choose(lane:int,i:int):
 if lane not in [0,2] or i<0 or i>=tracks[lane].size(): return
 var item:Pickup=tracks[lane][i]
 chosen=null
 if item.trap or item.blocked or item.hp<=0 or item.y>600: return
 chosen=item
 select_target(lane)

func still_chosen()->bool: return chosen!=null and chosen.hp>0 and not chosen.blocked and not chosen.trap and chosen.y<=600

func select_target(lane:int):
 if still_chosen() and tracks[lane].has(chosen) and chosen.y>=240:
  focus[lane]=chosen
  return
 # Stay on a damaged item through lane switches until it passes the gun.
 var current:=focus[lane]
 if current and not current.blocked and current.hp>0 and current.y<=600: return
 focus[lane]=null
 var best:=INF
 for item:Pickup in tracks[lane]:
  if item.blocked or item.hp<=0 or item.y<240 or item.y>600: continue
  # The gun only reaches a barrel once it rolls up close.
  if item.trap and (item.y<370 or item.y>540): continue
  var distance:=absf(item.y-prefer_y)
  if distance<best:
   best=distance
   focus[lane]=item

func hit(lane:int,damage:int,seconds:float)->Pickup:
 last_hit=focus[lane]
 last_hit.hit_at=seconds
 last_hit.hp=maxi(0,last_hit.hp-damage)
 if last_hit.hp==0:
  last_hit.broken_at=seconds
  select_target(lane)
 return last_hit

func snapshot()->String:
 var values:=PackedStringArray()
 for lane in [0,2]:
  values.append(str(tracks[lane].find(focus[lane])))
  for item:Pickup in tracks[lane]: values.append(str(item.hp))
 return ",".join(values)
