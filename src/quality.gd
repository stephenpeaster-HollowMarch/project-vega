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

# Judge by how many frames were late, so one hitch never costs quality.
# Returns true when the step changed.
func frame(dt:float)->bool:
 if dt>.25: return false # a paused tab or a loading stall
 if settle>0:
  settle-=1
  return false
 count+=1
 if dt>SLOW: slow+=1
 if dt>HOPELESS: awful+=1
 if count<WINDOW: return false
 var change:=0
 if awful>WINDOW*.5: change=2
 elif slow>WINDOW*.5: change=1
 count=0
 slow=0
 awful=0
 if change==0 or step==STEPS.size()-1: return false
 step=mini(step+change,STEPS.size()-1)
 settle=45
 return true
