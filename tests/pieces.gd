extends SceneTree
# Vega's pictures come in one by one: a call fetches one piece, never two, and in the
# end every pose finds its row. Runs in the 3D build only.
func _init(): call_deferred("run")
func run():
 var home:=Node3D.new()
 root.add_child(home)
 var film=load("res://stage/film.gd").new(home)
 var many:=0
 while film.fetch_piece():
  many+=1
  assert(film.rows.size()<=many and many<30)
 assert(many==2+film.run_cuts.rows.size()+film.fall_cuts.rows.size())
 for part in [["run",film.run_cuts],["fall",film.fall_cuts]]:
  for list in part[1].values():
   if not list is Array or list.is_empty() or not list[0] is Array or list[0].size()<6: continue
   for cut in list:
    film.lay(part[0],part[1],cut)
    var r:Vector4=film.paint.get_shader_parameter("rect")
    var tex:Texture2D=film.paint.get_shader_parameter("sheet")
    assert(r.x>=0 and r.y>=0 and r.x+r.z<=1.0001 and r.y+r.w<=1.0001)
    assert(absf(r.w*tex.get_height()-cut[3])<.01 and absf(r.z*tex.get_width()-cut[2])<.01)
 # Getting up after CONTINUE: row by row, one drawing for every step, and given back in the end.
 var before:int=film.rows.size()
 var up:=0
 while film.fetch_rise():
  up+=1
  assert(film.rows.size()==before+up and up<12)
 assert(up==film.up_cuts.rows.size() and film.RISE.size()==film.up_cuts.up.size()+1)
 for cut in film.up_cuts.up:
  film.lay("up",film.up_cuts,cut)
  var r:Vector4=film.paint.get_shader_parameter("rect")
  var tex:Texture2D=film.paint.get_shader_parameter("sheet")
  assert(r.x>=0 and r.y>=0 and r.x+r.z<=1.0001 and r.y+r.w<=1.0001)
  assert(absf(r.w*tex.get_height()-cut[3])<.01 and absf(r.z*tex.get_width()-cut[2])<.01)
 var t:=0.0
 while t<film.up_time()+.2:
  film.risen=t
  assert(film.rise(t))
  t+=1.0/60
 film.drop_rise()
 assert(film.rows.size()==before)
 # A piece that is missing is fetched when a pose asks for it.
 var late=load("res://stage/film.gd").new(home)
 late.lay("run",late.run_cuts,late.run_cuts.right[0])
 assert(late.rows.size()==1)
 # Nyx's drawings the same way: one time for every drawing, and every drawing inside its row.
 # Everything below stands behind this line, Vega's boots and shots as well: with Nyx's drawings switched off it was all skipped and still "passed" (Wren by reading, Relay 1334).
 assert(load("res://stage/film.gd").nyx_sharp,"Nyx's drawings are switched off, nothing below would be looked at")
 var planted:=OS.get_cmdline_user_args().has("plant")
 var nyx=load("res://stage/film.gd").new(home,"nyx")
 if nyx:
  while nyx.fetch_rise(): pass
  assert(nyx.NYX_RISE.size()==nyx.up_cuts.up.size()+1 and nyx.up_cuts.head.size()==nyx.up_cuts.up.size())
  t=0
  while t<nyx.up_time()+.2:
   nyx.risen=t
   assert(nyx.rise(t))
   t+=1.0/60
  # Her run: row by row, every drawing inside its row, to the left the same drawing in the mirror, and the old film stays in the drawer.
  var film_class=load("res://stage/film.gd")
  var was:bool=film_class.nyx_runs
  film_class.nyx_runs=true
  var runner=film_class.new(home,"nyx")
  var got:=0
  while runner.fetch_piece():
   got+=1
   assert(runner.rows.size()==got and got<8)
  assert(got==runner.her_run().rows.size()+runner.nyx_hop.rows.size() and runner.nyx_hop.hop.size()==4 and runner.her_run().run.size()==21 and runner.her_run().heads.size()==21)
  if planted: runner.her_run().run[4][2]+=2048 # a planted fault: this has to be found
  for pick in 21:
   var boxes:=[]
   for mirrored in [false,true]:
    var cut:Array=runner.her_run().run[pick]
    runner.lay("run",runner.her_run(),cut,mirrored)
    var r:Vector4=runner.paint.get_shader_parameter("rect")
    var tex:Texture2D=runner.paint.get_shader_parameter("sheet")
    if planted and pick==4:
     var out:bool=maxf(r.x,r.x+r.z)>1.0001 or absf(absf(r.z)*tex.get_width()-cut[2])>=.01
     print("Planted fault found: drawing 4 lies outside its row" if out else "the planted fault was NOT found")
     quit(0 if out else 1)
     return
    assert(minf(r.x,r.x+r.z)>=0 and maxf(r.x,r.x+r.z)<=1.0001 and r.y>=0 and r.y+r.w<=1.0001,"drawing %d outside its row"%pick)
    assert(absf(r.w*tex.get_height()-cut[3])<.01 and absf(absf(r.z)*tex.get_width()-cut[2])<.01)
    boxes.append(runner.paint.get_shader_parameter("box"))
   assert(absf(boxes[0].x+boxes[1].x+boxes[0].z)<.001 and boxes[0].y==boxes[1].y)
  # Her hop: every film picture has a drawing that lies in its row, up and down again.
  var order:Array=film_class.NYX_HOPS # from standing only over the drawing in which she leans, never straight into the hop or out of it
  for k in order.size()-1: assert(not (order[k]==-1 and order[k+1]>=0) and not (order[k]>=0 and order[k+1]==-1))
  assert(order[-1]==-2 and order[0]==-1)
  for frame in 16:
   assert(runner.leap(0.0,frame/2,frame/16.0))
   var r:Vector4=runner.paint.get_shader_parameter("rect")
   assert(r.x>=0 and r.y>=0 and r.x+r.z<=1.0001 and r.y+r.w<=1.0001)
  # Whoever stops comes to a stand over a few drawings, never straight out of the air (found by a fresh reviewer, January 1).
  for at in 18:
   var way:Array=runner.nyx_stops(at)
   assert(way[-1]==18 and way.size()<=5)
   if at in [7,8,9,10,15,16,17,0,1]: assert(way.size()>=2 and way[0] in [2,9,10,11,12,17],"she pops out of the air at %d"%at)
  for state in ["right_in","right","right_out","left_in","left","left_out"]:
   runner.enter(state)
   while runner.since<1.3:
    assert(runner.run_on(runner.since,0))
    assert(absf(runner.paint.get_shader_parameter("sway").x)<.12)
    runner.since+=1.0/60
  assert(runner.sheets.is_empty())
  # The shot leaves the end of the barrel, in every picture, to both sides, in the old film and in the new drawings: it
  # burst out of her back when she set off to the left (found by a fresh reviewer, January 1).
  for drawn in [true,false]:
   film_class.nyx_runs=drawn
   for way in [1.0,-1.0]:
    var one=film_class.new(home,"nyx")
    var clock:=0.0
    var far:=0.0
    var jumps:=0
    var side_now:=1
    var turned:=false
    var seen:=0 # the first try was green without ever having seen her run
    for i in 110:
     clock+=1.0/60
     one.pose(clock,1.0 if i<80 else 0.0,way if i<80 else 0.0,0,-1,-1)
     # Her cannon goes to the other side only past the drawing that turns her, also when she stops.
     if one.shown==one.NYX_TURN and one.state!="idle": turned=true
     else:
      var on:=-1 if one.paint.get_shader_parameter("rect").z<0 else 1
      if on!=side_now and not turned: jumps+=1
      side_now=on
      turned=false
     if one.state=="idle" or one.shown==one.NYX_TURN: continue
     seen+=1
     var box:Vector4=one.paint.get_shader_parameter("box")
     far=maxf(far,minf(absf(one.tip.x-box.x-box.z),absf(one.tip.x-box.x)))
    print("barrel ",drawn," ",way," off by ",snappedf(far,.01))
    if drawn: assert(jumps==0,"the cannon jumps from one side to the other %d times"%jumps)
    assert(seen>75,"she hardly ran: %d"%seen)
    assert(far<.55,"the shot does not leave the barrel: %.2f"%far)
  # A boot that stands on the road stays there, as far as her dash allows: it slid 3.7 metres in every step (found by a fresh reviewer, January 1).
  film_class.nyx_runs=true
  var dash=film_class.new(home,"nyx")
  var soles:Array=dash.her_run().soles
  var each:float=film_class.TALL/float(dash.her_run().tall)
  var tick:=0.0
  var slid:=0.0
  var steps_done:=0
  var was_on:=-1
  for i in 120:
   tick+=1.0/60
   dash.pose(tick,1.0,1.0,0,-1,-1)
   var on:int=dash.shown if dash.state=="right" and (dash.shown in range(2,8) or dash.shown in range(11,17)) else -1
   if on>=0:
    assert(dash.aloft<.02,"she hovers while she stands on her boot")
    if was_on>=0 and (on<9)==(was_on<9): slid+=absf(560*.0474742/60+(soles[on]-soles[was_on])*each)
    else: steps_done+=1
   was_on=on
  print("slides ",snappedf(slid/steps_done,.01)," metres a step, ",steps_done," steps")
  assert(steps_done>=5 and slid/steps_done<1.0,"the standing boot slides %.2f metres a step"%(slid/steps_done))
  # Vega's boots too, to both sides, and her shots leave the barrel in every running drawing.
  var old_way:bool=film_class.vega_rhythm
  film_class.vega_rhythm=true
  for way in [1.0,-1.0]:
   var belle=film_class.new(home,"vega")
   var to:="right" if way>0 else "left"
   var clock:=0.0
   var gone:=0.0
   var feet:=0
   var last:=-1
   for i in 120:
    clock+=1.0/60
    belle.pose(clock,1.0,way,0,-1,-1)
    if belle.state!=to: continue
    var all:Array=belle.run_cuts.tips[to]
    var now_at:int=all.find(belle.vega_tip)
    var frame:Vector4=belle.paint.get_shader_parameter("box")
    assert(absf(belle.tip.x-(frame.x+frame.z if way>0 else frame.x))<.45,"Vega's shot is %.2f away from her barrel"%absf(belle.tip.x-(frame.x+frame.z if way>0 else frame.x)))
    if now_at%4 in [1,2]:
     assert(belle.aloft<.02,"Vega hovers while she stands on her boot")
     if last>=0 and last/4==now_at/4: gone+=absf(way*560*.0474742/60+(belle.run_cuts.soles[to][now_at]-belle.run_cuts.soles[to][last])*film_class.TALL/float(belle.run_cuts.tall))
     else: feet+=1
     last=now_at
    else: last=-1
   print("Vega slides ",snappedf(gone/feet,.01)," metres a step to the ",to,", ",feet," steps")
   assert(feet>=7 and gone/feet<1.3,"Vega's boot slides %.2f metres a step"%(gone/feet))
  # Her cannon goes to the other shoulder only over her head, and after a stop no shot hangs in the air beside her (fresh review, January 1).
  var mover=film_class.new(home,"vega")
  var hand:=1
  var over:=false
  var turns:=0
  var at_time:=0.0
  for i in 300:
   at_time+=1.0/60
   var go:=-1.0 if i<60 else 0.0 if i<110 else -1.0 if i<160 else 1.0 if i<220 else 0.0
   mover.pose(at_time,absf(go),go,0,-1,-1)
   if not mover.turn_cuts.is_empty() and mover.vega_tip==mover.turn_cuts.tips[0]:
    over=true
    continue
   var now_hand:=-1 if mover.tip.x<-.3 else 1
   if now_hand!=hand:
    assert(over,"Vega's cannon jumps to the other shoulder at picture %d"%i)
    turns+=1
   hand=now_hand
   over=false
   if mover.state.ends_with("_out") and mover.vega_tip.is_empty(): assert(mover.tip.x>0,"the shot hangs beside her after a stop")
  assert(turns==4,"she turned %d times, not 4"%turns)
  film_class.vega_rhythm=old_way
  # In the hop too: the shot leaves the open end of the raised barrel, for both heroines. It came out of the air at her hip (January 1).
  film_class.nyx_runs=true
  for name in ["vega","nyx"]:
   var high=film_class.new(home,name)
   var clock:=0.0
   var raised:=0
   for i in 60:
    clock+=1.0/60
    high.hop=i/60.0
    high.pose(clock,0.0,0.0,0,-1,-1)
    if high.hop_tip==Vector2.ZERO or high.hop>=film_class.HOP_TIME: continue
    raised+=1
    var box:Vector4=high.paint.get_shader_parameter("box")
    var off:=minf(absf(high.tip.y-box.y-box.w),absf(high.tip.x-box.x-box.z))
    assert(off<.45,"%s hops, the shot is %.2f away from the barrel"%[name,off])
   assert(raised>20,"%s hardly hopped: %d"%[name,raised])
  film_class.nyx_runs=was
 print("Vega's pieces passed ",many)
 quit()
