extends Node2D

# Her great power is ready: she calls it out, and the box that showed it filling
# up turns into the button. It can hardly hold what is in it: it trembles, its
# pulse runs through it, and now and then lightning jumps across.
const Tall:=preload("res://src/tall.gd")
const BOX:=Rect2(263,862,274,88) # exactly where the box was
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

const JOLT_EVERY:=1.9
const JOLT:=.42
func rnd(a:float,b:float)->float: return fposmod(sin(a*12.9898+b*78.233)*43758.5453,1.0)

func draw_button(age:float,since:float):
 var pressed:=not lit
 var pop:=1.0
 var jolt:=0.0
 var beat:=floorf(age/JOLT_EVERY)
 var into:=age-beat*JOLT_EVERY
 var place:=box()
 var middle:=place.get_center()
 if not pressed:
  var t:=clampf(age/.42,0,1)
  pop=1-pow(2,-9*t)*cos(t*13)
  # Two quick beats, like a heart, a moment before the lightning.
  var pulse:=fposmod(age+.55,JOLT_EVERY)
  for start in [0.0,.24]:
   var u:=clampf((pulse-start)/.22,0,1)
   pop*=1+.055*sin(PI*u)
  if into<JOLT and age>.5: jolt=1-into/JOLT
  # It never quite holds still, and it jumps when the lightning strikes.
  middle+=Vector2(sin(now*71)+sin(now*47),cos(now*83)+cos(now*53))*(.55+1.9*jolt)
 var size:=Vector2(place.size.x/INNER.size.x,place.size.y/INNER.size.y)*.97*pop*(1+.10*clampf(since/.35,0,1) if pressed else 1.0)
 var tint:=Color("ffb52e") if hero==0 else Color("b45cff")
 if not pressed:
  # What leaks out of it.
  var glow:=.20+.10*sin(now*6.5)+.45*jolt
  for ring in 4: draw_rect(Rect2(middle-place.size*.5,place.size).grow(3+4*ring),Color(tint,glow*.34*(1-ring/4.0)))
 var corner:=middle-(EDGE+INNER.get_center())*size
 draw_texture_rect_region(button,Rect2(corner,SHEET*size),Rect2(Vector2(0,SHEET.y if pressed else 0.0),SHEET),Color(1,1,1,1-smoothstep(.12,.35,since) if pressed else 1.0))
 if jolt<=0: return
 var half:=place.size*.5
 # Straight across, sometimes the other way round, and a second one on its rim.
 var way:=1.0 if int(beat)%2==0 else -1.0
 var reach:=clampf(into/.10,0,1)
 bolt(middle+Vector2(-half.x*way,(rnd(beat,1)-.5)*half.y),middle+Vector2(half.x*way*(2*reach-1),(rnd(beat,2)-.5)*half.y),jolt,beat*7+floorf(into*30))
 var side:=-1.0 if rnd(beat,3)<.5 else 1.0
 bolt(middle+Vector2(-half.x*.8*way,half.y*.92*side),middle+Vector2(half.x*way*(1.7*reach-.8),half.y*.92*side),jolt*.8,beat*13+floorf(into*24))
 for i in 7:
  var from:=middle+Vector2(half.x*way*(2*reach-1),(rnd(beat,2)-.5)*half.y)
  var fly:=Vector2.from_angle(TAU*rnd(i,beat))*(8+54*into/JOLT)
  draw_line(from+fly*.6,from+fly,Color(1,1,1,jolt),1.8,true)

func bolt(from:Vector2,to:Vector2,power:float,seed_id:float):
 var line:=PackedVector2Array([from])
 var across:=(to-from).orthogonal().normalized()
 for i in range(1,11):
  var u:=i/11.0
  line.append(from.lerp(to,u)+across*(rnd(seed_id,i)-.5)*34*sin(PI*u))
  # Short side arms.
  if i%4==1: draw_polyline(PackedVector2Array([line[-1],line[-1]+Vector2(rnd(i,seed_id)-.5,rnd(seed_id,i+20)-.5)*34,line[-1]+Vector2(rnd(i,seed_id)-.5,rnd(seed_id,i+20)-.5)*62]),Color(.45,.92,1,.9*power),2.2,true)
 line.append(to)
 # Cool against the warm button, with a dark rim, so it can be seen.
 draw_polyline(line,Color(.02,.10,.32,.55*power),12,true)
 draw_polyline(line,Color(.10,.72,1.0,.95*power),7,true)
 draw_polyline(line,Color(.80,.98,1,power),3.2,true)
