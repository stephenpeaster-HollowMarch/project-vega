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
var quad:=MeshInstance3D.new()
var paint:=ShaderMaterial.new()
var state:="idle"
var since:=0.0
var last:=-1.0
var side:=1
var who:="vega"
var sheets:Array[Texture2D]=[]
var tip:=Vector3(.62,4.55,-.4)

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

func show_frame(name:String,index:int,kick:=0.0):
 var clip:Dictionary=clips[name]
 var frame:Array=clip.frames[clampi(index,0,clip.frames.size()-1)]
 var page:int=clip.page
 var unit:float=TALL/PIXELS*frame[6]
 var size:Vector2=sizes[page]
 # Only the commander on the field takes up texture memory.
 if sheets.is_empty(): sheets=[load("res://stage/%s_play.png"%who),load("res://stage/%s_scene.png"%who)]
 if page==2 and bare_sheet==null: bare_sheet=load("res://stage/%s_bare.png"%who)
 if page==3: get_ready()
 paint.set_shader_parameter("sheet",hip_sheet if page==3 else bare_sheet if page==2 else sheets[page])
 var cut:=Vector4(frame[0]/size.x,frame[1]/size.y,frame[2]/size.x,frame[3]/size.y)
 # An eighth value means the same pixels seen in a mirror.
 if frame.size()>7: cut=Vector4(cut.x+cut.z,cut.y,-cut.z,cut.w)
 paint.set_shader_parameter("rect",cut)
 paint.set_shader_parameter("sway",Vector2(0,1))
 paint.set_shader_parameter("fine",2.0)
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
 if step>=rise:
  moved_on=true
  return false
 show_frame("back",step)
 return true

# Her stance while she fires (docs/animation-method.md): every pose drawn from the
# master picture, held for its own time. Between two drawings she leans on
# towards the next one, so nothing jumps. Empty: the old film frames.
var stance:=""
var stance_sheet:Texture2D
var stance_data:Dictionary={}
func stand(now:float,kick:float)->bool:
 if stance=="" or who!="vega": return false
 if stance_sheet==null:
  stance_sheet=load("res://stage/vega_stance.png")
  stance_data=JSON.parse_string(FileAccess.get_file_as_string("res://stage/vega_stance.json"))
 var clip:Dictionary=stance_data[stance]
 var many:int=clip.beat.size()
 var whole:=0.0
 for beat in clip.beat: whole+=beat
 var t:=fposmod(now*60,whole)
 var i:=0
 while t>=clip.beat[i]:
  t-=clip.beat[i]
  i+=1
 # Where her head is right now, on a round path through all poses.
 var f:float=t/clip.beat[i]
 var a:=i if f>=.5 else posmod(i-1,many)
 var half_a:float=clip.beat[a]*.5
 var half_b:float=clip.beat[(a+1)%many]*.5
 var u:float=(t-half_a)/(half_a+half_b) if f>=.5 else (t+half_a)/(half_a+half_b)
 var points:=[]
 for k in 4:
  var at:Array=clip.path[posmod(a-1+k,many)]
  points.append(Vector2(at[0],at[1]))
 var goal:Vector2=points[1].cubic_interpolate(points[2],points[0],points[3],clampf(u,0,1))
 var frame:Array=clip.at[i]
 var unit:float=TALL/PIXELS*frame[6]
 var size:=Vector2(stance_data.size[0],stance_data.size[1])
 var is_at:=Vector2(clip.heads[i][0],clip.heads[i][1])
 var tall:=clampf(goal.y/is_at.y,.95,1.05)*(1-.008*kick)
 var lean:=clampf(goal.x/goal.y-is_at.x/is_at.y,-.09,.09)
 paint.set_shader_parameter("sheet",stance_sheet)
 paint.set_shader_parameter("rect",Vector4(frame[0]/size.x,frame[1]/size.y,frame[2]/size.x,frame[3]/size.y))
 paint.set_shader_parameter("box",Vector4(frame[4]*unit,-(frame[5]+frame[3])*unit,frame[2]*unit,frame[3]*unit))
 paint.set_shader_parameter("sway",Vector2(lean,tall))
 paint.set_shader_parameter("fine",4.0)
 paint.set_shader_parameter("glow",kick)
 var end:=Vector2(clip.tips[i][0],clip.tips[i][1])*unit
 tip=Vector3(end.x+lean*end.y,end.y*tall,TIPS[who][0].z)
 return true

func enter(next:String):
 state=next
 since=0.0

# speed: sideways motion from -1 to 1. effort: 0 standing, 1 running.
func pose(now:float,effort:float,speed:float,kick:float,cheer:float,fall:float,hurt:=-1.0):
 var dt:=now-last
 if dt<0 or dt>.5:
  enter("idle")
  dt=0
 last=now
 if fall>=0:
  # Two short white blinks as the last blow lands, then her own colours.
  paint.set_shader_parameter("burn",.9 if fall<.07 or (fall>.16 and fall<.23) else 0.0)
  show_frame("fall",int(clampf(fall/FALL_TIME,0,1)*(clips.fall.frames.size()-1)))
  return
 if stand_proud(effort):
  paint.set_shader_parameter("burn",0.0)
  tip=TIPS[who][0]
  enter("idle")
  return
 if cheer>=0 and cheer<WIN_TIME:
  paint.set_shader_parameter("burn",0.0)
  show_frame("win",int(cheer/WIN_TIME*clips.win.frames.size()))
  return
 paint.set_shader_parameter("burn",0.0)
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
 if hurt>=0 and hurt<.62:
  # She buckles under a direct hit and catches herself.
  var bend:=sin(PI*clampf(hurt/.62,0,1))
  paint.set_shader_parameter("burn",1.0 if hurt<.03 else maxf(0,.75-hurt*2.2))
  show_frame("fall",int(bend*BUCKLE[who]))
  return
 if hop>=0 and hop<HOP_TIME:
  var h:=hop/HOP_TIME
  var air:=clampf((h-.14)/.66,0,1)
  # Crouch, spring up as the gun swings overhead, land and settle.
  # Nyx has no hop frames of her own yet and lifts off in her ready stance.
  if clips.has("hop"): show_frame("hop",int(clips.hop.frames.size()*clampf(h/.86,0,.999)) if h<.86 else 0)
  else: show_frame("idle",0)
  var squash:=1-.10*sin(PI*clampf(h/.16,0,1))-.08*sin(PI*clampf((h-.80)/.20,0,1))
  var low:Vector4=paint.get_shader_parameter("box")
  paint.set_shader_parameter("box",Vector4(low.x,low.y*squash+HOP_HIGH*sin(PI*air),low.z,low.w*squash))
  tip=TIPS[who][0]+Vector3(0,HOP_HIGH*sin(PI*air),0)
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
  elif state.ends_with("_in") and since*STRIDE>=clips[state].frames.size(): enter(name)
 elif state!="idle":
  if not state.ends_with("_out"): enter(("right" if side>0 else "left")+"_out")
  elif since*STRIDE>=clips[state].frames.size(): enter("idle")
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
 show_frame(state,index,kick)
 # The muzzle swings with the run.
 var reach:=0.0 if state=="idle" else 1.0 if state in ["right","left"] else .5
 var stand:Vector3=TIPS[who][0]
 var run_at:Vector2=TIPS[who][1]
 tip=Vector3(lerpf(stand.x,run_at.x*side,reach),lerpf(stand.y,run_at.y,reach),stand.z)
