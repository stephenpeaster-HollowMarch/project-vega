extends SceneTree
# HIS SECOND HALF, snappy and lethal (Stephen, December 31, 168, 170 and 174).
#  1. He shows his shield charge three times, harder each time, other blows between,
#     and only then the duel comes. Lost: ten to twenty seconds until the next.
#  2. Won: he is thrown back and kneels, hardly anything hurts him, then he comes hard.
#  3. Whoever is awake gets out of everything. Whoever sleeps is hit.
const Battle=preload("res://src/battle.gd")
const Cycle=preload("res://src/attack_cycle.gd")
const DT:=1.0/60
const AWAKE:=[.46,.40,.34] # seconds before a good player even starts to run
func fight(level:int):
 var b=Battle.new(level*7+3,true)
 b.level=level
 b.fierce=true
 b.second_wind=true
 b.warded=true
 b.one_ward=true
 b.duels=true
 b.keen=true
 b.step_back=true
 b.fair=true
 b.swift=true
 b.set_level(level)
 b.time=100
 b.boss_at=60
 b.boss_max=9000
 b.boss=5000
 b.boss_y=b.LINE
 b.recruits=120
 b.go_down()
 return b
func keep(b):
 b.health=5
 b.recruits=120
 b.shielded=false
func _init():
 for level in 3: plan(level)
 for level in 3: escape(level)
 print("His second half is keen, and fair to whoever is awake")
 quit()

func plan(level:int):
 var b=fight(level)
 while not b.swords(): b.tick(DT)
 var from:float=b.time
 var seen:=[]
 var last:=-1
 var tries:=0
 var ended:=0.0
 while tries<3:
  keep(b)
  b.stand_x=270
  b.boss=maxf(b.boss,b.boss_max*.6)
  b.tick(DT)
  assert(b.time-from<200)
  if b.special_on and b.special.phase==0 and b.special.kind!="" and b.special.serial!=last:
   last=b.special.serial
   seen.append(b.special.kind+(str(b.special.press) if b.special.kind=="charge" else ""))
  if b.dueling():
   var waited:float=b.time-(ended if tries>0 else from)
   print(["easy","medium","hard"][level]," duel ",tries+1," after ",snappedf(waited,.1)," s: ",seen)
   if tries==0: assert(seen==["charge0","chop","charge1","sweep","charge2"] and waited>12 and waited<40)
   else: assert(seen.count("charge2")==2 and seen.size()==4 and waited>=8 and waited<=22)
   while b.dueling():
    keep(b)
    if tries==2: for i in b.duel.hits.size(): if b.duel.is_open(i): b.mark(Battle.PLACES+i)
    b.tick(DT)
   seen=[]
   ended=b.time
   tries+=1
 # Won. He kneels, and hardly anything gets through.
 assert(b.ward==Battle.Ward.BROKEN and b.beaten_back())
 var had:float=b.boss
 var rate:=[0.0,0.0]
 var first:=INF
 seen=[]
 for i in roundi(24/DT):
  keep(b)
  b.stand_x=270
  b.boss=maxf(b.boss,b.boss_max*.6)
  var was:float=b.boss
  var down:bool=b.beaten_back()
  b.tick(DT)
  rate[0 if down else 1]+=maxf(0,was-b.boss)
  if b.special_on and b.special.phase==0 and b.special.serial!=last:
   last=b.special.serial
   first=minf(first,b.time-ended)
   seen.append(b.special.kind)
  assert(not b.dueling() and not (down and b.special_on))
 rate=[rate[0]/b.KNEELS,rate[1]/(24-b.KNEELS)]
 print("   kneels ",b.KNEELS," s, first blow after ",snappedf(first,.1),", ",seen.size()," blows in the next 24 s, damage while he kneels ",roundi(100*rate[0]/maxf(1,rate[1]))," percent")
 assert(first<b.KNEELS+1.2 and seen.size()>=[7,9,11][level] and rate[0]<rate[1]*.4)

func escape(level:int):
 var worst:={}
 for job in [["chop",0,Cycle.MELEE],["sweep",0,Cycle.MELEE],["charge",0,Cycle.MELEE],["charge",1,Cycle.MELEE],["charge",2,Cycle.MELEE],["laser",0,Cycle.ARTILLERY]]:
  for awake in [true,false]:
   var struck:=0
   var tries:=0
   for x in range(76,465,22):
    for row in [640,690,731,786]:
     for again in [false,true]:
      var b=Battle.new(tries+1,true)
      b.fierce=true
      b.step_back=true
      b.keen=true
      b.stage=0
      b.boss_max=100
      b.boss=100
      b.stand_x=float(x)
      b.stand_y=float(row)
      var c=Cycle.new(tries*31+7,job[2])
      c.keen=true
      c.grade=level
      c.press=job[1]
      c.next=job[0]
      if again: c._introduced[job[0]]=true
      var got:=false
      c._start(b)
      var clock:=0.0
      var last:=0
      while c.phase!=c.Phase.RECOVERY:
       if c.step(b): got=true
       clock+=DT
       if awake and clock>=AWAKE[level] and not c.zones.is_empty():
        var here:=Vector2(b.stand_x,b.stand_y)
        var way:Vector2=c.refuge(here) if c.phase==c.Phase.WARNING and c.covers(here,b) or c.kind=="laser" and c.phase!=c.Phase.RECOVERY else here
        b.stand_x=move_toward(here.x,way.x,560*DT)
        b.stand_y=move_toward(here.y,way.y,330*DT)
       last+=1
       assert(last<600)
      tries+=1
      struck+=int(got)
   var name:="%s%s"%[job[0],str(job[1]) if job[0]=="charge" else ""]
   if awake:
    worst[name]=[struck,tries]
    assert(struck==0,"%s on level %d hits %d of %d who are awake"%[name,level,struck,tries])
   elif name!="laser": assert(struck>tries*.9,"%s on level %d misses sleepers: %d of %d"%[name,level,struck,tries])
   else: assert(struck>tries*.6,"laser misses sleepers: %d of %d"%[struck,tries])
 print(["easy","medium","hard"][level]," awake, hit: ",worst)
