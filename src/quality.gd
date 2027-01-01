extends RefCounted

# Keeps slow phones smooth. The game is laid out on 540 by 960 and drawn at a
# multiple of that. Every device starts sharp, at up to 1080 by 1920, and only
# one that misses its frame budget for a while gives up a step. Smoothing goes
# first, then sharpness. The last step is what every device used to get.
const BASE:=Vector2i(540,960)
const STEPS:=[
 {"msaa":Viewport.MSAA_4X,"sharp":2.0,"sparks":1.0},
 {"msaa":Viewport.MSAA_2X,"sharp":2.0,"sparks":1.0},
 {"msaa":Viewport.MSAA_2X,"sharp":1.6,"sparks":.85},
 {"msaa":Viewport.MSAA_2X,"sharp":1.25,"sparks":.7},
 {"msaa":Viewport.MSAA_DISABLED,"sharp":1.0,"sparks":.55}]
const WINDOW:=75 # frames per verdict
const SLOW:=1.0/50
const HOPELESS:=1.0/36
const STILL:=3 # from this step on the world around the gate is a still painting again
var still:=false # or as soon as fewer pixels alone did not help: then the moving world is tried off before anything goes back (Codex)
var step:=0
var count:=0
var slow:=0
var awful:=0
var settle:=60

func sparks()->float: return STEPS[step].sparks

func apply(viewport:Viewport):
 viewport.msaa_3d=STEPS[step].msaa
 # The page sizes the canvas, so text, effects and the world all stay sharp.
 if OS.has_feature("web"):
  var page=JavaScriptBridge.get_interface("window")
  if page: page.belleSharp=STEPS[step].sharp
 else: viewport.scaling_3d_scale=minf(1.0,STEPS[step].sharp/2.0)

# Judge by how many frames were late, so one hitch never costs quality. A drop
# has to pay for itself: when frames stay just as slow, the picture was never
# the problem, so it goes back to sharp and stays there for a while.
# Returns true when the step changed.
const WORTH:=.90 # frame time after a drop must be below this share of before
const PATIENCE:=60*40 # frames to leave the picture alone after a useless drop
const CALM:=10 # smooth verdicts in a row before trying the sharper step again
var total:=0.0
var before:=0.0 # frame time that led to the last drop, while it is on trial
var from_step:=0
var rest:=0
var calm:=0
var climbs:=2

# busy: seconds of this frame spent in scripts and draw calls. When that alone
# fills the frame, fewer pixels cannot help, so the picture stays sharp.
const SCRIPT_BOUND:=.55
var work:=0.0
func frame(dt:float,busy:=0.0)->bool:
 if dt>.25: return false # a paused tab or a loading stall
 rest=maxi(0,rest-1)
 if settle>0:
  settle-=1
  return false
 count+=1
 total+=dt
 work+=minf(busy,dt)
 if dt>SLOW: slow+=1
 if dt>HOPELESS: awful+=1
 if count<WINDOW: return false
 var mean:=total/count
 var load_share:=work/total
 work=0
 var change:=0
 if awful>WINDOW*.5: change=2
 elif slow>WINDOW*.5: change=1
 if load_share>SCRIPT_BOUND: change=0
 calm=calm+1 if slow<WINDOW*.08 or load_share>SCRIPT_BOUND else 0
 count=0
 total=0
 slow=0
 awful=0
 if before>0:
  var useless:=mean>before*WORTH and change>0
  before=0
  if useless:
   if not still:
    still=true
    before=mean
    settle=45
    return true
   rest=PATIENCE
   return move(from_step)
 if change==0:
  if step==0 or climbs==0 or calm<CALM: return false
  climbs-=1
  calm=0
  return move(step-1)
 if step==STEPS.size()-1 or rest>0: return false
 before=mean
 from_step=step
 # Smoothing alone saves little, so a drop always takes some pixels too.
 return move(mini(maxi(step+change,2),STEPS.size()-1))

func move(to:int)->bool:
 if to==step: return false
 step=to
 settle=45
 return true
