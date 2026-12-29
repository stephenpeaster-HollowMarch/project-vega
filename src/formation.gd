extends RefCounted

# Recruits are ordered by distance behind the commander. Their targets
# stay on the deck, with no side slots alongside the commander.
const RANKS:=11
const CAPACITY := 256
const REACH:=194.0
const OLD_REACH:=170.0

static func advance(x:float,lane:int,dt:float,reach:=REACH)->float:
 # Keep the original lane crossing time as the playable area widens.
 return move_toward(x,270+(lane-1)*reach,dt*1450*(reach/OLD_REACH))

var points:=PackedVector2Array()
var slots:=PackedVector2Array()
var phase:=PackedFloat32Array()
var pace:=PackedFloat32Array()
var drift:=PackedFloat32Array()
var revision:=0
var size:=.82
var centers:=PackedFloat32Array()
var speeds:=PackedFloat32Array()
# Fixed-step animation clocks. Changing gait never resamples elapsed match time.
var stride:=PackedFloat32Array()
var jogging:=PackedByteArray()
var occupied:=0
var spans:=PackedFloat32Array()
var belt_stop:=-1.0
var density:=0.0

func _init():
 centers.resize(RANKS)
 centers.fill(270)
 speeds.resize(RANKS)
 stride.resize(RANKS)
 jogging.resize(RANKS)
 var candidates:Array[Vector2]=[]
 for row in RANKS:
  for col in 25:
   candidates.append(Vector2(col-12+.45*(row%2),row))
 # Fill a loose oval, starting close to the hero. Stable ordering keeps
 # existing recruits in place when a bonus arrives or a casualty occurs.
 candidates.sort_custom(func(a,b): return priority(a)<priority(b))
 var radius:=0.0
 for i in CAPACITY:
  var cell:=candidates[i]
  radius=maxf(radius,absf(cell.x))
  spans.append(radius)
  slots.append(cell)
  points.append(Vector2(270+cell.x*12.5,762+cell.y*8.4))
  phase.append(fmod(i*2.4,TAU))
  pace.append(0)
  drift.append(0)

static func priority(cell:Vector2)->float:
 return cell.x*cell.x+pow((cell.y-1.25)*1.32,2)+sin(cell.x*17+cell.y*3)*.92

# One spring per depth band handles large sweeps without expensive
# neighbor searches. Each walker has its own stride, sway and reaction.
func follow(x:float,count:int=0):
 # Only this many have a place of their own. The rest march with them.
 count=mini(count,CAPACITY)
 var previous:=occupied
 occupied=count
 if count==0: return
 if previous==0:
  centers.fill(x)
  speeds.fill(0)
 var packedness:=smoothstep(12,126,count)
 density=move_toward(density,packedness,.026) if previous>0 else packedness
 size=lerpf(.82,.49,density)
 # Open the first few files across the foreground. Recruits added
 # later close ranks progressively, without stacking at the rails.
 var spacing:=minf(34.0,157.0/maxf(1,spans[count-1]))
 spacing=lerpf(spacing,12.5,density)
 for row in RANKS:
  var frequency:=7.7-row*.31
  var pull:=(x-centers[row])*frequency*frequency
  var acceleration:=clampf(pull-1.85*frequency*speeds[row],-1960,1960)
  speeds[row]=clampf(speeds[row]+acceleration/60,-365,365)
  centers[row]+=speeds[row]/60
  var speed:=absf(speeds[row])
  stride[row]=fposmod(stride[row]+(.55+speed*.003)/60,1.0)
  # Separate entry and exit speeds prevent flickering between atlas rows.
  if speed>85: jogging[row]=1
  elif speed<52: jogging[row]=0
 var moving:=previous!=count
 var width:=minf(157,spacing*spans[count-1]+5)
 for i in count:
  var cell:=slots[i]
  var row:=int(cell.y)
  var offset:=cell.x*spacing
  var base:=270+(centers[row]-270)*minf(1,(236-width)/REACH)
  var variation:=sin(i*2.4+1.1)
  var lag:=clampf(speeds[row]*.006,-2.1,2.1)*variation
  var goal_x:=clampf(base+offset+lag+variation*2.7,34,506)
  var goal_y:=minf(846,762+row*lerpf(18.0,8.4,density))+sin(i*15.17)*2.5
  var old:=points[i]
  # New arrivals join from behind, never by flying through the hero.
  if i>=previous: old=Vector2(goal_x,minf(851,goal_y+12+variation*5))
  var step:=Vector2(goal_x,goal_y)-old
  step=step.limit_length(6.2+variation*.45)
  if step.length_squared()<.0004: step=Vector2.ZERO
  points[i]=old+step
  var prior:=pace[i]
  pace[i]=move_toward(prior,minf(1,step.length()*.58),.15)
  drift[i]=move_toward(drift[i],clampf(step.x*.55,-1,1),.19)
  phase[i]=fmod(phase[i]+minf(.56,step.length()*.25),TAU)
  if step!=Vector2.ZERO or prior>0 or drift[i]!=0: moving=true
 if moving: revision+=1

# Preserve the old lane-change calculation for bound-era recordings.
var launch:=270.0
var destination:=270.0
var flight:=1.0
var duration:=.25

func bound(x:float,lane:int,dt:float)->float:
 var target:=270.0+(lane-1)*REACH
 if target!=destination:
  launch=x
  destination=target
  duration=clampf(.10+.15*absf(target-x)/REACH,.12,.4)
  flight=0
 if flight<1:
  flight=minf(1,flight+dt/duration)
  if flight>.99999: flight=1
 return lerpf(launch,destination,smoothstep(0,1,flight))

# A continuous horizontal goal is independent of the three firing zones.
# The simulation clock also drives the gait and the followers' memory.
const RUN_SPEED:=560.0
const MIN_X:=270.0-REACH
const MAX_X:=270.0+REACH
var goal:=270.0
# She also steps up and down the road, a little slower than she runs across.
const HOME:=731.0
const ROW_TOP:=628.0
const ROW_LOW:=790.0
const STEP_SPEED:=330.0
var row:=HOME
var goal_row:=HOME

# nearest: the closest to the horde she may stand right now.
func step(dt:float,nearest:=0.0):
 var next:=move_toward(row,clampf(maxf(goal_row,nearest),ROW_TOP,ROW_LOW),dt*STEP_SPEED)
 if next!=row and effort<.75: effort=move_toward(effort,.75,dt*25)
 row=next

var run_phase:=0.0
var effort:=0.0
var heading:=0.0

func run(x:float,dt:float)->float:
 var next:=move_toward(x,goal,dt*RUN_SPEED)
 var distance:=next-x
 if distance!=0:
  heading=lerpf(heading,signf(distance),minf(1,dt*24))
  run_phase=fmod(run_phase+absf(distance)*TAU/158,TAU)
  effort=move_toward(effort,1,dt*16)
 else:
  effort=move_toward(effort,0,dt*9)
 return next
