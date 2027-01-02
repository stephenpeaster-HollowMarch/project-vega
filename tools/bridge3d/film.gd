extends RefCounted

# Plays the commander from frames cut out of video, so hair, cloth and weight
# move the way they did in the clip. Everything follows battle time: a paused
# or replayed tick always shows the same frame.
const TALL:=5.15 # metres from sole to hair
const PIXELS:=452.0 # the same distance in the clip
# Where the muzzle is while standing and while running, for each commander.
const TIPS:={"vega":[Vector3(.60,4.62,-.45),Vector2(2.05,4.35)],"nyx":[Vector3(1.86,3.62,-.45),Vector2(1.98,3.78)]}
# How far into the fall a direct hit bends her.
const BUCKLE:={"vega":6.4,"nyx":9.0}
const RATE:=24.0
const STRIDE:=30.0
# How long the pose after a boss takes, and the fall at the end of a run.
const WIN_TIME:=4.0
const FALL_TIME:=3.7
# A quick hop with the gun held high, for every hundred soldiers.
const HOP_TIME:=.80
const HOP_HIGH:=1.35
var hop:=-1.0
var stride:=0.0 # how fast she moves up or down the road, 0 to 1
var clips:Dictionary={}
var sizes:=[Vector2.ONE,Vector2.ONE,Vector2.ONE,Vector2.ONE]
var bare:=false # no weapon yet
var bare_sheet:Texture2D # only held while she needs it
var hip_sheet:Texture2D # and so is this one
# After a boss: hip out, weapon at rest, a look back over her shoulder. Then she
# swings it up and is ready again. Filmed at the size she has in play.
var proud:=-1.0
var after:=0 # 0 his film just ended, 1 there was none, 2 the last boss: she stays
const HIP_UNTIL:=[3.3,3.3,1e9]
const TURN_RATE:=48.0 # how fast she drops into it when no film led there
var moved_on:=false
const BACK_UNTIL:=48
var quad:=MeshInstance3D.new()
var paint:=ShaderMaterial.new()
var cast:=MeshInstance3D.new() # her shadow, drawn before the squad
var cast_ink:=ShaderMaterial.new()
const CAST_SHARED:=["sheet","rect","box","sway","lain"]
func cast_on():
 cast.visible=quad.visible and quad.is_visible_in_tree()
 for what in CAST_SHARED:
  var value:Variant=paint.get_shader_parameter(what)
  if value!=null: cast_ink.set_shader_parameter(what,value)
var state:="idle"
var since:=0.0
var last:=-1.0
var side:=1
var who:="vega"
var sheets:Array[Texture2D]=[]
var tip:=Vector3(.62,4.55,-.4)
var port:=Vector2.ZERO # from the muzzle to where the empty shells leave, metres; zero: the old cannon that points to the side
func port_in(sheet:Dictionary)->Vector2: return Vector2(sheet.port[0],sheet.port[1])*TALL/float(sheet.tall) if sheet.has("port") else Vector2.ZERO

func _init(parent:Node3D,name_of:="vega"):
 who=name_of
 tip=TIPS[who][0]
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://stage/%s_film.json"%who))
 for page in 4:
  var part:Dictionary=data[["play","scene","bare","hip"][page]]
  sizes[page]=Vector2(part.size[0],part.size[1])
  for name in part.clips: clips[name]={"page":page,"frames":part.clips[name]}
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for shade in [1.0,0.0]:
  for uv in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
   st.set_uv(uv)
   st.set_uv2(Vector2(shade,0))
   st.add_vertex(Vector3(uv.x-.5,1-uv.y,0))
 quad.mesh=st.commit()
 quad.custom_aabb=AABB(Vector3(-6,-1,-4),Vector3(12,10,8))
 paint.shader=preload("res://stage/film.gdshader")
 # After the squad and the marks on the road, so nothing is painted over her.
 paint.render_priority=4
 quad.material_override=paint
 quad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(quad)
 cast_ink.shader=preload("res://stage/film_shade.gdshader")
 cast_ink.render_priority=1
 cast.mesh=quad.mesh
 cast.custom_aabb=quad.custom_aabb
 cast.material_override=cast_ink
 cast.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 quad.add_child(cast)

func show_frame(name:String,index:int,kick:=0.0):
 var clip:Dictionary=clips[name]
 var frame:Array=clip.frames[clampi(index,0,clip.frames.size()-1)]
 var page:int=clip.page
 var unit:float=TALL/PIXELS*frame[6]
 var size:Vector2=sizes[page]
 # Only the commander on the field takes up texture memory.
 if sheets.is_empty(): sheets=[null,null]
 if page<2 and sheets[page]==null: sheets[page]=load("res://stage/%s_%s.png"%[who,"play" if page==0 else "scene"])
 if page==2 and bare_sheet==null: bare_sheet=load("res://stage/%s_bare.png"%who)
 if page==3: get_ready()
 paint.set_shader_parameter("sheet",hip_sheet if page==3 else bare_sheet if page==2 else sheets[page])
 var cut:=Vector4(frame[0]/size.x,frame[1]/size.y,frame[2]/size.x,frame[3]/size.y)
 # An eighth value means the same pixels seen in a mirror.
 if frame.size()>7: cut=Vector4(cut.x+cut.z,cut.y,-cut.z,cut.w)
 paint.set_shader_parameter("rect",cut)
 paint.set_shader_parameter("sway",Vector2(0,1))
 paint.set_shader_parameter("fine",2.0)
 paint.set_shader_parameter("plait",Vector4.ZERO)
 # Recoil presses her down and back a touch. The boots stay put.
 paint.set_shader_parameter("box",Vector4(frame[4]*unit,-(frame[5]+frame[3])*unit,frame[2]*unit,frame[3]*unit*(1-.012*kick)))
 paint.set_shader_parameter("glow",kick)

func get_ready():
 if hip_sheet==null: hip_sheet=load("res://stage/%s_hip.png"%who)

# False once she is back in her stance, or as soon as she has to run.
func stand_proud(effort:float)->bool:
 if proud<0:
  moved_on=false
  return false
 if effort>.35 and after!=2: moved_on=true
 if moved_on:
  hip_sheet=null
  return false
 var rise:int=clips.back.frames.size()
 var into:=0.0 if after==0 else rise/TURN_RATE
 if proud<into:
  show_frame("back",rise-1-int(proud*TURN_RATE))
  return true
 if proud<HIP_UNTIL[after]:
  # Out and back, and it always arrives at the frame the way back starts from.
  var many:int=clips.hip.frames.size()
  var left:float=(HIP_UNTIL[after] if after!=2 else 600.0)-proud
  var step:=int(fposmod(left*RATE*.5,2*many-2))
  show_frame("hip",many-1-step if step<many else step-many+1)
  return true
 var step:=int((proud-HIP_UNTIL[after])*RATE)
 # The last steps of the film lead into her old stance, the sharp one takes over there.
 if step>=(BACK_UNTIL if sharp and who=="vega" else rise):
  moved_on=true
  hip_sheet=null
  return false
 show_frame("back",step)
 return true

# Her neutral stance, the one Stephen likes, drawn sharp from her master picture.
# One drawing of her body and one of her braid. The braid swings and she breathes
# in the same rhythm as the film frames it replaced. His yes: December 31.
var sharp:=true
# Nyx the same way: stance with swinging ponytails and the fall. Off until Stephen has seen it beside today's.
static var nyx_sharp:=true # live since January 1
static var nyx_runs:=true # live since January 1, 7:46 PM, his yes (pop-up)
func drawn()->bool: return sharp and (who=="vega" or nyx_sharp)
var stance_sheet:Texture2D
var stance:Dictionary={}
const SWING:=2.0 # seconds there and back
func fetch_stance():
 stance_sheet=load("res://stage/%s_stance.png"%who)
 stance=JSON.parse_string(FileAccess.get_file_as_string("res://stage/%s_stance.json"%who))
func stand(now:float,kick:float)->bool:
 if not drawn(): return false
 if stance_sheet==null: fetch_stance()
 var unit:float=TALL/float(stance.tall)
 var size:=Vector2(stance.size[0],stance.size[1])
 var at:Array=stance.body
 var plait:Array=stance.braid
 var turn:=now*TAU/SWING
 var root_swing:=.5-.5*cos(turn)
 var tip_swing:=.5-.5*cos(turn-.95)
 var breath:=1-.011*root_swing-.010*kick
 paint.set_shader_parameter("sheet",stance_sheet)
 paint.set_shader_parameter("rect",Vector4(at[0]/size.x,at[1]/size.y,at[2]/size.x,at[3]/size.y))
 paint.set_shader_parameter("box",Vector4(at[4]*unit,-(at[5]+at[3])*unit,at[2]*unit,at[3]*unit))
 paint.set_shader_parameter("plait",Vector4(plait[0]/size.x,plait[1]/size.y,plait[2]/size.x,plait[3]/size.y))
 paint.set_shader_parameter("plait_at",Vector4((plait[4]-at[4])/at[2],(plait[5]-at[5])/at[3],plait[2]/float(at[2]),plait[3]/float(at[3])))
 # Vega's braid swings out to one side, Nyx's two ponytails blow to and fro.
 paint.set_shader_parameter("bend",Vector2(-root_swing,-tip_swing)*118.0/at[2] if who=="vega" else Vector2(.35*sin(turn),sin(turn-.95))*46.0/at[2])
 paint.set_shader_parameter("sway",Vector2(.004*sin(turn),breath))
 paint.set_shader_parameter("fine",4.0)
 paint.set_shader_parameter("glow",kick)
 tip=Vector3(stance.tip[0]*unit,stance.tip[1]*unit*breath,TIPS[who][0].z)
 port=port_in(stance)
 return true

# Her run, today's poses drawn sharp: eight drawings a stride, at today's speed.
# Between two drawings her head glides on while the boots stay where they are.
# Run and fall are cut into rows (slice.py). In the menu they come in one by one, so
# no single moment has to unpack them all. A row that is missing is fetched at once.
var run_cuts:Dictionary=cuts_of("run")
var fall_cuts:Dictionary=cuts_of("fall")
var nyx_cuts:Dictionary={} # her fall, only read when it is needed
var nyx_run:Dictionary={} # her run, the same
var up_cuts:Dictionary={} # getting up after CONTINUE, only read when it is needed
var rows:Dictionary={}
const PIECE_EVERY:=9 # pictures between two pieces
var since_piece:=0
static func cuts_of(name:String)->Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("res://stage/vega_%s.json"%name))
func my_cuts(name:String)->Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("res://stage/%s_%s.json"%[who,name]))
func row(name:String,index:int)->Texture2D:
 var key:="%s_%d"%[name,index]
 if not rows.has(key): rows[key]=load("res://stage/%s_%s.png"%[who,key])
 return rows[key]
# Getting up: fetched row by row while the countdown runs, given back once she stands. False when everything is there.
func fetch_rise()->bool:
 if not drawn(): return false
 if up_cuts.is_empty(): up_cuts=my_cuts("up")
 for i in up_cuts.rows.size():
  if not rows.has("up_%d"%i):
   row("up",i)
   return true
 return false
func drop_rise():
 for i in up_cuts.get("rows",[]).size(): rows.erase("up_%d"%i)
# The next piece she will need. False when everything is there.
func fetch_piece()->bool:
 if not sharp: return false
 if who!="vega":
  if not nyx_runs: return false
  if nyx_hop.is_empty(): nyx_hop=my_cuts("hop")
  for name in ["run","hop"]:
   for i in (her_run() if name=="run" else nyx_hop).rows.size():
    if not rows.has("%s_%d"%[name,i]):
     row(name,i)
     return true
  return false
 if bare_sheet==null:
  bare_sheet=load("res://stage/vega_bare.png")
  return true
 if stance_sheet==null:
  fetch_stance()
  return true
 if vega_rhythm and turn_cuts.is_empty(): turn_cuts=my_cuts("turn")
 for name in ["run","fall","turn"] if vega_rhythm else ["run","fall"]:
  for i in (run_cuts if name=="run" else fall_cuts if name=="fall" else turn_cuts).rows.size():
   if not rows.has("%s_%d"%[name,i]):
    row(name,i)
    return true
 return false
func her_run()->Dictionary:
 if nyx_run.is_empty(): nyx_run=my_cuts("run")
 return nyx_run
# mirrored: the same drawing seen in a mirror, as the film has always shown Nyx running to the left
func lay(name:String,cuts:Dictionary,cut:Array,mirrored:=false):
 var index:=0
 while index+1<cuts.rows.size() and cut[1]>=cuts.rows[index+1][0]: index+=1
 var top:float=cuts.rows[index][0]
 var size:=Vector2(cuts.size[0],cuts.rows[index][1])
 var unit:float=TALL/float(cuts.tall)
 paint.set_shader_parameter("sheet",row(name,index))
 var wide:float=-cut[2] if mirrored else cut[2]
 var from:float=cut[0]+cut[2] if mirrored else cut[0]
 var side_x:float=-(cut[4]+cut[2]) if mirrored else cut[4]
 paint.set_shader_parameter("rect",Vector4(from/size.x,(cut[1]-top)/size.y,wide/size.x,cut[3]/size.y))
 paint.set_shader_parameter("box",Vector4(side_x*unit,-(cut[5]+cut[3])*unit,cut[2]*unit,cut[3]*unit))
 paint.set_shader_parameter("plait",Vector4.ZERO)
 paint.set_shader_parameter("sway",Vector2(0,1))
 paint.set_shader_parameter("fine",3.0)
 paint.set_shader_parameter("glow",0.0)
const STEPS:={
 "right_in":[["steps",0],["right",5],["right",6]],
 "right_out":[["right",1],["right",2],["steps",1],[]],
 "left_in":[["steps",2],["left",5],["left",6]],
 "left_out":[["left",1],["steps",3],[],[]]}
# Nyx: eighteen drawings a stride as in her film, then one leaning into the run (18) and one of the first push (19). -1 is her stance.
# Setting off she pushes with the right boot, pushes with the left one (14), and from there the stride goes on. She stops on the boot
# that is down, and if she is in the air she lands first (she popped from flying to standing, January 1).
const NYX_IN:=[18,19,14]
func nyx_stops(at:int)->Array:
 if at in [2,3,4,5]: return [19,18] # the right boot stands: back through the push
 if at==15: return [17,2,19,18] # she has just pushed off: through the air, down on the right boot
 if at in [16,17,0,1]: return [2,19,18] # the right boot is about to land
 var way:=[]
 while at+2<=14: # the left boot carries her, the right one swings through and comes down beside it
  at+=2
  way.append(at)
 return way+[18]
# The moment the cannon changes sides: it swings past upright in front of her, its barrel over the shoulder it comes from (20).
const NYX_TURN:=20
var gun_side:=1 # where her cannon is on the screen now, 1 is right
var crossing:=false # the run that begins now goes to the other side
# The rhythm of her stride. Each step: six drawings on the ground, three in the air. She crosses the road three times faster than legs of her
# length can step, so at an even pace the standing boot slid over the road (today's fault too). Now the boot is on the road for less than
# a tenth of a second, then she flies. Steps as quick as in a real sprint: at the old number of steps she hung in the air for too long.
const STEP_TIME:=.22
const ON_GROUND:=.08
const BOUND:=.16 # how high the flight carries her, in metres, on top of what the drawings have
func stride_at(seconds:float)->float: # the place in her eighteen drawings, 2 to 20
 var step:=seconds/STEP_TIME
 var one:=fposmod(step,1.0)*STEP_TIME
 var at:=one/ON_GROUND*6.0 if one<ON_GROUND else 6.0+(one-ON_GROUND)/(STEP_TIME-ON_GROUND)*3.0
 return 2.0+at+(9.0 if int(floorf(step))%2!=0 else 0.0)
func flying(seconds:float)->float: return sin(PI*clampf((fposmod(seconds/STEP_TIME,1.0)*STEP_TIME-ON_GROUND)/(STEP_TIME-ON_GROUND),0,1))*BOUND
var aloft:=0.0
# She sets off with the left boot nearly at the end of its step (drawing 15).
const NYX_RUNS_FROM:=STEP_TIME+ON_GROUND*4.0/6.0
func nyx_way()->Array:
 if state.ends_with("_in"): return ([NYX_TURN] if crossing else [])+NYX_IN
 return nyx_stops(in_stride)+([NYX_TURN] if state.begins_with("left") else [])
var shown:=-1 # the drawing of her run that is on the screen, -1: none
var in_stride:=0 # the drawing of the stride she was in last
func nyx_on(now:float,kick:float)->bool:
 var cuts:=her_run()
 var left:=state.begins_with("left")
 var pick:=0
 var glide:=Vector2.ZERO
 aloft=0.0
 if state in ["right","left"]:
  var at:=fposmod(stride_at(since+NYX_RUNS_FROM),18)
  aloft=flying(since+NYX_RUNS_FROM)
  pick=int(at)
  in_stride=pick
  var here:Array=cuts.heads[pick]
  var next:Array=cuts.heads[(pick+1)%18]
  glide=Vector2((next[0]-here[0])/here[1]*(-1 if left else 1),next[1]/here[1]-1)*(at-pick)
 else:
  var way:Array=nyx_way()+([-1] if state.ends_with("_out") else [])
  pick=way[mini(int(since*STRIDE),way.size()-1)]
  if state.ends_with("_in"): in_stride=0 # stopped at once, she still stands on the right boot
  if pick<0:
   shown=-1
   return stand(now,kick)
 shown=pick
 if pick!=NYX_TURN: gun_side=-1 if left else 1
 lay("run",cuts,cuts.run[pick],left if pick!=NYX_TURN else gun_side<0)
 if aloft>0:
  var box:Vector4=paint.get_shader_parameter("box")
  paint.set_shader_parameter("box",Vector4(box.x,box.y+aloft,box.z,box.w))
 paint.set_shader_parameter("sway",Vector2(glide.x,(1+glide.y)*(1-.010*kick)))
 paint.set_shader_parameter("glow",kick)
 return true
const VEGA_GROUND:=.055 # only two drawings of each step stand on the road, and the boot goes back less in them
static var vega_rhythm:=false # Vega's boots stay on the road too: off until Stephen has seen it
# She runs left with the cannon on her left shoulder and stands with it on the right one. It jumped across in one picture (January 1). Now she
# swings it over her head, pointing away from us: one drawing for both ways.
var turn_cuts:Dictionary={}
func vega_way()->Array:
 if not vega_rhythm: return STEPS[state]
 if state=="left_out": return [["left",1],["steps",3],["turn",0],[]]
 return ([["turn",0]] if crossing and state.ends_with("_in") else [])+STEPS[state]
# With the cannon over her head, both hands at its sides, she does not fire: no flash, no shot, no glow (fresh review, January 1).
func lifts()->bool: return who=="vega" and not turn_cuts.is_empty() and vega_tip==turn_cuts.tips[0]
var vega_tip:=[] # the open end of her barrel in the running drawing that is on the screen, [] while she stands
func run_on(now:float,kick:float)->bool:
 vega_tip=[]
 if who=="vega": aloft=0.0
 if sharp and who=="nyx" and nyx_runs and state!="idle": return nyx_on(now,kick)
 if not sharp or who!="vega": return false
 if state=="idle" or not (STEPS.has(state) or run_cuts.has(state)): return false
 var cut:Array
 var glide:=Vector2.ZERO
 if state in ["right","left"]:
  var cuts:Array=run_cuts[state]
  var heads:Array=run_cuts.heads[state]
  var many:=cuts.size()
  var at:=fposmod(since*STRIDE*.5,many)
  # The rhythm of Nyx for her too. Each of her steps has two drawings on the road (1 and 2) and two in the air (3 and the next 0, where the
  # boot reaches for the road). She comes out of her first push, so she begins in the air.
  aloft=0.0
  if vega_rhythm:
   var gone:=since+VEGA_GROUND+STEP_TIME
   var one:=fposmod(gone/STEP_TIME,1.0)*STEP_TIME
   var beat:=one/VEGA_GROUND*2.0 if one<VEGA_GROUND else 2.0+(one-VEGA_GROUND)/(STEP_TIME-VEGA_GROUND)*2.0
   at=fposmod(1.0+4.0*(int(floorf(gone/STEP_TIME))%2)+beat,many)
   aloft=sin(PI*clampf((one-VEGA_GROUND)/(STEP_TIME-VEGA_GROUND),0,1))*BOUND
  var step:=int(at)
  cut=cuts[step]
  vega_tip=run_cuts.tips[state][step]
  var here:Array=heads[step]
  var next:Array=heads[(step+1)%many]
  glide=Vector2((next[0]-here[0])/here[1],next[1]/here[1]-1)*(at-step)
 else:
  # The step into the run and out of it, picture for picture as in the film.
  var steps:=vega_way()
  var way:Array=steps[mini(int(since*STRIDE),steps.size()-1)]
  if way.is_empty(): return stand(now,kick)
  if way[0]=="turn":
   if turn_cuts.is_empty(): turn_cuts=my_cuts("turn")
   aloft=0.0
   lay("turn",turn_cuts,turn_cuts.turn[0])
   paint.set_shader_parameter("glow",0.0)
   vega_tip=turn_cuts.tips[0]
   return true
  cut=run_cuts[way[0]][way[1]]
  vega_tip=run_cuts.tips[way[0]][way[1]]
 gun_side=-1 if state.begins_with("left") else 1
 lay("run",run_cuts,cut)
 if vega_rhythm and aloft>0 and state in ["right","left"]:
  var box:Vector4=paint.get_shader_parameter("box")
  paint.set_shader_parameter("box",Vector4(box.x,box.y+aloft,box.z,box.w))
 paint.set_shader_parameter("plait",Vector4.ZERO)
 paint.set_shader_parameter("fine",3.0)
 paint.set_shader_parameter("sway",Vector2(glide.x,(1+glide.y)*(1-.010*kick)))
 paint.set_shader_parameter("glow",kick)
 return true

# Her fall in today's poses, drawn sharp: which drawing stands for which film
# frame. The first three frames are still her stance.
const FALLS:=[-1,-1,-1,0,0,1,1,1,2,2,3,3,4,5,5,5,6,6,6,6,6,6,7,7,7,7,7,7,7,8,9,10,11,11,11]
# The hop: she winds up, swings the cannon and holds it high.
const HOPS:=[-1,-1,0,1,2,3,3,3]
# Nyx goes down on both knees and stays there, the wind in her hair.
const NYX_FALLS:=[-1,-1,-1,0,0,1,1,2,2,3,3,4,4,5,6,6,7,7,7,7,7,7,8,8,8,8,8,9,9,9,9,9,10,10,10,10]
# Nyx lifts her cannon, holds it high and lets it down again. -2 is the drawing in which she leans into her run: her weight shifts and her
# hair starts to swing. Without it she jumped from standing into the hop in one picture (January 1).
const NYX_HOPS:=[-1,-2,0,0,1,1,2,2,3,3,2,2,1,1,0,-2]
const NYX_LEANS:=18
var nyx_hop:Dictionary={}
# The open end of the barrel in each hop drawing, from her middle on the ground. The shot came out of the air at her hip while the
# weapon was up over her head (found by a fresh reviewer, January 1).
const HOP_TIPS:={"vega":[[295,278],[344,573],[239,814],[76,810]],"nyx":[[281,478],[282,595],[217,694],[153,735]]}
var hop_tip:=Vector2.ZERO
func leap(now:float,frame:int,part:float=0.0)->bool: # part: how much of the hop is over, 0 to 1
 hop_tip=Vector2.ZERO
 if sharp and who=="nyx" and nyx_runs:
  var high:int=NYX_HOPS[clampi(int(part*NYX_HOPS.size()),0,NYX_HOPS.size()-1)]
  if high==-1: return stand(now,0)
  if high==-2:
   lay("run",her_run(),her_run().run[NYX_LEANS])
   hop_tip=Vector2(her_run().tips[NYX_LEANS][0],her_run().tips[NYX_LEANS][1])*TALL/float(her_run().tall)
   return true
  if nyx_hop.is_empty(): nyx_hop=my_cuts("hop")
  lay("hop",nyx_hop,nyx_hop.hop[high])
  hop_tip=Vector2(HOP_TIPS.nyx[high][0],HOP_TIPS.nyx[high][1])*TALL/float(nyx_hop.tall)
  return true
 if not sharp or who!="vega": return false
 var pick:int=HOPS[clampi(frame,0,HOPS.size()-1)]
 if pick<0: return stand(now,0)
 lay("fall",fall_cuts,fall_cuts.hop[pick])
 hop_tip=Vector2(HOP_TIPS.vega[pick][0],HOP_TIPS.vega[pick][1])*TALL/float(fall_cuts.tall)
 return true
func sink(now:float,frame:float)->bool:
 if not drawn(): return false
 var steps:Array=FALLS if who=="vega" else NYX_FALLS
 var at:=clampf(frame,0,steps.size()-1)
 var pick:int=steps[int(at)]
 if pick<0:
  if not stand(now,0): return false
  # Her knees give a little before the weapon slips.
  paint.set_shader_parameter("sway",Vector2(-.004*at,1-.011*at))
  return true
 if who=="nyx":
  if nyx_cuts.is_empty(): nyx_cuts=JSON.parse_string(FileAccess.get_file_as_string("res://stage/nyx_fall.json"))
  lay("fall",nyx_cuts,nyx_cuts.fall[pick])
  var on:=at-steps.find(pick)
  paint.set_shader_parameter("sway",Vector2(0,1-.014*on if pick<5 else 1+.014*sin(at*1.15)))
  return true
 lay("fall",fall_cuts,fall_cuts.fall[pick])
 # On her knees she breathes heavily, on the ground only faintly. Before that
 # every drawing goes on sinking until the next one takes over.
 var gone:=at-FALLS.find(pick)
 var tall:=1-.012*gone
 if pick in [5,6,7]: tall=1+.016*sin(at*1.15)-.004*gone
 elif pick>=8: tall=1+.010*sin(at*1.15)
 paint.set_shader_parameter("sway",Vector2(0,tall))
 return true

# The start of a level. She walks in with empty hands, looks back at us over her
# shoulder and pops her hip on the beat while she says her line.
var entrance:=-1.0
var walk_in:=1.55
var start_sheet:Texture2D
var start_cuts:Dictionary={}
const BEATS:=[[.12,0],[.52,1],[.74,2],[1.72,1],[1.86,0]] # until when, which drawing
func enter_stage(now:float):
 var t:=entrance-walk_in
 if t<0:
  show_frame("bare_run",int(fposmod(entrance*15,clips.bare_run.frames.size())))
  return
 if start_sheet==null:
  start_sheet=load("res://stage/%s_start.png"%who)
  start_cuts=JSON.parse_string(FileAccess.get_file_as_string("res://stage/%s_start.json"%who))
 var pick:=-1
 for beat in BEATS:
  if t<float(beat[0]):
   pick=int(beat[1])
   break
 if pick<0:
  show_frame("bare_idle",0)
  return
 var cut:Array=start_cuts.cuts[pick]
 var unit:float=TALL*.985/float(start_cuts.tall)
 var size:=Vector2(start_cuts.size[0],start_cuts.size[1])
 paint.set_shader_parameter("sheet",start_sheet)
 paint.set_shader_parameter("rect",Vector4(cut[0]/size.x,cut[1]/size.y,cut[2]/size.x,cut[3]/size.y))
 paint.set_shader_parameter("box",Vector4(cut[4]*unit,-(cut[5]+cut[3])*unit,cut[2]*unit,cut[3]*unit))
 paint.set_shader_parameter("plait",Vector4.ZERO)
 paint.set_shader_parameter("fine",4.0)
 paint.set_shader_parameter("glow",0.0)
 # Every new drawing lands with a little squash, then she breathes.
 var from:=0.0
 for beat in BEATS:
  if t<float(beat[0]): break
  from=float(beat[0])
 var fresh:=t-from
 var squash:=1-.030*exp(-fresh*15)*cos(fresh*34)-.006*(.5-.5*cos(now*PI))
 paint.set_shader_parameter("sway",Vector2(.010*exp(-fresh*9)*sin(fresh*24),squash))

# How many pictures setting off or stopping takes
func steps_long()->int: return nyx_way().size() if who=="nyx" and nyx_runs and sharp else vega_way().size() if who=="vega" and vega_rhythm and sharp else clips[state].frames.size()
func enter(next:String):
 if next=="idle": gun_side=1
 elif next.ends_with("_in"): crossing=gun_side!=(-1 if next.begins_with("left") else 1)
 state=next
 since=0.0

# speed: sideways motion from -1 to 1. effort: 0 standing, 1 running.
var rising:=false # after CONTINUE she gets back on her feet
var risen:=0.0 # for how long she has been getting up
# Getting up after CONTINUE, drawing by drawing: how long she takes for each one (film frame, seconds). On her knees she
# takes a breath. Played simply backward she shot up from the ground in a tenth of a second.
const UP:=[[33,.20],[31,.12],[30,.13],[29,.14],[24,.12],[14,.30],[12,.14],[10,.12],[8,.11],[6,.10],[3,.10],[0,.06]]
const UP_TIME:=1.64
# Vega has her own drawings for it: up on her forearm, one knee, she takes the cannon, stands up and swings it
# onto her shoulder. How long each drawing stays, in sixtieths of a second. The first one is her lying there.
const RISE:=[4,4,4,4,4,5,6,4,3,3,3,3,4,3,3,3,5,8,4,3,3,3,3,3,3,4,4,3,4,4,4,7,3,3,3,3,3,3,3,3,3,3,3,7,4,5]
const STANDS:=18 # from this drawing on both boots or one of them carry her
# Nyx: a breath on her knees, she leans over and takes her cannon by the handle, one boot, a step, up, and the barrel snaps round.
const NYX_RISE:=[10,8,5,4,4,5,4,4,4,5,4,4,4,4,4,4,4,4,4,4,4,4,4,5,5,5,5]
const NYX_STANDS:=14
func rises()->Array: return RISE if who=="vega" else NYX_RISE
func up_time()->float:
 if not drawn(): return UP_TIME
 var all:=0.0
 for ticks in rises(): all+=ticks
 return all/60.0
func rise(now:float)->bool:
 if not drawn(): return false
 if up_cuts.is_empty(): up_cuts=my_cuts("up")
 var t:=risen*60.0
 var long:=rises()
 for i in long.size():
  if t>=long[i]:
   t-=long[i]
   continue
  paint.set_shader_parameter("lain",.45*(1-smoothstep(18,21.5,i+t/long[i])) if who=="vega" else .30*(1-smoothstep(11,14,i+t/long[i]))) # Nyx kneels: her cannon lies a little further back than her boots
  if i==0:
   lay("up",up_cuts,up_cuts.up[0])
   paint.set_shader_parameter("pure",1.0)
   paint.set_shader_parameter("fine",5.0)
   paint.set_shader_parameter("sway",Vector2(0,1+.010*sin(now*3.4))) # she breathes
   return true
  lay("up",up_cuts,up_cuts.up[i-1])
  paint.set_shader_parameter("pure",1.0)
  paint.set_shader_parameter("fine",5.0) # her outline lights her: softly, or the end of the cannon draws a line across her leg
  # Between two drawings her head glides on, over to the next one, while the boots stay where they are (as when she runs).
  var heads:Array=up_cuts.head
  var here:=Vector2(heads[i-1][0],heads[i-1][1])
  var before:Vector2=here if i<2 else Vector2(heads[i-2][0],heads[i-2][1])
  var after:Vector2=here if i>=heads.size() else Vector2(heads[i][0],heads[i][1])
  var u:float=t/long[i]
  var to:=(here+before)*.5
  to=to.lerp(here,u*2) if u<.5 else here.lerp((here+after)*.5,u*2-1)
  var carried:=i>=(STANDS if who=="vega" else NYX_STANDS) # as long as she lies and kneels she only grows
  paint.set_shader_parameter("sway",Vector2(clampf((to.x-here.x)/here.y,-.05,.05) if carried else 0.0,clampf(to.y/here.y,.955,1.045) if carried else 1.0)) # and what lies on the road lies still
  return true
 return stand(now,0)
func up_frame(seconds:float)->float:
 var t:=seconds
 var last:float=clips.fall.frames.size()-1
 if who!="vega": return last*(1-smoothstep(0,1,clampf(seconds/UP_TIME,0,1)))
 for step in UP:
  if t<step[1]: return float(step[0])
  t-=step[1]
 return 0.0
func pose(now:float,effort:float,speed:float,kick:float,cheer:float,fall:float,hurt:=-1.0):
 # What the menu had no time for comes in while she walks up, a piece at a time.
 if since_piece>=PIECE_EVERY:
  since_piece=0
  fetch_piece()
 since_piece+=1
 var dt:=now-last
 if dt<0 or dt>.5:
  enter("idle")
  dt=0
 last=now
 paint.set_shader_parameter("lain",0.0)
 paint.set_shader_parameter("pure",0.0)
 if fall>=0:
  if rising and rise(now):
   paint.set_shader_parameter("burn",0.0)
   return
  # Two short white blinks as the last blow lands, then her own colours.
  paint.set_shader_parameter("burn",.9 if not rising and (fall<.07 or (fall>.16 and fall<.23)) else 0.0)
  var way_down:float=clampf(fall/FALL_TIME,0,1)*(clips.fall.frames.size()-1)
  if not sink(now,way_down): show_frame("fall",int(way_down))
  return
 if stand_proud(effort):
  paint.set_shader_parameter("burn",0.0)
  tip=TIPS[who][0]
  enter("idle")
  return
 if cheer>=0 and cheer<WIN_TIME and clips.has("win"):
  paint.set_shader_parameter("burn",0.0)
  show_frame("win",int(cheer/WIN_TIME*clips.win.frames.size()))
  return
 paint.set_shader_parameter("burn",0.0)
 if bare and entrance>=0:
  enter_stage(now)
  return
 if bare:
  # Empty hands: she jogs when she moves, in any direction, else she waits.
  since+=dt
  var way:="bare_run" if effort>.12 or stride>.12 else "bare_idle"
  if state!=way: enter(way)
  var many:int=clips[way].frames.size()
  if way=="bare_run": show_frame(way,int(fposmod(since*26,many)))
  else:
   var round_trip:=2*many-2
   var step:=int(fposmod(now*9,round_trip))
   show_frame(way,round_trip-step if step>=many else step)
  return
 if state.begins_with("bare"):
  enter("idle")
  bare_sheet=null
  start_sheet=null
 if hurt>=0 and hurt<.62:
  # She buckles under a direct hit and catches herself.
  var bend:=sin(PI*clampf(hurt/.62,0,1))
  paint.set_shader_parameter("burn",1.0 if hurt<.03 else maxf(0,.75-hurt*2.2))
  if not sink(now,bend*BUCKLE[who]): show_frame("fall",int(bend*BUCKLE[who]))
  return
 if hop>=0 and hop<HOP_TIME:
  var h:=hop/HOP_TIME
  var air:=clampf((h-.14)/.66,0,1)
  # Crouch, spring up as the gun swings overhead, land and settle.
  # Nyx has no hop frames of her own yet and lifts off in her ready stance.
  var shot:=int(clips.hop.frames.size()*clampf(h/.86,0,.999)) if clips.has("hop") and h<.86 else 0
  if leap(now,shot,clampf(h/.86,0,.999)): pass
  elif clips.has("hop"): show_frame("hop",shot)
  else: show_frame("idle",0)
  var squash:=1-.10*sin(PI*clampf(h/.16,0,1))-.08*sin(PI*clampf((h-.80)/.20,0,1))
  var low:Vector4=paint.get_shader_parameter("box")
  paint.set_shader_parameter("box",Vector4(low.x,low.y*squash+HOP_HIGH*sin(PI*air),low.z,low.w*squash))
  tip=(TIPS[who][0] if hop_tip==Vector2.ZERO else Vector3(hop_tip.x,hop_tip.y*squash,TIPS[who][0].z))+Vector3(0,HOP_HIGH*sin(PI*air),0)
  enter("idle")
  return
 since+=dt
 var going:=effort>.35
 var way:=side
 if absf(speed)>.12: way=1 if speed>0 else -1
 var name:String="right" if way>0 else "left"
 if going:
  if way!=side or not state.begins_with(name) or state.ends_with("_out"):
   side=way
   enter(name+"_in")
  elif state.ends_with("_in") and since*STRIDE>=steps_long(): enter(name)
 elif state!="idle":
  if not state.ends_with("_out"): enter(("right" if side>0 else "left")+"_out")
  elif since*STRIDE>=steps_long(): enter("idle")
 if state=="idle" and stand(now,kick): return
 var frames:int=clips[state].frames.size()
 var index:int
 if state=="idle":
  # Out and back, so the wind breathes without a seam.
  var span:=2*frames-2
  index=int(fposmod(now*RATE*.5,span))
  if index>=frames: index=span-index
 elif state=="right" or state=="left": index=int(fposmod(since*STRIDE,frames))
 else: index=mini(frames-1,int(since*STRIDE))
 if state=="idle" or not run_on(now,kick): show_frame(state,index,kick)
 # The muzzle swings with the run.
 var stood:=tip # where her standing drawing put the end of the barrel, if that is what she shows
 var reach:=0.0 if state=="idle" else 1.0 if state in ["right","left"] else .5
 var stand:Vector3=TIPS[who][0]
 var run_at:Vector2=TIPS[who][1]
 tip=Vector3(lerpf(stand.x,run_at.x*side,reach),lerpf(stand.y,run_at.y,reach),stand.z)
 if who=="vega" and sharp and state!="idle" and vega_tip.is_empty(): tip=stood # the last steps of stopping show her stance: the shot hung in the air beside her, then it began a hand short of the barrel's end (January 1)
 if not vega_tip.is_empty(): tip=Vector3(vega_tip[0],vega_tip[1],0)*TALL/float(run_cuts.tall)+Vector3(0,aloft,stand.z) # measured in every drawing
 if not vega_tip.is_empty(): port=port_in(run_cuts)
 # Nyx in the mirror has her cannon on the other side from the first step on (the shot burst out of her back, January 1), and in her
 # own drawings the end of the barrel is measured in every single one.
 if who=="nyx" and state.begins_with("left"): tip.x=lerpf(-stand.x,run_at.x*side,reach)
 if who=="nyx" and nyx_runs and sharp and shown<0: tip=stood # the last steps of stopping are her stance already
 elif who=="nyx" and nyx_runs and sharp and state!="idle":
  var unit:float=TALL/float(her_run().tall)
  tip=Vector3(her_run().tips[shown][0]*unit*(-1 if (gun_side<0 if shown==NYX_TURN else state.begins_with("left")) else 1),her_run().tips[shown][1]*unit+aloft,stand.z)
