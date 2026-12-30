extends Node2D

# Her great power is ready: she calls it out, and the box that showed it filling
# up turns into the button. It can hardly hold what is in it: it trembles, a
# pulse runs through it, and the filmed energy behind its glass surges.
const Tall:=preload("res://src/tall.gd")
const BOX:=Rect2(263,862,274,88) # exactly where the box was
# One panel that stands still, and behind its glass a film of 48 pictures.
# See tools/art/film/unleash.
const PANEL:=Rect2(44,44,600,205) # the button itself inside its picture
const SHEET:=Vector2(688,293)
const GLASS:=Rect2(95,57,530,177) # where the film lies on that picture
const PICTURES:=48
const RATE:=14.0
const WIDE:=238.0 # on the screen
const SPILL:=120.0 # how far its light reaches, in the picture
var hero:=-1
var button:Texture2D
var film:Texture2D
var light:Texture2D
var ready_at:=-10.0
var used_at:=-10.0
var lit:=false
var now:=0.0

func box()->Rect2: return Rect2(BOX.position+Vector2(0,Tall.lift()),BOX.size)

func sync(b,who:int,on:bool):
 now=b.time
 if ready_at>now or used_at>now:
  ready_at=-10.0
  used_at=-10.0
  lit=false
 if who!=hero:
  hero=who
  var name:String=["vega","nyx"][who]
  button=load("res://assets/ui/%s_unleash.png"%name)
  film=load("res://assets/ui/%s_unleash_glass.png"%name)
  light=load("res://assets/ui/%s_unleash_light.png"%name)
 var charged:bool=b.charge>=1
 if charged and not lit: ready_at=now
 elif lit and not charged: used_at=now
 lit=charged
 visible=on and (lit or now-used_at<.35)
 if visible: queue_redraw()

func _draw():
 var age:=now-ready_at
 if lit or now-used_at<.35: draw_button(age,now-used_at)

const JOLT_EVERY:=1.9
const JOLT:=.42

func draw_button(age:float,since:float):
 var pressed:=not lit
 var pop:=1.0
 var jolt:=0.0
 var into:=fposmod(age,JOLT_EVERY)
 var place:=box()
 var middle:=Vector2(place.end.x-6-WIDE*.5,place.get_center().y)
 if not pressed:
  var t:=clampf(age/.42,0,1)
  pop=1-pow(2,-9*t)*cos(t*13)
  # Two quick beats, like a heart, a moment before it jumps.
  var pulse:=fposmod(age+.55,JOLT_EVERY)
  for start in [0.0,.24]: pop*=1+.045*sin(PI*clampf((pulse-start)/.22,0,1))
  if into<JOLT and age>.5: jolt=pow(1-into/JOLT,2)
  # It never quite holds still.
  middle+=Vector2(sin(now*71)+sin(now*47),cos(now*83)+cos(now*53))*(.35+1.5*jolt)
 var fade:=1-smoothstep(.12,.35,since) if pressed else 1.0
 var size:=WIDE/PANEL.size.x*pop*(1+.12*clampf(since/.35,0,1) if pressed else 1.0)
 var corner:=middle-PANEL.get_center()*size
 # Its light falls on the road and on her panel beside it.
 var glow:=.62+.12*sin(now*6.5)+.38*jolt+(.5*(1-clampf(since/.2,0,1)) if pressed else 0.0)
 draw_texture_rect(light,Rect2(corner-Vector2.ONE*SPILL*size,(SHEET+Vector2.ONE*SPILL*2)*size),false,Color(1,1,1,minf(1,glow)*fade))
 draw_texture_rect(button,Rect2(corner,SHEET*size),false,Color(1,1,1,fade))
 # One picture runs softly into the next.
 var at:=age*RATE
 var glass:=Rect2(corner+GLASS.position*size,GLASS.size*size)
 for k in 2:
  var n:=posmod(int(floorf(at))+k,PICTURES)
  draw_texture_rect_region(film,glass,Rect2(Vector2(n%3,n/3)*GLASS.size+Vector2.ONE,GLASS.size-Vector2.ONE*2),Color(1,1,1,fade*(1.0 if k==0 else smoothstep(0,1,fposmod(at,1)))))
 # The jump, and the press, flare up out of the film itself.
 var flare:=maxf(.55*jolt,1-clampf(since/.25,0,1) if pressed else 0.0)
 if flare<=.02: return
 var hot:=posmod(int(floorf(at)),PICTURES)
 draw_texture_rect_region(film,glass,Rect2(Vector2(hot%3,hot/3)*GLASS.size+Vector2.ONE,GLASS.size-Vector2.ONE*2),Color(3,3,3,flare*.7*fade))
