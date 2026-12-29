extends Node2D

# Her great power is ready: she calls it out, and a big button hovers just above
# the panel until it is used. Nothing else covers the fight.
const Tall:=preload("res://src/tall.gd")
const BOX:=Rect2(268,776,264,70) # above the panel, never on it
const SHEET:=Vector2(760,270)
const INNER:=Rect2(2,0,640,170) # the button itself inside its picture
const EDGE:=Vector2(60,50) # room for its glow
var hero:=-1
var button:Texture2D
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
 var charged:bool=b.charge>=1
 if charged and not lit: ready_at=now
 elif lit and not charged: used_at=now
 lit=charged
 visible=on and (lit or now-used_at<.35)
 if visible: queue_redraw()

func _draw():
 var age:=now-ready_at
 if lit or now-used_at<.35: draw_button(age,now-used_at)

func draw_button(age:float,since:float):
 var pressed:=not lit
 var pop:=1.0
 if not pressed:
  var t:=clampf(age/.42,0,1)
  pop=1-pow(2,-9*t)*cos(t*13)
  pop*=1+.028*sin(now*6.5)
 var size:=BOX.size.x/INNER.size.x*pop*(1+.10*clampf(since/.35,0,1) if pressed else 1.0)
 var middle:=box().get_center()+Vector2(0,2.5*sin(now*3.1))
 var corner:=middle-(EDGE+INNER.get_center())*size
 draw_texture_rect_region(button,Rect2(corner,SHEET*size),Rect2(Vector2(0,SHEET.y if pressed else 0.0),SHEET),Color(1,1,1,1-smoothstep(.12,.35,since) if pressed else 1.0))
