extends RefCounted

# The moment a power gate is crossed: the gate bursts past the lens, light runs
# through the squad, the power slams in, then flies up to join the others.
const TIME:=2.35
const FLY:=1.55 # when the icon leaves for its slot
const LANDED:=1.95

static func surge(since:float)->float:
 return 0.0 if since<0 or since>1.5 else smoothstep(0,.06,since)*pow(1-since/1.5,1.6)

# Behind the interface: everything that happens in the world.
func draw_world(canvas,since:float,tint:Color,feet:Vector2,spots:Array):
 if since<0 or since>=TIME: return
 var pale:=tint.lerp(Color.WHITE,.55)
 # The gate itself grows past the camera in broken rings.
 for k in 3:
  var t:=(since-k*.07)/.62
  if t<0 or t>=1: continue
  var r:=lerpf(110,980,t*t*.6+t*.4)
  var wide:=lerpf(9,46,t)*(1-t*.5)
  for part in 9:
   var turn:=part*TAU/9+k*.35+t*.5
   canvas.draw_arc(Vector2(270,430),r,turn,turn+TAU/9*.72,10,Color(tint,(1-t)*.85),wide,true)
   canvas.draw_arc(Vector2(270,430),r,turn,turn+TAU/9*.72,10,Color(pale,(1-t)),wide*.28,true)
 # Streaks rush outward with it.
 for k in 34:
  var t:=fposmod(since*1.6+k*.377,1.0)
  var fade:=(1-smoothstep(.35,.95,since))*sin(PI*t)
  if fade<=0: break
  var dir:=Vector2.from_angle(k*2.399)
  var near:=130+620*t*t
  canvas.draw_line(Vector2(270,470)+dir*near,Vector2(270,470)+dir*(near+60+150*t),Color(pale,.75*fade),2+5*t,true)
 # Rings race over the road from her boots.
 canvas.draw_set_transform(feet,0,Vector2(1,.34))
 for k in 3:
  var t:=(since-.05-k*.13)/.7
  if t<=0 or t>=1: continue
  canvas.draw_arc(Vector2.ZERO,40+430*sqrt(t),0,TAU,64,Color(tint,(1-t)*.9),22*(1-t)+2,true)
  canvas.draw_arc(Vector2.ZERO,40+430*sqrt(t),0,TAU,64,Color(Color.WHITE,(1-t)),6*(1-t)+1,true)
 canvas.draw_set_transform(Vector2.ZERO)
 # A pillar of light on her, and sparks climbing off every soldier.
 # Thin enough that she is seen in the colour of her new power (Stephen, December 31, 169).
 var pillar:=smoothstep(0,.08,since)*(1-smoothstep(.28,.72,since))*.5
 for k in 5: canvas.draw_line(feet,feet-Vector2(0,430+k*40),Color(tint if k<3 else Color.WHITE,pillar*(.10+.07*k)),(150-k*30)*(.5+.5*pillar))
 var climb:=1-smoothstep(1.1,1.6,since)
 for spot in spots:
  var i:int=spot[0]
  for n in 3:
   var t:=fposmod(since*1.35+i*.23+n*.37,1.0)
   if since<t*.4: continue
   var at:Vector2=spot[1]+Vector2(sin(i*4.1+n*2.2)*24,-spot[2]*(.2+1.25*t))
   canvas.draw_line(at,at-Vector2(0,20+16*t),Color(tint,climb*sin(PI*t)*.9),5,true)
   canvas.draw_line(at,at-Vector2(0,14+10*t),Color(Color.WHITE,climb*sin(PI*t)),1.8,true)

# On top: the name and picture of the power.
func draw_card(canvas,since:float,tint:Color,font:Font,name:String,hint:String,slot:Vector2,icon:Callable):
 if since<0 or since>=TIME: return
 var flash:=maxf(0,1-since/.28)
 if flash>0: canvas.draw_rect(preload("res://src/tall.gd").whole(),Color(tint.lerp(Color.WHITE,.5),.62*flash*flash))
 var inside:=smoothstep(.04,.16,since)*(1-smoothstep(FLY-.05,FLY+.12,since))
 if inside>0:
  var band:=PackedVector2Array([Vector2(-10,392),Vector2(550,372),Vector2(550,482),Vector2(-10,502)])
  canvas.draw_colored_polygon(band,Color("0a1020",.86*inside))
  canvas.draw_line(band[0],band[1],Color(tint,inside),4,true)
  canvas.draw_line(band[3],band[2],Color(tint,inside),4,true)
 # Sun rays turn slowly behind the picture.
 var home:=Vector2(270,300)
 for k in 12:
  if inside<=0: break
  var turn:=k*TAU/12+since*.8
  var ray:=PackedVector2Array([home,home+Vector2.from_angle(turn-.10)*210,home+Vector2.from_angle(turn+.10)*210])
  canvas.draw_colored_polygon(ray,Color(tint,.26*inside))
 var pop:=1.0
 if since<.24: pop=lerpf(3.4,.86,smoothstep(0,.16,since)) if since<.16 else lerpf(.86,1.0,(since-.16)/.08)
 var fly:=ease(clampf((since-FLY)/(LANDED-FLY),0,1),2.0)
 var at:=home.lerp(slot,fly)-Vector2(0,70*sin(PI*fly))
 var size:=lerpf(168*pop,34,fly)
 if fly>0 and fly<1:
  for k in 7: canvas.draw_circle(home.lerp(slot,maxf(0,fly-k*.05))-Vector2(0,70*sin(PI*maxf(0,fly-k*.05))),size*.36*(1-k/7.0),Color(tint,.4*(1-k/7.0)),true,-1,true)
 if since<LANDED: icon.call(at,size,Color(1,1,1,smoothstep(0,.05,since)))
 else:
  var t:=(since-LANDED)/(TIME-LANDED)
  canvas.draw_arc(slot,18+46*sqrt(t),0,TAU,40,Color(tint,1-t),8*(1-t)+1,true)
  canvas.draw_arc(slot,18+26*sqrt(t),0,TAU,40,Color(Color.WHITE,1-t),4*(1-t)+1,true)
 if inside<=0: return
 var slam:=1.0+.9*maxf(0,1-(since-.10)/.14) if since>.10 else 0.0
 if slam>0: write(canvas,font,name,Vector2(270,436),int(46*minf(2,slam)),Color(tint.lerp(Color.WHITE,.18),inside),12)
 var under:=smoothstep(.26,.40,since)*inside
 write(canvas,font,hint,Vector2(270+30*(1-under),472),23,Color(Color.WHITE,under),7)

func write(canvas,font:Font,text:String,at:Vector2,size:int,tint:Color,edge:int):
 var wide:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 if wide>520:
  size=int(size*520/wide)
  wide=520
 var from:=at-Vector2(wide*.5,0)
 canvas.draw_string_outline(font,from,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,edge,Color("0a1020",tint.a))
 canvas.draw_string(font,from,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)
