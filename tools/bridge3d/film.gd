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
var sizes:=[Vector2.ONE,Vector2.ONE,Vector2.ONE]
var bare:=false # no weapon yet
var bare_sheet:Texture2D # only held while she needs it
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
 for page in 3:
  var part:Dictionary=data[["play","scene","bare"][page]]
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
 paint.set_shader_parameter("sheet",bare_sheet if page==2 else sheets[page])
 var cut:=Vector4(frame[0]/size.x,frame[1]/size.y,frame[2]/size.x,frame[3]/size.y)
 # An eighth value means the same pixels seen in a mirror.
 if frame.size()>7: cut=Vector4(cut.x+cut.z,cut.y,-cut.z,cut.w)
 paint.set_shader_parameter("rect",cut)
 # Recoil presses her down and back a touch. The boots stay put.
 paint.set_shader_parameter("box",Vector4(frame[4]*unit,-(frame[5]+frame[3])*unit,frame[2]*unit,frame[3]*unit*(1-.012*kick)))
 paint.set_shader_parameter("glow",kick)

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
