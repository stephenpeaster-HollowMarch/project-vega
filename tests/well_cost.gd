extends SceneTree
const Battle=preload("res://src/battle.gd")

class Reference extends Battle:
 func tick_well(dt:float):
  if not well_open(): return
  if time-well_at<WELL_LAND: return
  # The line turns round and slides into the hole without changing its order.
  var pull:=1-exp(-dt*4.2)
  var limit:=INF
  var n:=threats.size()-head
  for k in n:
   var i:=head+k
   var y:=threats[i]
   y=lerpf(y,WELL_ROW+26-52*minf(1,k/90.0),pull)
   y=minf(y,limit)
   threats[i]=y
   limit=y
  for foe in foes.active:
   if foe.kind==Foes.Kind.RUNNER: foe.y=lerpf(foe.y,WELL_ROW,pull)
  if time+dt-well_at>=WELL_BLAST: burst_well()

func populate(b,n):
 b.time=1
 b.well_at=0
 b.head=13
 for i in n+b.head: b.threats.append(550.0-i*.3+sin(i*.8)*3)

func _init():
 for n in [0,1,89,90,91,420,2048]:
  var ref:=Reference.new(1,true)
  var test:=Battle.new(1,true)
  populate(ref,n)
  populate(test,n)
  for frame in 150:
   for b in [ref,test]:
    b.tick_well(1.0/60)
    b.time+=1.0/60
   if ref.threats!=test.threats or ref.gone!=test.gone or ref.kills!=test.kills or ref.repulse_offsets!=test.repulse_offsets:
    print("FAIL ",n," frame ",frame)
    quit(1)
    return
 var pair:=[Reference.new(1,true),Battle.new(1,true)]
 for b in pair: populate(b,420)
 var samples:=[[],[]]
 for trial in 22:
  for mode in [trial%2,1-trial%2]:
   var b:Battle=pair[mode]
   var start:=Time.get_ticks_usec()
   for frame in 180: b.tick_well(1.0/60)
   if trial>=2: samples[mode].append((Time.get_ticks_usec()-start)/180.0)
 for times in samples: times.sort()
 print("420 pull median us ",(samples[0][9]+samples[0][10])*.5," -> ",(samples[1][9]+samples[1][10])*.5)
 quit()
