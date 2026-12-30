extends "res://src/main.gd"

class TimedPayout extends "res://src/jackpot.gd":
 var control:=false
 var elapsed:=-1
 func draw(canvas,state,chest:Vector2,choosing:bool):
  # Empty ranks suppress only the burst, keeping purse and shop state.
  var saved=state.ranks
  if control: state.ranks=PackedInt32Array()
  var start:=Time.get_ticks_usec()
  super.draw(canvas,state,chest,choosing)
  elapsed=Time.get_ticks_usec()-start
  if control: state.ranks=saved

var payout:=TimedPayout.new()
var trace

func sample(label:String):
 payout.elapsed=-1
 var start:=Time.get_ticks_usec()
 queue_redraw()
 await RenderingServer.frame_post_draw
 var gap:=Time.get_ticks_usec()-start
 print("CPU sample ",JSON.stringify([label,gap,payout.elapsed,well.visible,dark_world.visible])," ",trace.take())

func _ready():
 save_records=false
 super._ready()
 set_physics_process(false)
 set_process(false)
 first_deploy=false
 menu.hide()
 jackpot=payout
 trace=JavaScriptBridge.get_interface("costTrace")
 if not trace or not in_3d():
  print("CPU FAIL trace or bridge")
  return
 for index in 2:
  selected=(index+int(trace.first))%2
  begin_run()
  b.time=8
  b.recruits=120
  for i in 512: b.threats.append(480.0-i*.65)
  for i in 100: formation.follow(270,b.recruits)
  var tag:="nyx" if selected==1 else "vega"
  for i in 8: await sample(tag+"-base")
  for trial in 2:
   b.charge=1
   b.activate()
   var began:float=b.time
   for age in [0.0,.05,.4,.72,1.1,2.1]:
    b.time=began+age
    if selected==0: b.boost=Battle.OVERDRIVE_TIME-age
    await sample(tag+"-"+str(trial))
    if well.visible!=(selected==1) or dark_world.visible!=(selected==0):
     print("CPU FAIL effect ",tag)
     return
   b.time=began+10
   b.boost=0
   for i in 2: await sample(tag+"-off")
 b.bonus_points=100000
 b.advance_stage()
 if b.ranks[-1]!=0 or payout.PIECES[0]!=84 or not b.shop:
  print("CPU FAIL rank")
  return
 for i in 4:
  b.time=b.cleared_at+5.2+i*.05
  await sample("rank")
 for i in 32:
  b.time=b.cleared_at+5.5+i*.065
  for step in 2:
   payout.control=(i+step)%2==1
   await sample("control" if payout.control else "burst")
   if payout.elapsed<0:
    print("CPU FAIL payout")
    return
 print("CPU DONE")
