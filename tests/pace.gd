extends SceneTree
const Battle=preload("res://src/battle.gd")
const DT:=1.0/60
# How a run ramps up, measured with two players: a beginner who drifts about, taps
# late and seldom, and a practised one who works the belts and faces the runners.
# Arguments: "measure" prints the curves. THIS FILE ONLY MEASURES, it checks nothing and is no test (found by Claude (Playbook), Relay 1323). The promises are checked in pace_rules.gd.
func start(level:int,slow:bool,hero:int)->Battle:
 var b:=Battle.new(hero,true)
 b.set_level(level)
 for flag in ["second_wind","hive","yard","shop","guns","drops","fair","bites","swift","payout","brews","wears","rally","walks_in","warded","elites","showy"]: b.set(flag,true)
 if "slow" in b: b.set("slow",slow)
 b.open_run(true)
 return b

func play(b:Battle,skill:float,seed_:int,until:int)->Dictionary:
 var rng:=RandomNumberGenerator.new()
 rng.seed=seed_
 var goal:=270.0
 var next:=0.0
 var out:={"rows":[],"wave1":-1.0,"lives":0,"gains":[]}
 var had:=0
 b.stand_x=270
 while b.result=="" and b.time<620 and b.stage<until:
  if b.bare(): goal=b.WEAPON_SPOT.x
  elif b.time>=next:
   next=b.time+rng.randf_range(.45,1.1)*(2.0-1.2*skill)
   var crowd:=0
   for i in range(b.head,b.threats.size()):
    if b.threats[i]>430: crowd+=1
   goal=270.0 if rng.randf()<clampf(crowd/14.0,.1,.8) else [74.0,466.0][rng.randi_range(0,1)]
   if b.charge>=1 and rng.randf()<.3+.6*skill: b.activate()
   # A tap on the nearest special enemy, as the TAP sign asks for.
   if rng.randf()<skill:
    var near:=-1
    for i in b.foes.active.size():
     if b.can_mark(b.foes.active[i]) and (near<0 or b.foes.active[i].y>b.foes.active[near].y): near=i
    if near>=0:
     b.mark(near)
     var foe=b.foes.active[near]
     if foe.kind==1: goal=Battle.Foes.lane_at(foe.x)
   # Out of the ring of a shell, out of the way of what rolls down the road.
   if rng.randf()<skill:
    for shell in b.foes.shells:
     if absf(shell.x-b.stand_x)<110: goal=b.stand_x+(170.0 if b.stand_x<270 else -170.0)
    if b.obstacle_ahead():
     for x in [270.0,74.0,466.0,170.0,370.0]:
      if not b.obstacle.touches(b.obstacle.born+b.obstacle.warn+1.5,x,b.obstacle.front(b.obstacle.born+b.obstacle.warn+1.5)-.5): goal=x
  b.stand_x=move_toward(b.stand_x,goal,5.0+4.0*skill)
  b.lane=0 if b.stand_x<172 else 2 if b.stand_x>368 else 1
  if b.bare(): b.stand_y=move_toward(b.stand_y,b.WEAPON_SPOT.y,5)
  if b.open_spot()>=0 and rng.randf()<.01+.03*skill: b.mark(Battle.PLACES+b.open_spot())
  b.tick(DT)
  if b.recruits>had: out.gains.append(b.time)
  had=b.recruits
  if roundi(b.time*60)%300==0:
   var barrels:=0
   for lane in [0,2]:
    for item in b.belt.tracks[lane]:
     if item.hp>0 and not item.trap and not item.blocked and item.y>200 and item.y<650: barrels+=1
   out.rows.append([roundi(b.time),b.stage,b.threats.size()-b.head,b.recruits,b.health,barrels,b.foes.active.size(),1 if b.boss>0 else 0])
 out.wave1=b.boss_at if b.stage==0 else -1.0
 out.end=b.time
 out.stage=b.stage
 out.result=b.result
 return out

func curve(slow:bool,level:int,skill:float,runs:int):
 var sums:={}
 var ends:={}
 var fell:=[]
 for n in runs:
  var b:=start(level,slow,n%2)
  var got:=play(b,skill,n+1,1)
  var key:String="past boss 1" if got.stage>=1 else "fell at boss" if b.boss>0 else "fell in the wave"
  ends[key]=ends.get(key,0)+1
  if got.stage<1: fell.append(roundi(got.end))
  for row in got.rows:
   if row[1]>0: continue
   var s:Array=sums.get_or_add(row[0],[0,0,0,0,0,0,0])
   s[0]+=1
   for i in range(2,8): s[i-1]+=row[i]
 fell.sort()
 print("\n","SLOW" if slow else "TODAY"," ",["EASY","MEDIUM","HARD"][level]," ","practised" if skill>.5 else "beginner"," ",ends," fell at ",fell)
 var line:="  s: raiders/squad/lives/items/killers "
 for t in sums:
  if t%10==0 and sums[t][0]>=runs/3.0:
   var s:Array=sums[t]
   line+=" | %d%s: %d/%d/%.1f/%.1f/%.1f"%[t,"B" if s[6]*2>s[0] else "",s[1]/s[0],s[2]/s[0],float(s[3])/s[0],float(s[4])/s[0],float(s[5])/s[0]]
 print(line)

func _init():
 var args:=OS.get_cmdline_user_args()
 if args.size()>0 and args[0]=="measure":
  var slow:bool=args.size()>1 and args[1]=="slow"
  var level:=int(args[2]) if args.size()>2 else 1
  for skill in [.15,.85]: curve(slow,level,skill,int(args[3]) if args.size()>3 else 10)
 quit()
