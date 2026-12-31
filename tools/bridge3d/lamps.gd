extends RefCounted

# Everything that burns, beams or flashes in a normal fight lights what stands
# around it, in its own colour: the crowd, the big robots, her, the squad, the
# goods on the belts and the road. The bosses' own weapons come first, these
# fill the places that are left (siege.gd holds eight at once).
const FIRE:=Color(1.0,.42,.12)
# Her own flame lights the road golden: gold is yours, red is danger (docs/color-rules.md).
const GOLDEN:=Color(1.0,.74,.24)
const HARM:=Color(1.0,.16,.10)
const BOLT:=Color(.24,.80,1.0)
const HOLE:=Color(.62,.24,1.0)
const Jackpot:=preload("res://src/jackpot.gd")
const GOLD:=Color(1.0,.70,.22)
const ORBIT:=Color(1.0,.32,.90)
const CORES:=[Color(1.0,.58,.14),Color(.24,.86,1.0),Color(.30,1.0,.55)]
var waiting:=[] # strength first, the strongest get the places

# Lamps that others hang up for one frame: place, reach, strength, colour, pool.
var extra:=[]
func lamp(at:Vector3,reach:float,strength:float,tint:Color,pool:=1.0):
 if strength>.03: waiting.append([strength*reach,at,at,reach,strength,tint,pool])
func tube(from:Vector3,to:Vector3,reach:float,strength:float,tint:Color,pool:=0.0):
 if strength>.03: waiting.append([strength*reach*2,from,to,reach,strength,tint,pool])

func sync(b,s,muzzle:Vector3):
 waiting.clear()
 for e in extra: lamp(e[0],e[1],e[2],e[3],e[4])
 extra.clear()
 if b.result!="": return
 for event in b.foes.blasts:
  var age:float=b.time-event.at
  if age<0 or age>1: continue
  var fade:=exp(-age*4.5)*smoothstep(0,.03,age+.012)
  match event.kind:
   0: lamp(s.actor_world(event.x,event.y),10.0,1.9*fade,FIRE)
   1: lamp(s.foe_world(event.x,event.y),10.0,1.9*fade,FIRE)
   2,3: lamp(s.foe_world(event.x,event.y),11.0 if event.kind==3 else 8.5,1.6*fade,FIRE)
   4,5:
    var lane:=0 if event.x<200 else 2
    lamp(s.world(s.supply_x(lane,event.y),event.y),10.0 if event.kind==4 else 16.0,2.0*fade,FIRE)
 arms(b,s,muzzle)
 if b.brewing():
  var full:float=(b.time-b.brew_at)/b.WELL_BREW
  lamp(muzzle,5.0+5.0*full,1.7*full*full*(.85+.15*sin(b.time*47)),HOLE)
 # The barricade shines on the road and on everybody beside it.
 if s.wall and s.wall.root.visible and s.wall.glow>.05:
  var row:Vector3=s.wall.root.position
  tube(row+Vector3(-6.5,2.2,.3),row+Vector3(6.5,2.2,.3),5.5,.62*s.wall.glow,s.wall.tint,.35)
 # The hole pulls the light of the whole road into violet.
 if b.well_open():
  var open:float=smoothstep(b.WELL_LAND,b.WELL_LAND+.35,b.time-b.well_at)
  lamp(s.world(270,b.WELL_ROW)+Vector3.UP*2.5,13.0,1.15*open*(.92+.08*sin(b.time*17)),HOLE)
 var after:float=b.time-b.blast_at
 if after>=0 and after<1.2: lamp(s.world(270,b.WELL_ROW)+Vector3.UP*2.5,20.0,2.0*exp(-after*3.4),HOLE)
 # The jackpot turns the whole bridge to gold.
 if b.shop and b.fierce and b.stage>0 and not b.ranks.is_empty() and not b.showy:
  var age:float=Jackpot.shown(b)
  var force:float=Jackpot.power(b)
  var gold:=0.0
  if age>=Jackpot.RUN and age<Jackpot.BURST: gold=.45*smoothstep(0,.3,age-Jackpot.RUN)+.9*force*pow(clampf((age-Jackpot.HIT)/(Jackpot.BURST-Jackpot.HIT),0,1),1.5)*(.8+.2*sin(age*47))
  elif age>=Jackpot.BURST and age<Jackpot.HOP: gold=(2.6*exp(-(age-Jackpot.BURST)*2.6)+.5)*force*(1-smoothstep(Jackpot.HOP-.6,Jackpot.HOP,age))+.12
  lamp(s.coins.from,16.0+14*force,gold,GOLD)
 # The strike from orbit.
 var struck:float=b.time-b.orbital_at-b.ORBITAL_TIME
 if struck>=0 and struck<1.2: tube(s.world(270,330),s.world(270,520),13.0,1.7*exp(-struck*3.6),ORBIT)
 # Overdrive: her stream of fire warms both sides of the road.
 if b.hero==0 and b.boost>0:
  tube(muzzle,s.world(270,360)+Vector3.UP*2,7.0,.8*smoothstep(0,.4,b.boost)*(.86+.14*sin(b.time*53)),GOLD,.7)
 # The gates and the train carry their own red.
 var h=b.obstacle
 if h and h.active(b.time):
  var up:=smoothstep(0,.7,b.time-h.born)*(.85+.15*sin(b.time*9))
  if not h.train:
   for gate in h.count:
    var reach:Vector2=h.span(gate)
    var z:float=s.barrier.spots[gate].x
    if z>-150 and z<6: tube(Vector3(s.barrier.metres(reach.x),2.6,z),Vector3(s.barrier.metres(reach.y),2.6,z),6.0,.9*up*s.barrier.states[gate].x,HARM,.6)
 waiting.sort_custom(func(p,q): return p[0]>q[0])
 for w in waiting:
  if s.siege.fires.size()>=s.siege.FIRES*2: break
  if w[1]==w[2]: s.siege.burn(w[1],w[3],w[4],w[5])
  else: s.siege.shine(w[1],w[2],w[3],w[4],w[5])
  if w[6]<=0: continue
  if w[1]!=w[2]:
   for part in [.12,.5,.88]: s.siege.shed(w[1].lerp(w[2],part),w[3]*1.9,Color(w[5],minf(.5,w[4]*.30)*w[6]))
  else: s.siege.shed(w[1],w[3]*2.6,Color(w[5],minf(.80,w[4]*.55)*w[6]))

# Weapon cores: the one that lies there, and what she fires with it.
func arms(b,s,muzzle:Vector3):
 var c=b.cores
 if c.lying:
  var landed:=smoothstep(c.FLY-.1,c.FLY,b.time-c.dropped_at)
  lamp(s.actor_world(c.at.x,c.at.y),4.6,1.0*landed*(.9+.1*sin(b.time*5)),CORES[c.kind],.5)
 if c.arm<0: return
 var fade:=smoothstep(0,.35,c.HOLD-(b.time-c.armed_at))
 var front:float=b.threats[b.head] if b.head<b.threats.size() else 380.0
 var age:float=b.time-c.hit_at
 var aim:Vector3=s.foe_world(b.beam_x(),clampf(front-60,260,600))+Vector3.UP*2
 match c.arm:
  0: tube(muzzle,aim,9.5,1.5*fade*(.88+.12*sin(b.time*41)),GOLDEN,1.0)
  1:
   var flash:=1-smoothstep(.10,.30,age)
   lamp(muzzle,3.2,.5*fade*(.7+.3*sin(b.time*67)),BOLT,0.0)
   if not c.hits.is_empty() and b.boss<=0:
    var last:Vector2=c.hits[c.hits.size()-1]
    tube(s.foe_world(c.hits[0].x,c.hits[0].y)+Vector3.UP*2,s.foe_world(last.x,last.y)+Vector3.UP*2,10.0,2.0*flash,BOLT,.7)
   if flash>0: tube(muzzle,aim,9.0,1.4*flash,BOLT,.8)
  2:
   for rocket in c.flying:
    var since:float=b.time-rocket[1]
    if since<0 or since>.7: continue
    if b.boss<=0: lamp(s.foe_world(rocket[2],rocket[3]),8.5,1.7*exp(-since*5.0),FIRE)
