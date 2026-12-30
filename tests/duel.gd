extends SceneTree
const Battle=preload("res://src/battle.gd")
const Duel=preload("res://src/duel.gd")
const Path:=preload("res://src/duel_path.gd")
const DT:=1.0/60
# The duel: all targets hit and his shield is gone for the rest of the fight. One missed always costs exactly one life, on every level and
# whichever target it was. Meanwhile the battle stands still.
func fight(level:int)->Battle:
 var b:=Battle.new(0,true)
 for flag in ["swift","second_wind","guns","fair","bites","drops","rally","warded","duels"]: b.set(flag,true)
 b.fierce=true
 b.stages=3
 b.hazards=true
 b.set_level(level)
 b.opening=Battle.Opening.NONE
 b.set_assault(true)
 b.set_fierce(true)
 b.time=b.boss_at-.05
 b.belt.advance(b.time,120)
 b.go_soon=true
 b.duel_soon=true
 keep(b)
 return b
func keep(b):
 b.recruits=120
 b.health=5
 b.lane=1
 b.stand_x=270
func until(b,seconds:float,done:Callable)->bool:
 for n in int(seconds/DT):
  if done.call(): return true
  keep(b)
  b.tick(DT)
 return done.call()

func _init():
 for level in 3:
  for turn in 3:
   # He comes again after every lost one, from the second on in the shorter version.
   var b:=fight(level)
   for lost in turn:
    assert(until(b,60,func(): return b.dueling()))
    assert(b.duel.turn==lost)
    while b.dueling(): b.health=5; b.tick(DT)
    assert(b.ward==Battle.Ward.UP and b.bout_round==lost+1)
    b.duel_soon=true
    keep(b)
   assert(until(b,60,func(): return b.dueling()),"no duel %d on level %d, ward %d"%[turn,level,b.ward])
   assert(b.duel.turn==turn and b.aiming() and b.warding())
   var stood:float=b.time
   var had:float=b.boss
   var shots:=0
   var long:=0.0
   while b.dueling():
    b.health=5
    var i:int=b.open_spot()
    if i>=0 and b.duel.age(i)>.3:
     b.mark(Battle.PLACES+i)
     b.mark(Battle.PLACES+i) # a second tap does no harm
     shots+=1
    b.tick(DT)
    long+=DT
    assert(b.health>=5 or b.wounds==0)
    if b.dueling(): assert(b.time==stood and b.boss==had,"the battle went on under it")
    assert(long<25)
   assert(b.duel.all_hit() and b.recruits==120)
   print(["easy","medium","hard"][level]," round ",turn+1,": ",shots," targets, ",snappedf(long,.1)," s")
   # The shield is gone, and stays so.
   var quiet:=0.0
   while quiet<40 and b.boss>0 and b.result=="":
    keep(b)
    b.boss=maxf(b.boss,had*.5)
    b.tick(DT)
    quiet+=DT
    assert(b.ward==Battle.Ward.BROKEN and not b.warding() and not b.dueling())
  # Every target can be hit before its shot ends, and never two on one spot.
  for turn in 3:
   var plan:=Duel.new()
   plan.start(level,turn)
   for s in Duel.SHOTS.size():
    plan.shot=s
    var marks:=plan.marks()
    for i in marks.size():
     assert(plan.opens(i)>.29 and marks[i][1]+Duel.LIFE[level]<=Duel.LONG[plan.scene()]-Duel.SEEN+.001,"too late: %s"%[marks[i]])
     assert(Duel.AT[plan.scene()].has(marks[i][0]) and Path.AT[plan.scene()].has(marks[i][0]))
     for k in i: assert(marks[k][0]!=marks[i][0] or marks[i][1]-marks[k][1]>Duel.LIFE[level])
  # One missed, each of them in turn.
  var all:=Duel.new()
  all.start(level,0)
  var targets:=0
  for s in Duel.SHOTS.size():
   all.shot=s
   targets+=all.marks().size()
  for skip in targets:
   var c:=fight(level)
   assert(until(c,60,func(): return c.dueling()))
   var before:=0
   var shot:=0
   var lost:=0
   var lives:int=c.health
   while c.dueling():
    if c.duel.shot!=shot:
     before+=Duel.new().count(level,0,shot)
     shot=c.duel.shot
    for i in c.duel.hits.size(): if c.duel.is_open(i) and before+i!=skip: c.mark(Battle.PLACES+i)
    var was:float=c.duel.film_at()
    var part:int=c.duel.part
    c.tick(DT)
    # The film only ever runs on, or is cut where a cut belongs.
    if c.duel.part==part and not part in [Duel.Part.WARNING,Duel.Part.STRIKE,Duel.Part.OVER] and c.duel.shot==shot: assert(absf(c.duel.film_at()-was-DT)<.001)
    lost+=c.wounds
   assert(lost==1 and c.health==lives-1,"missed one: %d lives"%lost)
   assert(c.recruits<120 and c.bout_round==1 and c.ward==Battle.Ward.UP)
 # Her last life lost in it: she goes down at once, nothing hangs over it.
 var d:=fight(1)
 until(d,60,func(): return d.dueling())
 d.health=1
 for n in 600:
  if d.result!="": break
  d.tick(DT)
 assert(d.result!="" and not d.dueling())
 # A tap at nothing, and one from an old recording.
 var e:=fight(1)
 until(e,60,func(): return e.dueling())
 for i in 14: e.mark(Battle.PLACES+i)
 assert(e.duel.part==Duel.Part.WARNING and e.duel.hits.is_empty())
 print("duel ok")
 quit()
