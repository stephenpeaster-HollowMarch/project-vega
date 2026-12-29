extends RefCounted

# Damped springs for hair, cloth and body follow-through. They step on battle
# time in fixed slices, so a frozen frame holds every strand in place.
class Spring:
 var at:=Vector3.ZERO
 var speed:=Vector3.ZERO
 var pull:float
 var drag:float
 var limit:float
 func _init(hertz:float,damping:float,most:float):
  pull=pow(TAU*hertz,2)
  drag=2*damping*TAU*hertz
  limit=most
 func step(goal:Vector3,dt:float):
  speed+=((goal-at)*pull-speed*drag)*dt
  at+=speed*dt
  if at.length()>limit:
   at=at.limit_length(limit)
   speed*=.6

const SLICE:=1.0/120
var hair:=Spring.new(1.35,.26,1.35)
var cloth:=Spring.new(2.0,.27,.62)
var soft:=Spring.new(3.3,.24,.085)
var last_time:=-1.0
var last_spot:=Vector3.ZERO
var velocity:=Vector3.ZERO
var lift:=0.0

# spot is a point on the torso in the world. Things trail its velocity and
# overshoot when it stops.
func move(seconds:float,spot:Vector3,kick:float):
 var gap:=seconds-last_time
 if gap==0: return
 if last_time<0 or gap<0 or gap>.5:
  for spring in [hair,cloth,soft]:
   spring.at=Vector3.ZERO
   spring.speed=Vector3.ZERO
  velocity=Vector3.ZERO
  last_spot=spot
  last_time=seconds
  return
 var fresh:=(spot-last_spot)/gap
 var jolt:=(fresh-velocity)
 velocity=velocity.lerp(fresh,1-exp(-gap*22))
 var count:=clampi(roundi(gap/SLICE),1,60)
 # A sudden start, stop, landing or shot shoves the body once, then rings.
 soft.speed-=jolt.limit_length(6)*Vector3(.050,.11,.05)
 soft.speed+=Vector3(0,.10,.16)*kick
 for i in count:
  hair.step(Vector3(-velocity.x*.055,absf(velocity.x)*.010,kick*.10),gap/count)
  cloth.step(Vector3(-velocity.x*.022,0,kick*.05),gap/count)
  soft.step(Vector3(-velocity.x*.0030,-velocity.y*.012,0),gap/count)
 lift=lerpf(lift,clampf(absf(velocity.x)/27.0,0,1),1-exp(-gap*7))
 last_spot=spot
 last_time=seconds
