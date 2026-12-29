extends Node2D

# Her great power is ready: a cut-in with her face shoots across the screen, she
# calls it out, and a big button hovers just above the panel until it is used.
const Tall:=preload("res://src/tall.gd")
const BOX:=Rect2(268,776,264,70) # above the panel, never on it
const SHEET:=Vector2(760,270)
const INNER:=Rect2(2,0,640,170) # the button itself inside its picture
const EDGE:=Vector2(60,50) # room for its glow
const CALL:=1.45
var hero:=-1
var banner:Texture2D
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
  banner=load("res://assets/ui/%s_ready.png"%name)
  button=load("res://assets/ui/%s_unleash.png"%name)
 var charged:bool=b.charge>=1
 if charged and not lit: ready_at=now
 elif lit and not charged: used_at=now
 lit=charged
 visible=on and (lit or now-used_at<.35 or now-ready_at<CALL)
 if visible: queue_redraw()

func _draw():
 var age:=now-ready_at
 if lit or now-used_at<.35: draw_button(age,now-used_at)
 if age<CALL:
  # In from the left, a slow drift while it is read, out to the right.
  var come:=1-pow(1-clampf(age/.17,0,1),3)
  var go:=pow(clampf((age-CALL+.19)/.19,0,1),2)
  var x:=-600*(1-come)+600*go+lerpf(-5,7,clampf(age/CALL,0,1))
  draw_texture_rect(banner,Rect2(x-10,258,560,186.7),false)
  var flash:=1-clampf(age/.22,0,1)
  if flash>0: draw_rect(Tall.whole(),Color(1,1,1,.30*flash))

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
