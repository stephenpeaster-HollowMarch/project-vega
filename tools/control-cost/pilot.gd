extends RefCounted

# Supply only player choices. The caller runs normal movement and battle ticks.
static func choose(b,x:float)->float:
 if b.bare(): return b.WEAPON_SPOT.x
 var goal:=270.0
 if b.boss>0:
  if b.strike_left>0:
   if b.stage==0 and b.struck(): goal=390 if b.mark_x<270 else 150
   elif b.stage==1 and b.strike_lane==1: goal=76
   elif b.stage==2: goal=b.gap_x
 elif b.time<b.boss_at-1 and b.seconds_to_line()>1.7 and b.powers.offers.is_empty():
  goal=76 if b.recruits<10 else 464
  if b.recruits>=b.cap(): goal=270
  var item=b.belt.focus[0 if goal<138 else 2]
  if item and item.trap: goal=270
 for shell in b.foes.shells:
  if absf(goal-shell.x)<95: goal=270 if goal!=270 else (76 if x<270 else 464)
 return roundf(goal)
