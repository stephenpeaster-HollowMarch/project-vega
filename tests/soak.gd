extends "res://tests/waves.gd"
# Many whole runs with a careless player: random lanes, gates, powers and
# sidesteps. Looks for stuck waves, a line out of order and lists that grow.
# Arguments: first seed, how many.
func _init():
 var args:=OS.get_cmdline_user_args()
 var first:=int(args[0]) if args else 0
 var many:=int(args[1]) if args.size()>1 else 6
 var ends:={}
 var worst:={"threats":0,"gone":0,"blasts":0,"shells":0,"time":0.0}
 var faults:=0
 for n in range(first,first+many):
  var rng:=RandomNumberGenerator.new()
  rng.seed=n
  var b:=Battle.new(n%2,true)
  b.set_level(n%3)
  b.preview=n%4==0
  b.second_wind=n%4!=3 # most meet his second round
  b.hive=n%5!=4 # and most the big sets of the other two
  b.yard=n%5!=3
  b.guns=n%5!=2
  b.drops=n%4!=2
  b.fair=n%4!=1
  b.bites=n%2==0
  b.swift=n%4<2
  b.payout=n%3==0
  b.brews=n%3==0
  b.wears=n%3==0
  b.rally=n%2==0
  b.warded=n%2==0
  b.elites=n%3!=0
  b.showy=n%2==0
  b.keen=n%4<2
  b.straight=n%4==0
  b.slow=n%5<3
  b.late_gates=n%3!=0
  b.one_ward=n%3!=0
  b.grabs=n%5!=1
  b.duels=n%4>1
  b.squadrons=n%3==1
  b.hires=n%4==2
  b.step_back=n%2==0
  b.mild=n%5>1
  if b.elites:
   b.recruits=12
   b.heavies.join(b,0,1+n%3)
   b.heavies.join(b,1,1+n%4)
  b.shop=n%3!=1
  var sturdy:bool=n%5<3 # most runs keep her alive to see all three waves
  var next:=0.0
  var goal:=270.0
  var bad:=""
  # Longer waves and rounds that start again take a careless player longer.
  while b.result=="" and b.time<(900 if b.slow or b.duels else 620) and bad=="":
   if b.time>=next:
    next=b.time+rng.randf_range(.3,1.6)
    b.lane=rng.randi_range(0,2)
    goal=rng.randf_range(80,460)
    if b.charge>=1 and rng.randf()<.6: b.activate()
   b.stand_x=move_toward(b.stand_x if is_finite(b.stand_x) else 270.0,goal,9.0)
   if b.open_spot()>=0 and rng.randf()<.012: b.mark(Battle.PLACES+b.open_spot())
   if sturdy:
    b.health=5
    b.wounds=0
    b.recruits=maxi(b.recruits,120)
   b.tick(1.0/60)
   if roundi(b.time*60)%30==0:
    for i in range(b.head+1,b.threats.size()):
     if b.threats[i]>b.threats[i-1]+.01: bad="line out of order"
    if b.recruits<0 or b.recruits>b.cap(): bad="squad %d"%b.recruits
    if b.boss>b.boss_max: bad="boss health"
    worst.threats=maxi(worst.threats,b.threats.size())
    worst.gone=maxi(worst.gone,b.gone.size())
    worst.blasts=maxi(worst.blasts,b.foes.blasts.size())
    worst.shells=maxi(worst.shells,b.foes.shells.size())
  if b.result=="" and bad=="": bad="never ended"
  worst.time=maxf(worst.time,b.time)
  if bad:
   faults+=1
   print("FAULT seed ",n," ",bad," at ",snappedf(b.time,.01)," stage ",b.stage)
  else: ends[b.result]=ends.get(b.result,0)+1
 print("Soak ",many," runs: ",ends," worst ",worst)
 assert(faults==0)
 print("Passed the soak test.")
 quit()
