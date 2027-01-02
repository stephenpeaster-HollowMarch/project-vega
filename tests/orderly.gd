extends SceneTree
const Battle=preload("res://src/battle.gd")
const DT:=1.0/60
# A special move is played to its end before the boss comes (Stephen, January 1, 205: "The boss came out during a black hole and it made the
# camera and everything look really strange"). "-- plant" takes the rule away and wants this test to find the fault.
# "-- late" takes away that he waits for one move only (January 2): then whoever has Overcharges keeps him away for ever, and that has to be found.
var bad:=[]
var plant:=false
var late:=false
func say(ok:bool,what:String):
 if not ok and bad.size()<200: bad.append(what)
func start(hero:int,level:int)->Battle:
 var b:=Battle.new(hero,true)
 b.set_level(level)
 for flag in ["second_wind","hive","yard","shop","guns","drops","fair","bites","swift","payout","brews","wears","rally","warded","elites","showy","slow","sparing"]: b.set(flag,true)
 b.orderly=not plant
 b.punctual=not late
 b.invincible=true
 return b
# The horde never reaches her here: this is about the boss alone.
func step(b:Battle):
 for i in range(b.head,b.threats.size()): b.threats[i]=minf(b.threats[i],330.0)
 b.stand_x=270
 b.tick(DT)
func _init():
 plant="plant" in OS.get_cmdline_user_args()
 late="late" in OS.get_cmdline_user_args()
 var held:=0
 for hero in (1 if late else 2): # the "-- late" run looks for one fault only, where it shows first
  for level in (1 if late else 3):
   for before in ([] if late else [20.0,9.0,7.0,5.0,3.0,1.0,.7]):
    var b:=start(hero,level)
    var who:="%s, level %d, fired %.1f s before him"%[["Vega","Nyx"][hero],level,before]
    while b.time<4.0: step(b)
    b.boss_at=b.time+before
    b.charge=1
    b.activate()
    var ended:=-1.0
    var ran:=0.0
    var counted:=false
    while b.boss<=0 and b.time<400 and b.result=="":
     b.charge=0
     if b.special_runs(): ran+=DT; ended=b.time
     step(b)
     if b.special_runs() and b.boss_countdown()>0: counted=true
    say(not counted,who+": the count runs during the move")
    say(b.result=="",who+": the battle ended before the boss: "+b.result)
    say(ran>2.0,who+": the move did not run")
    say(not b.special_runs(),who+": HE COMES OUT DURING THE MOVE")
    say(b.time-ended<Battle.BOSS_WAITS+.6 or before>=9,who+": he comes %.1f s after it, too late"%(b.time-ended))
    say(b.time-ended>Battle.BOSS_WAITS-.6 or before>=9,who+": he comes %.1f s after it, too soon"%(b.time-ended))
    held+=1
   # While he walks in: refused, and it works as soon as he stands.
   var c:=start(hero,level)
   while c.time<4.0: step(c)
   c.boss_at=c.time+1.0
   while c.boss<=0 and c.time<300 and c.result=="": step(c)
   c.charge=1
   c.activate()
   say(not c.special_runs() and c.charge>=1,"%s, level %d: fired into his entrance"%[["Vega","Nyx"][hero],level])
   while c.boss_enters() and c.result=="": c.charge=1; step(c)
   c.activate()
   say(c.special_runs(),"%s, level %d: it does not fire when he stands"%[["Vega","Nyx"][hero],level])
   # Somebody who fires at every chance cannot keep him away.
   var times:=[]
   var kept:=false # a tap that came while he was on his way
   for eager in [0,1,2]: # never, at every chance, at every chance with three Overcharges
    var d:=start(hero,level)
    if eager==2: d.powers.owned[Battle.Powers.OVERCHARGE]=3
    while d.boss<=0 and d.time<150 and d.result=="": # he is due after 92 seconds
     if eager>0 and d.charge>=1:
      kept=kept or d.boss_enters()
      d.activate()
     step(d)
    times.append(d.time)
   say(times[2]<times[0]+16,"%s, level %d: with three Overcharges and fired at every chance HE NEVER COMES, or after %.0f s, without it after %.0f s"%[["Vega","Nyx"][hero],level,times[2],times[0]])
   say(times[1]<times[0]+16,"%s, level %d: fired at every chance he comes after %.0f s, without it after %.0f s"%[["Vega","Nyx"][hero],level,times[1],times[0]])
   print("%s, level %d: boss after %.1f s, fired at every chance after %.1f s, with three Overcharges after %.1f s, a tap was kept: %s"%[["Vega","Nyx"][hero],level,times[0],times[1],times[2],kept])
 if plant:
  var found:=false
  for line in bad: found=found or "DURING THE MOVE" in line
  print("PLANTED FAULT FOUND" if found else "FAILED: the planted fault was not found")
  quit(0 if found else 1)
  return
 if late:
  var found:=false
  for line in bad: found=found or "HE NEVER COMES" in line
  print("PLANTED FAULT FOUND" if found else "FAILED: the planted fault was NOT found")
  quit(0 if found else 1)
  return
 for line in bad.slice(0,12): print("FAILED: ",line)
 print("orderly: ","passed, %d moves before the boss"%held if bad.is_empty() else "failed")
 quit(0 if bad.is_empty() else 1)
