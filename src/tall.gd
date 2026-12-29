extends RefCounted

# The game is laid out on 540 by 960. A taller phone shows more sky above and
# more bridge below instead of black bars. spare is that extra height on each
# side, in layout pixels; everything else keeps its usual coordinates.
const MOST:=190.0
static var spare:=0.0
# The bars along the edges move out, but stay clear of rounded corners.
static func lift()->float: return maxf(0,spare-minf(spare,maxf(14,hole)))
# In full screen the picture runs behind the phone's camera, the bars do not.
static var hole:=0.0

static func measure(view:Viewport):
 spare=clampf((view.get_visible_rect().size.y-960)*.5,0,MOST)
 hole=0.0
 if OS.has_feature("web"):
  var page=JavaScriptBridge.get_interface("belleScreen")
  if page: hole=clampf(float(page.hole()),0,90)

# The whole picture, for flashes and veils.
static func whole()->Rect2: return Rect2(-60,-spare-60,660,1080+2*spare)

# A press on the moved bars counts as a press on them, and the strip they left
# behind is road again.
static func fit(at:Vector2)->Vector2:
 var up:=lift()
 if up<=0: return at
 if at.y<72-up: return Vector2(at.x,at.y+up)
 if at.y<72: return Vector2(at.x,96)
 if at.y>=862+up: return Vector2(at.x,at.y-up)
 if at.y>=862: return Vector2(at.x,861)
 return at
