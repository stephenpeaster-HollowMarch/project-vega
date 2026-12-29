extends ColorRect

# Overdrive takes over the whole screen. This node sits between the 3D world
# and the interface, so numbers and buttons keep their colours.
const LAST:=.55 # seconds for daylight to come back
const TEMPO:=2.5 # beats per second of the overdrive track
var paint:=ShaderMaterial.new()
var strength:=0.0

func _init():
 show_behind_parent=true
 position=Vector2(-80,-500)
 size=Vector2(700,1960)
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 paint.shader=preload("res://src/dark_world.gdshader")
 material=paint
 hide()

static func pulse(since:float)->float: return pow(1-fposmod(since*TEMPO,1.0),2.4)

# since: seconds in overdrive. left: seconds until it ends.
func show_at(since:float,left:float,hero:Vector2):
 strength=0.0 if left<=0 else minf(1,left/LAST)
 visible=strength>0
 if not visible: return
 paint.set_shader_parameter("hero",hero)
 paint.set_shader_parameter("reach",30+2300*since*since+900*since)
 paint.set_shader_parameter("power",strength*.97)
 paint.set_shader_parameter("beat",pulse(since))

# Lightning, aura and the slam of the name, drawn over the world.
func draw_over(canvas,reactions,since:float,left:float,feet:Vector2,font:Font):
 if left<=0: return
 var fade:=minf(1,left/LAST)
 var beat:=pulse(since)
 var chest:=feet-Vector2(0,120)
 var gold:=Color("ffc83a")
 var ice:=Color("7fe8ff")
 reactions.glow(canvas,chest,Vector2(250+40*beat,380+50*beat),Color(gold,.30*fade))
 reactions.glow(canvas,feet,Vector2(330,120),Color(gold,(.45+.35*beat)*fade))
 # Bolts crawl around her and jump to the road.
 var tick:=floorf(since*16)
 for k in 7:
  if hash([int(tick),k])%5<2: continue
  var side:=-1.0 if k%2 else 1.0
  var from:=feet+Vector2(side*(16+22*rnd(tick,k)),-20-190*rnd(tick,k+9))
  var to:=from+Vector2(side*(26+66*rnd(tick,k+3)),-60+150*rnd(tick,k+5))
  if k>4: to=feet+Vector2(side*(80+90*rnd(tick,k)),14*rnd(tick,k+1))
  bolt(canvas,from,to,ice if k%3 else gold,fade,int(tick)*11+k)
 canvas.draw_set_transform(feet,0,Vector2(1,.34))
 for k in 2:
  var f:=fposmod(since*TEMPO+k*.5,1.0)
  canvas.draw_arc(Vector2.ZERO,46+150*f,0,TAU,48,Color(gold,(1-f)*.8*fade),6*(1-f)+1,true)
 canvas.draw_set_transform(Vector2.ZERO)
 # Light streaks rush past the edges of the screen.
 for k in 22:
  var f:=fposmod(since*2.1+k*.413,1.0)
  var side:=-1.0 if k%2 else 1.0
  var x:=270+side*(170+130*rnd(k,2)+f*90)
  var y:=130+f*f*860
  canvas.draw_line(Vector2(x,y),Vector2(x+side*(8+34*f),y+40+190*f),Color(gold if k%3 else ice,sin(PI*f)*.55*fade),1.5+4*f,true)
 # The name lands with the shockwave.
 if since<1.15:
  var hit:=maxf(0,1-since/.22)
  if hit>0: canvas.draw_rect(Rect2(0,0,540,960),Color(1,.93,.7,.85*hit*hit))
  var out:=1-smoothstep(.85,1.15,since)
  var grow:=lerpf(2.6,1.0,smoothstep(0,.16,since))+.35*(1-out)
  var text:="OVERDRIVE"
  var size_now:=int(78*grow)
  var wide:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,78).x
  canvas.draw_set_transform(Vector2(270,330),-.05,Vector2.ONE*(size_now/78.0)*minf(1,500/wide))
  for step in [[26,Color("3a1500",out)],[14,Color("ff8a1f",out)]]: canvas.draw_string_outline(font,Vector2(-wide*.5,28),text,HORIZONTAL_ALIGNMENT_LEFT,-1,78,step[0],step[1])
  canvas.draw_string(font,Vector2(-wide*.5,28),text,HORIZONTAL_ALIGNMENT_LEFT,-1,78,Color("fff4c8",out))
  canvas.draw_set_transform(Vector2.ZERO)

static func rnd(a:float,b:float)->float: return fposmod(sin(a*12.9898+b*78.233)*43758.5453,1.0)

func bolt(canvas,from:Vector2,to:Vector2,tint:Color,fade:float,seed_id:int):
 var points:=PackedVector2Array([from])
 var across:=(to-from).orthogonal().normalized()
 for k in range(1,6): points.append(from.lerp(to,k/6.0)+across*(rnd(seed_id,k)-.5)*34)
 points.append(to)
 canvas.draw_polyline(points,Color(tint,.35*fade),9,true)
 canvas.draw_polyline(points,Color(Color.WHITE,.95*fade),2.2,true)
