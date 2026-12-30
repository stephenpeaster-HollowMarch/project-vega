extends RefCounted

# Special soldiers (Stephen's sister's idea, December 30). They walk in the
# squad and count as soldiers, but bring their own weapon. His picks: the HEAVY
# LASER holds a steady beam on the strongest enemy, the BACK MORTAR lobs one
# shell at a time over everybody's heads into the rows behind. What they do
# follows the battle clock and the squad's own firepower, so a recording meets
# the same shots.
enum { LASER, MORTAR }
const MOST:=4 # of each kind
# Their everyday shots are worth a little more than a rifleman's (Stephen). What
# really hurts is the special attack all of one kind fire together.
const WORTH:=2.2 # riflemen
const RELOAD:=3.0
const FLIGHT:=1.25
const ROUND:=46.0
const TURN:=.45 # how long a beam needs to swing to its next target
var count:=[0,0]
var joined:=[-100.0,-100.0]
# The beam, for the eye: what it holds, and since when.
enum Aim { NONE, BOSS, FOE, RAIDER }
var aim:=Aim.NONE
var aim_id:=-1
var aim_x:=270.0
var aim_y:=0.0
var held_since:=-100.0
var pool:=0.0
var shells:=[] # fired, lands, column, row, whose, burst, how strong
var next:=[0.0,0.0,0.0,0.0]
var fired:=0

# THE SPECIAL ATTACK (Stephen, December 30): a round icon above UNLEASH fills up
# while they fight. Full, one tap, and all of one kind fire together: a rain of
# shells, or one huge beam that sweeps the road.
const FILL:=24.0 # seconds for one soldier of a kind, faster with more of them
const VOLLEY_SHELLS:=14
const VOLLEY_WORTH:=13.0 # seconds of the whole squad's fire
const SWEEP:=2.7
const SWEEP_IN:=.55 # the beams draw together first
const BROAD:=30.0
const TAP:=140 # how a tap is recorded, with the kind
var charge:=[0.0,0.0]
var volley_at:=[-100.0,-100.0]
var queued:=[] # shells of a volley that still wait in the tubes: when, whose
var swept:=0.0

func ready(kind:int)->bool: return count[kind]>0 and charge[kind]>=1

func volley(b,kind:int):
 if not ready(kind) or b.hushed() or b.aiming() or b.bare(): return
 charge[kind]=0.0
 volley_at[kind]=b.time
 if kind==MORTAR:
  for k in VOLLEY_SHELLS: queued.append([b.time+.12+k*.115,k])
 else: swept=0

func sweeping(now:float)->bool: return now-volley_at[LASER]>=0 and now-volley_at[LASER]<SWEEP
# Where the huge beam points: from one side of the road to the other and back.
func sweep_x(now:float)->float:
 var u:=clampf((now-volley_at[LASER]-SWEEP_IN)/(SWEEP-SWEEP_IN-.25),0,1)
 return 270-78*cos(TAU*u)

func squad_fire(b)->float: return b.shot_damage()*(3 if b.hero==1 else 6)

func specials(b,dt:float):
 for kind in 2:
  if count[kind]>0 and b.time-volley_at[kind]>SWEEP: charge[kind]=minf(1,charge[kind]+dt*(1+.35*(count[kind]-1))/FILL)
 while not queued.is_empty() and b.time>=queued[0][0]:
  var one:Array=queued.pop_front()
  if count[MORTAR]==0: continue
  var k:int=one[1]
  var dice:=absi(hash([k,fired,b.first_id]))
  fired+=1
  var x:=270.0+(k*5%7-3)*24+dice%13-6
  var y:=0.0
  if b.boss<=0:
   var front:float=b.threats[b.head] if b.head<b.threats.size() else 420.0
   y=clampf(front-14-(k*3%VOLLEY_SHELLS)*16-dice/13%12,195,560)
  shells.append([b.time,b.time+FLIGHT,x,y,k%count[MORTAR],false,VOLLEY_WORTH/VOLLEY_SHELLS*squad_fire(b)/maxf(.01,each(b)*RELOAD)])
 if not sweeping(b.time) or b.time-volley_at[LASER]<SWEEP_IN: return
 var power:=squad_fire(b)*VOLLEY_WORTH*dt/(SWEEP-SWEEP_IN)
 if b.boss>0:
  if b.is_down() or b.armored(): return
  b.boss=maxf(1,b.boss-power*.55)
  return
 swept+=power/b.toughness()
 var line:=sweep_x(b.time)
 for foe in b.foes.active.duplicate():
  if absf(foe.x-line)>BROAD+14: continue
  var theirs=b.aimed_foe
  var row:float=b.target
  b.strike_foe(foe,ceili(power*.5))
  b.aimed_foe=theirs
  b.target=row
 var ids:=[]
 for i in range(b.head,b.threats.size()):
  if swept<1 or b.threats[i]<175: break
  var id:int=b.first_id+i-b.head
  if b.gone.has(id) or absf(b.enemy_x(id,true)-line)>BROAD: continue
  ids.append(id)
  swept-=1
 for id in ids: b.gone[id]=true
 b.kills+=ids.size()
 b.close_gaps()

func join(b,kind:int,many:=1):
 for k in many:
  if count[kind]>=MOST or b.recruits>=b.cap(): return
  count[kind]+=1
  b.recruits+=1
  joined[kind]=b.time
  if kind==MORTAR: next[count[kind]-1]=b.time+.6+.7*(count[kind]-1)

func total()->int: return count[0]+count[1]

func clear():
 aim=Aim.NONE
 aim_id=-1
 pool=0
 shells.clear()
 queued.clear()
 volley_at=[-100.0,-100.0]

func tick(b,dt:float):
 # They stand in the middle and fall last.
 while total()>b.recruits: count[MORTAR if count[MORTAR]>0 else LASER]-=1
 for shell in shells:
  if not shell[5] and b.time>=shell[1]: land(b,shell)
 while not shells.is_empty() and b.time-shells[0][1]>1.2: shells.pop_front()
 if total()==0: queued.clear()
 if total()==0 or b.hushed() or b.aiming() or b.bare():
  aim=Aim.NONE
  aim_id=-1
  return
 specials(b,dt)
 if count[LASER]>0 and not sweeping(b.time): burn(b,dt)
 else: aim=Aim.NONE
 for k in count[MORTAR]:
  if b.time>=next[k] and has_work(b):
   next[k]=b.time+RELOAD
   lob(b,k)

# Damage a second that one of them deals.
func each(b)->float: return b.shot_damage()*(3 if b.hero==1 else 6)*WORTH/maxf(b.recruits,8)

func has_work(b)->bool: return b.boss>0 or not b.foes.active.is_empty() or b.head<b.threats.size() and b.threats[b.head]>=200

func hold(b,what:int,id:int,x:float,y:float):
 if aim!=what or aim_id!=id:
  # Working through a row of raiders is one long sweep, no new swing.
  if aim!=what or what!=Aim.RAIDER: held_since=b.time
  aim=what
  aim_id=id
 aim_x=x
 aim_y=y

# The strongest first: a boss, then the big robots, then runners, then whoever
# is closest.
func burn(b,dt:float):
 var power:float=each(b)*count[LASER]
 if b.boss>0:
  hold(b,Aim.BOSS,0,270,b.boss_y)
  if b.time-held_since<TURN or b.armored(): return
  if b.warded and b.swords() and b.ward==b.Ward.UP: power*=b.GRAZE
  b.boss=maxf(1,b.boss-power*dt)
  return
 var best=null
 for foe in b.foes.active:
  if foe.y<190: continue
  if best==null or foe.hp>best.hp: best=foe
 if best!=null:
  hold(b,Aim.FOE,best.id,best.x,best.y)
  if b.time-held_since<TURN: return
  pool+=power*dt*1.6
  var bite:=int(pool)
  if bite<1: return
  pool-=bite
  # It is not the squad's own target, so their tracers stay where they are.
  var theirs=b.aimed_foe
  var row:float=b.target
  b.strike_foe(best,bite)
  b.aimed_foe=theirs
  b.target=row
  return
 for i in range(b.head,b.threats.size()):
  if b.threats[i]<230: break
  var id:int=b.first_id+i-b.head
  if b.gone.has(id): continue
  hold(b,Aim.RAIDER,id,b.enemy_x(id,true),b.enemy_y(i-b.head))
  if b.time-held_since<TURN: return
  pool=minf(pool+power*dt/b.toughness(),6)
  if pool<1: return
  pool-=1
  b.fell_raider(i)
  b.close_gaps()
  return
 aim=Aim.NONE
 aim_id=-1

# Over everybody's heads into the back rows.
func lob(b,whose:int):
 var dice:=absi(hash([fired,b.first_id,7]))
 fired+=1
 var x:=270.0+dice%111-55
 var y:=0.0
 if b.boss<=0:
  var last:=mini(b.threats.size(),b.head+170)
  if b.head<last: y=clampf(b.threats[b.head+int((last-b.head)*(.45+.4*(dice/111%100)/100.0))],190,560)
  elif not b.foes.active.is_empty():
   x=b.foes.active[0].x
   y=b.foes.active[0].y
 shells.append([b.time,b.time+FLIGHT,x,y,whose,false,1.0])

func land(b,shell:Array):
 shell[5]=true
 var power:float=each(b)*RELOAD*shell[6]
 if b.boss>0:
  if b.is_down() or b.armored(): return
  if b.warded and b.swords() and b.ward==b.Ward.UP: power*=b.GRAZE
  b.boss=maxf(1,b.boss-power)
  return
 var most:=clampi(ceili(power/b.toughness()),2,13 if shell[6]<2 else 40)
 var ids:=[]
 for i in range(b.head,b.threats.size()):
  if b.threats[i]<shell[3]-ROUND or ids.size()>=most: break
  var id:int=b.first_id+i-b.head
  if b.gone.has(id) or b.threats[i]>shell[3]+ROUND or absf(b.enemy_x(id,true)-shell[2])>ROUND: continue
  ids.append(id)
 for id in ids: b.gone[id]=true
 b.kills+=ids.size()
 b.close_gaps()
 for foe in b.foes.active.duplicate():
  if absf(foe.x-shell[2])<ROUND and absf(foe.y-shell[3])<ROUND:
   var theirs=b.aimed_foe
   var row:float=b.target
   b.strike_foe(foe,ceili(power*.8))
   b.aimed_foe=theirs
   b.target=row

func snapshot()->String: return "%d:%d:%d:%.2f:%.2f:%.2f"%[count[0],count[1],fired,pool,charge[0],charge[1]]
