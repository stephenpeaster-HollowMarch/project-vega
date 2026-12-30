extends SceneTree
const Battle=preload("res://src/battle.gd")
const Duel=preload("res://src/duel.gd")
const DT:=1.0/60
# The duel: all targets hit breaks his attack and opens him, three times and the
# shield is gone. One missed always costs exactly one life, on every level and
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
  var b:=fight(level)
  for turn in 3:
   assert(until(b,60,func(): return b.dueling()),"no duel %d on level %d, ward %d"%[turn,level,b.ward])
   assert(b.duel.turn==turn and b.aiming() and b.warding())
   var stood:float=b.time
   var had:float=b.boss
   var shots:=0
   var long:=0.0
   while b.dueling():
    b.health=5
    var i:int=b.open_spot()
    if i>=0 and b.duel.age(i)>.35:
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
   if turn<2:
    assert(b.ward==Battle.Ward.UP and not b.warding() and b.bout_round==turn+1)
    b.duel_soon=true
    var open:=0.0
    while not b.warding() and open<20: keep(b); b.tick(DT); open+=DT
    assert(open>3.5 and b.boss<had,"not open after it: %.1f s"%open)
   else: assert(b.ward==Battle.Ward.BROKEN and not b.warding())
  # One missed, each of them in turn.
  var targets:=0
  for s in Duel.SHOTS: targets+=Duel.ROUNDS[0][s].size()
  for skip in targets:
   var c:=fight(level)
   assert(until(c,60,func(): return c.dueling()))
   var seen:=0
   var lost:=0
   var last:=-1
   var lives:int=c.health
   while c.dueling():
    var i:int=c.open_spot()
    var key:int=c.duel.shot*10+i
    if i>=0 and key!=last:
     last=key
     if seen!=skip: c.mark(Battle.PLACES+i)
     seen+=1
    elif i>=0 and seen-1!=skip: c.mark(Battle.PLACES+i)
    # The others of the shot are still hit while one is left out.
    for k in c.duel.hits.size(): if k!=i and c.duel.is_open(k) and seen-1==skip: c.mark(Battle.PLACES+k)
    c.tick(DT)
    lost+=c.wounds
   assert(lost==1 and c.health==lives-1,"missed one: %d lives"%lost)
   assert(c.recruits<120 and c.bout_round==0 and c.ward==Battle.Ward.UP)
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
