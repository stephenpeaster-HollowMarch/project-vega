extends RefCounted

# Weapon cores. A big robot that falls throws one onto the road beside her.
# Running over it changes her shots for a while: fire eats the front ranks,
# lightning jumps through the crowd, rockets blow holes into it. Her own gun
# keeps firing. Everything follows the battle clock and the battle's numbers,
# so a recording meets the same cores.
const Foes:=preload("res://src/foes.gd")
enum { FIRE, BOLT, ROCKETS }
const HOLD:=10.0
const FLY:=1.0 # from the robot to the road
const LIE:=9.0
const REACH:=36.0
const SHARE:=[1.1,.45,.55] # what each adds to her squad's firepower
const BEAT:=[.15,.42,.9]
const FLIGHT:=.42 # of a rocket
const SALVO:=5
var serial:=0
var lying:=false
var kind:=FIRE
var at:=Vector2.ZERO # her own coordinates
var from:=Vector2.ZERO # where the robot stood, in the raiders' columns
var dropped_at:=-100.0
var arm:=-1
var armed_at:=-100.0
var next:=0.0
var pool:=0.0
var strikes:=0
var hits:=[] # the last strike, for the eye: columns and rows
var hit_at:=-100.0
var ashes:={} # who the fire took, for the eye only
var flying:=[] # rockets: start, landing, column, row, killed
var lost_at:=-100.0

func fall(b,x:float,y:float):
 if lying or b.boss>0: return
 drop(b,serial%3,x,y)
 serial+=1

func drop(b,what:int,x:float,y:float):
 kind=what
 lying=true
 dropped_at=b.time
 from=Vector2(x,y)
 var here:float=b.stand()
 at=Vector2(clampf(here+(64 if here<=270 else -64),110,430),b.stand_y)

func clear():
 lying=false
 arm=-1
 flying.clear()

func take(b):
 lying=false
 arm=kind
 armed_at=b.time
 next=b.time+.25
 pool=0
 flying.clear()

# The last moments of one that lies there: 1 before it blinks, 0 when it goes.
const FADE:=3.0
func fading(now:float)->float: return clampf((LIE-(now-dropped_at-FLY))/FADE,0,1)
# Counts the blinks, on at even and off at odd ones, three a second at first and seven at the end.
func blink(now:float)->int:
 var t:=FADE*(1-fading(now))
 return int(t*2*(3.0+t*.66))

# It lies straight ahead of her, however far back she stands.
func ahead(b)->bool: return b.stand_y>=at.y and absf(b.stand()-at.x)<=REACH

func left(now:float)->float: return clampf(1-(now-armed_at)/HOLD,0,1) if arm>=0 else 0.0

func tick(b,dt:float):
 if lying:
  if b.time-dropped_at>=FLY and (b.on_spot(at.x,at.y,REACH) or b.grabs and ahead(b)): take(b)
  elif b.time-dropped_at>=FLY+LIE:
   lying=false
   lost_at=b.time
 if arm<0: return
 if b.time-armed_at>=HOLD:
  arm=-1
  flying.clear()
  return
 pool=minf(pool+b.shot_damage()*(3 if b.hero==1 else 6)*SHARE[arm]*dt/b.toughness(),60)
 for rocket in flying:
  if rocket[4] or b.time<rocket[1]: continue
  rocket[4]=true
  blow(b,rocket)
 while not flying.is_empty() and b.time-flying[0][1]>.9: flying.pop_front()
 if b.time<next or b.is_down(): return
 next=b.time+BEAT[arm]
 strikes+=1
 if arm==ROCKETS: launch(b)
 elif b.boss>0: scorch(b)
 elif arm==FIRE: burn(b)
 else: jump(b)

func strike(b,ids:Array):
 hits=[]
 hit_at=b.time
 for i in ids: hits.append(Vector2(b.enemy_x(b.first_id+i-b.head,true),b.enemy_y(i-b.head)))
 for i in ids: b.gone[b.first_id+i-b.head]=true
 b.kills+=ids.size()
 b.close_gaps()

# A boss never falls to a core, the last blow belongs to the squad.
func scorch(b):
 hits=[]
 hit_at=b.time
 if not b.armored(): b.boss=maxf(1,b.boss-pool*b.toughness()*.7)
 pool=0

func burn(b):
 var line:float=b.beam_x()
 var ids:=[]
 for i in range(b.head,b.threats.size()):
  if b.threats[i]<300 or ids.size()>=int(pool): break
  var id:int=b.first_id+i-b.head
  if b.gone.has(id) or absf(b.enemy_x(id,true)-line)>64: continue
  ids.append(i)
 pool-=ids.size()
 strike(b,ids)
 if ashes.size()>400: ashes.clear()
 for i in ids: ashes[b.first_id+i-b.head]=true

func jump(b):
 var pick:=[]
 for i in range(b.head,mini(b.threats.size(),b.head+420)):
  if b.threats[i]<235: break
  if not b.gone.has(b.first_id+i-b.head): pick.append(i)
 var many:=mini(int(pool),pick.size())
 if many<1: return
 var ids:=[]
 var shift:=absi(hash([strikes,b.first_id]))%maxi(1,pick.size()/many)
 for k in many: ids.append(pick[mini(pick.size()-1,int(k*pick.size()/float(many))+shift)])
 # Two picks can only meet at the very end of the list.
 var once:=[]
 for i in ids: if once.is_empty() or once[-1]!=i: once.append(i)
 pool-=once.size()
 strike(b,once)

func launch(b):
 for k in SALVO:
  var dice:=absi(hash([strikes,k,b.first_id]))
  var x:=270.0+(k-2)*30+dice%17-8
  var y:=0.0
  if b.boss<=0:
   var front:float=b.threats[b.head] if b.head<b.threats.size() else 330.0
   y=clampf(front-12-dice/17%130,225,LAST)
  flying.append([b.time+k*.05,b.time+k*.05+FLIGHT,x,y,false])
const LAST:=600.0

func blow(b,rocket:Array):
 if b.boss>0:
  scorch(b)
  return
 var ids:=[]
 var most:=ceili(pool/float(SALVO)*1.6)
 for i in range(b.head,b.threats.size()):
  if b.threats[i]<rocket[3]-42 or ids.size()>=most: break
  if b.threats[i]>rocket[3]+42: continue
  var id:int=b.first_id+i-b.head
  if b.gone.has(id) or absf(b.enemy_x(id,true)-rocket[2])>24: continue
  ids.append(i)
 pool=maxf(0,pool-ids.size())
 strike(b,ids)

func snapshot()->String: return "%d:%d:%d:%.2f"%[serial,int(lying),arm,pool]
