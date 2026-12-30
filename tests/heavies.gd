extends SceneTree
const Battle=preload("res://src/battle.gd")
const Heavies=preload("res://src/heavies.gd")
const DT:=1.0/60
# Laser soldiers hold the strongest enemy, mortars hit the back rows, both are
# soldiers like the others, fall last, and never take the last blow at a boss.
func fight(at:float)->Battle:
 var b:=Battle.new(0,true)
 b.stages=3; b.set_assault(true); b.set_level(1); b.hazards=true; b.set_fierce(true)
 for f in ["swift","second_wind","guns","fair","bites","drops","rally","warded","elites"]: b.set(f,true)
 b.opening=Battle.Opening.NONE
 b.time=at
 b.belt.advance(b.time,60)
 b.recruits=60
 b.lane=0
 b.stand_x=74
 return b
func _init():
 var b:=fight(30)
 b.heavies.join(b,Heavies.LASER,9)
 b.heavies.join(b,Heavies.MORTAR,2)
 assert(b.heavies.count==[4,2] and b.recruits==66)
 for i in 300: b.threats.append(420.0-i*.7)
 var mine:=0
 var back:=0
 var front:=0
 for i in 900:
  b.health=5; b.recruits=66
  b.volley=1 # the squad itself holds its fire
  var had:=b.gone.duplicate()
  var line:float=b.threats[b.head] if b.head<b.threats.size() else 0.0
  b.tick(DT)
  for id in b.gone:
   if had.has(id): continue
   if b.threats[mini(b.threats.size()-1,b.head+id-b.first_id)]<line-25: back+=1
   else: front+=1
 print("mortars took ",back," in the back rows, ",b.kills," in all, shells ",b.heavies.fired)
 assert(back>=6 and b.kills>back and b.heavies.fired>=8)
 # The big robot comes before the raiders.
 b.foes.enlist(Battle.Foes.Kind.WALKER,b.time,5000)
 for foe in b.foes.active: foe.y=260
 for i in 40: b.recruits=66; b.health=5; b.volley=1; b.tick(DT)
 assert(b.heavies.aim==Heavies.Aim.FOE,"not the strongest: %d"%b.heavies.aim)
 # They fall last.
 b.threats.clear(); b.head=0; b.gone.clear(); b.foes.active.clear()
 b.recruits=5
 b.tick(DT)
 assert(b.heavies.total()<=b.recruits and b.heavies.count[0]>=b.heavies.count[1])
 # A boss: hurt, never finished.
 var c:=fight(0)
 c.time=c.boss_at-.05
 c.heavies.join(c,Heavies.LASER,2)
 c.heavies.join(c,Heavies.MORTAR,2)
 for i in 200: c.recruits=60; c.health=5; c.volley=1; c.tick(DT)
 assert(c.boss>0 and c.boss<c.boss_max and c.heavies.aim==Heavies.Aim.BOSS)
 c.boss=2
 for i in 400: c.recruits=60; c.health=5; c.volley=1; c.lane=0; c.tick(DT)
 assert(c.boss>=1 and c.stage==0)
 # The special attack: fills up, one tap, and it clears far more than their
 # everyday fire. Without a full circle nothing happens.
 for kind in 2:
  var d:=fight(30)
  d.heavies.join(d,kind,2)
  for i in 500: d.threats.append(430.0-i*.45)
  d.mark(Heavies.TAP+kind)
  assert(d.heavies.volley_at[kind]<0,"fired without charge")
  var filled:=0
  while not d.heavies.ready(kind): d.health=5; d.recruits=62; d.volley=1; d.tick(DT); filled+=1; assert(filled<2000)
  for i in 300: d.threats.append(d.threats[-1]-.45)
  var before:=d.kills
  d.mark(Heavies.TAP+kind)
  assert(d.heavies.charge[kind]==0.0)
  for i in 230: d.health=5; d.recruits=62; d.volley=1; d.tick(DT)
  print(["laser","mortar"][kind]," fills in ",filled/60," s, the special attack takes ",d.kills-before)
  assert(d.kills-before>60)
 print("heavies ok")
 quit()
