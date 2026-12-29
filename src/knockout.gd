extends RefCounted

# A boss goes down like the loser of a fighting game. The last blow stops
# time, the world turns to silhouettes, blasts run over the body in slow
# motion, it bursts, and only then does she celebrate.
const Battle=preload("res://src/battle.gd")
const HOLD:=26 # ticks the last blow hangs in the air
const RATTLE:=1.25 # battle seconds of small blasts before the big one
const BURST:=1.25
const DONE:=2.6 # the smoke clears and she takes over
# The body moves at this share of its normal speed, so every part is seen.
const SLOW:=.34

# How far the death animation has run, for a boss that fell this long ago.
static func body_time(since:float)->float:
 if since<0: return -1.0
 # He only shudders until the burst, then flies apart slowly.
 return .0001 if since<BURST else (since-BURST)*SLOW*2.0

static func shudder(since:float)->Vector2:
 if since<0 or since>=BURST: return Vector2.ZERO
 var force:=lerpf(.5,1.6,since/BURST)
 return Vector2(sin(since*83),cos(since*97))*force

static func shake(since:float)->float:
 if since<0: return 0.0
 if since<BURST: return .25+.25*since/BURST
 return maxf(0,1-(since-BURST)/1.1)

static func rnd(a:float,b:float)->float: return fposmod(sin(a*12.9898+b*78.233)*43758.5453,1.0)

# at: where the body stands on the screen. wide: half its width in pixels.
func draw_world(canvas,reactions,since:float,at:Vector2,wide:float,tint:Color):
 if since<0 or since>=DONE: return
 var hot:=Color("ff8a1e")
 # The last blow: a white star through the chest.
 if since<.22:
  var f:=1-since/.22
  canvas.draw_rect(Rect2(-60,-60,660,1080),Color(1,1,1,.75*f*f))
  for k in 10:
   var way:=Vector2.from_angle(k*TAU/10+.3)
   canvas.draw_line(at-way*30,at+way*(260+340*f),Color(Color.WHITE,f),16*f+1,true)
 # Chained blasts crawl over the armor, faster and faster.
 for k in 13:
  var born:=.10+BURST*(1-pow(1-k/13.0,1.6))
  var t:=(since-born)/.55
  if t<0 or t>=1: continue
  var spot:=at+Vector2((rnd(k,1)-.5)*1.5*wide,(rnd(k,2)-.45)*1.9*wide)
  var r:=(26+34*rnd(k,3))*(.5+.9*sqrt(t))
  reactions.glow(canvas,spot,Vector2.ONE*r*4,Color(hot,(1-t)*.95))
  reactions.glow(canvas,spot,Vector2.ONE*r*2,Color("fff3c8",(1-t)*(1-t)))
  for n in 6:
   var way:=Vector2.from_angle(n*1.05+k)
   canvas.draw_line(spot+way*r*.6,spot+way*r*(1.1+.6*t),Color("ffd98a",1-t),4*(1-t)+1,true)
 # Light leaks out through the cracks just before it gives way.
 var swell:=smoothstep(.55,BURST,since)*(1-smoothstep(BURST,BURST+.25,since))
 if swell>0:
  for k in 16:
   var way:=Vector2.from_angle(k*2.4+since*.7)
   var fan:=way.orthogonal()*(7+15*swell)
   var tip:=at+way*(160+520*swell*rnd(k,5))
   canvas.draw_colored_polygon(PackedVector2Array([at,tip+fan,tip-fan]),Color(1,.86,.5,.30*swell))
  reactions.glow(canvas,at,Vector2.ONE*(180+420*swell),Color("fff0c0",swell))
 var late:=since-BURST
 if late<0: return
 # The burst: a flash, two shock rings, a wheel of fire and long smoke trails.
 var flash:=maxf(0,1-late/.30)
 if flash>0: canvas.draw_rect(Rect2(-60,-60,660,1080),Color(1,.95,.82,flash))
 for k in 3:
  var t:=(late-k*.10)/.85
  if t<=0 or t>=1: continue
  canvas.draw_set_transform(at+Vector2(0,wide*.9),0,Vector2(1,.34))
  canvas.draw_arc(Vector2.ZERO,60+760*sqrt(t),0,TAU,72,Color(tint.lerp(hot,.5),(1-t)*.9),34*(1-t)+2,true)
  canvas.draw_set_transform(Vector2.ZERO)
  canvas.draw_arc(at,40+620*sqrt(t),0,TAU,72,Color(Color.WHITE,(1-t)*.8),10*(1-t)+1,true)
 var fire:=clampf(1-late/1.15,0,1)
 for k in 22:
  var way:=Vector2.from_angle(k*2.399)
  var far:=(90+230*rnd(k,6))*(1-pow(1-minf(1,late/.8),3))
  var spot:=at+way*far*Vector2(1,.8)+Vector2(0,70*late*late)
  var r:=(34+40*rnd(k,7))*(.6+.8*late)
  reactions.glow(canvas,spot,Vector2.ONE*r*3.4,Color(hot if k%3 else Color("ff4a1e"),fire*.85))
  if late<.5: reactions.glow(canvas,spot,Vector2.ONE*r*1.6,Color("fff3c8",(1-late*2)))
 for k in 30:
  var way:=Vector2.from_angle(k*2.399+.6)
  var speed:=210+420*rnd(k,8)
  var out:=1-exp(-late*2.2)
  var tip:=at+way*speed*out+Vector2(0,190*late*late)
  var gone:=clampf(1-late/1.3,0,1)
  canvas.draw_line(tip-way*(16+60*gone),tip,Color(tint if k%2 else Color("ffd98a"),gone),(3+5*rnd(k,9))*gone+.5,true)

# Letters over the middle of the burst.
func draw_word(canvas,since:float,font:Font):
 var age:=since-BURST-.12
 if age<0 or age>1.25: return
 var out:=1-smoothstep(1.0,1.25,age)
 var grow:=lerpf(4.2,1.0,pow(minf(1,age/.13),2))+.05*sin(clampf((age-.13)/.3,0,1)*TAU)
 var text:="K.O."
 var wide:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,170).x
 canvas.draw_set_transform(Vector2(270,360),-.06,Vector2.ONE*grow)
 for step in [[40,Color("0a1020",out)],[22,Color("ff3a1e",out)]]: canvas.draw_string_outline(font,Vector2(-wide*.5,58),text,HORIZONTAL_ALIGNMENT_LEFT,-1,170,step[0],step[1])
 canvas.draw_string(font,Vector2(-wide*.5,58),text,HORIZONTAL_ALIGNMENT_LEFT,-1,170,Color("fff4c8",out))
 canvas.draw_set_transform(Vector2.ZERO)
