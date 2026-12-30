extends SceneTree

const Battle=preload("res://src/battle.gd")
const DT=1.0/60
const OLD=""" for i in range(head,threats.size()):
  if not well_open() or time-well_at<WELL_LAND: threats[i] += dt * MARCH_SPEED"""
const NEW=""" if not well_open() or time-well_at<WELL_LAND:
  for i in range(head,threats.size()): threats[i] += dt * MARCH_SPEED"""

class Timed extends Battle:
 var costs:=[0,0,0,0]
 func tick_well(dt:float):
  var start=Time.get_ticks_usec()
  super.tick_well(dt)
  costs[0]+=Time.get_ticks_usec()-start
 func burst_well():
  var start=Time.get_ticks_usec()
  super.burst_well()
  costs[1]+=Time.get_ticks_usec()-start
 func repel():
  var start=Time.get_ticks_usec()
  super.repel()
  costs[2]+=Time.get_ticks_usec()-start
 func shoot():
  var start=Time.get_ticks_usec()
  super.shoot()
  costs[3]+=Time.get_ticks_usec()-start

var reference=[]

func _init():
 var source=FileAccess.get_file_as_string("res://src/battle.gd")
 if source.count(OLD)!=1:
  quit(2)
  return
 var candidate=GDScript.new()
 candidate.source_code=source.replace(OLD,NEW)
 if candidate.reload()!=OK:
  quit(3)
  return
 for run in 8:
  for side in [run%2,1-run%2]:
   trial([Battle,candidate][side],run,side)
  trial(Timed,run,2)
 for n in [60,120,210,320,420]:
  for run in 21: isolated(n,run)
 quit()

func setup(script):
 seed(508)
 var b=script.new(Battle.Hero.NYX,true)
 b.set_level(Battle.Level.MEDIUM)
 for flag in "second_wind hive yard shop guns drops fair bites swift payout brews wears rally walks_in warded elites".split(" "):
  b.set(flag,true)
 b.recruits=60
 b.time=10
 return b

func fill(b,n):
 b.threats.clear()
 b.gone.clear()
 b.head=0
 for i in n: b.threats.append(360.0-i*.5)

func trial(script,run,side):
 var b=setup(script)
 fill(b,420)
 var rows=[]
 var explosion=-1
 for frame in range(-60,540):
  if frame==0:
   fill(b,420)
   b.recruits=60
   b.charge=1
  var count=b.alive()
  if side==2: b.costs.fill(0)
  var start=Time.get_ticks_usec()
  if frame==0: b.activate()
  b.tick(DT)
  var elapsed=Time.get_ticks_usec()-start
  if b.blast_at==b.time: explosion=frame
  var state=var_to_bytes([b.time,b.head,b.first_id,b.threats,b.gone,b.repulse_offsets,b.kills,b.recruits,b.health,b.charge,b.boost,b.brew_at,b.well_at,b.blast_at,b.result])
  if run==0 and side==0: reference.append(state)
  elif state!=reference[frame+60]:
   push_error("State mismatch at frame %d"%frame)
   quit(4)
   return
  rows.append([frame,count,b.alive(),b.recruits,elapsed,b.costs.duplicate() if side==2 else []])
  if explosion>=0 and frame==explosion+120: break
 print("NYX ",JSON.stringify([run,side,explosion,rows]))

func isolated(n,run):
 var b=setup(Battle)
 fill(b,n)
 b.open_well()
 b.time=b.well_at+1
 var start=Time.get_ticks_usec()
 for i in 100: b.tick_well(DT)
 var pull=Time.get_ticks_usec()-start
 start=Time.get_ticks_usec()
 b.burst_well()
 var burst=Time.get_ticks_usec()-start
 print("SCALE ",JSON.stringify([n,run,b.kills,b.alive(),pull/100.0,burst]))
