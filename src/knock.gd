extends RefCounted

# Soldiers who fall are thrown, not deleted. The ones nearest the impact flash
# white, the world holds its breath, and then they are blown off their feet.
# Every body plays a baked tumble, so limbs whip and the landing is a crash.
const LIFE:=1.45
const FLIGHT:=.80
const MERGE:=.12
const MOST:=12
const CELL:=256.0
const TAKE:=16
const BODY:=1.24 # cell height against one soldier's height
const HEAVY:=6 # losses from here up stop the clock and darken the road
const FREEZE:=8
const RED:=Color("ff1f2a")
var at:=-10.0
var amount:=0
# Ticks of hit-stop still owed. The game holds still while this counts down.
var hold:=0
var stops:=true
# A dodged attack still costs soldiers, but only a direct hit on the
# commander stops the clock, turns the road red and takes a life.
enum Take { ALARM, SHIELD, IMPACT }
const TAKES:=["RED ALERT","SHIELD BREAK","SLOW-MO IMPACT"]
var take:int=Take.IMPACT
var direct:=false
# Only a marked attack that she stepped out of counts as a dodge.
var dodged:=true
var hero_at:=Vector2(270,560)
var center:=Vector2.ZERO

class Body:
 var slot:=0
 var from:=Vector2.ZERO
 var land:=Vector2.ZERO
 var tall:=100.0
 var high:=100.0
 var id:=0
var bodies:Array[Body]=[]

func reset():
 at=-10.0
 amount=0
 hold=0
 bodies.clear()

static func noise(n:float)->float: return absf(fposmod(sin(n*12.9898)*43758.5453,1.0))

# spots: slot, screen feet and height of each soldier on show. hit is the
# impact on the screen, and share the part of the squad that was lost.
func strike(lost:int,share:float,now:float,spots:Array,hit:Vector2,wounded:=true):
 if wounded and lost<=0 and spots.is_empty():
  at=now
  amount=HEAVY
  direct=true
  bodies.clear()
  center=hit
  if stops: hold=FREEZE
  return
 if lost<=0 or spots.is_empty(): return
 if now-at<MERGE:
  amount+=lost
  if wounded and not direct:
   direct=true
   if stops: hold=FREEZE
  return
 at=now
 amount=lost
 direct=wounded
 bodies.clear()
 var seed_id:=int(now*60)%97
 var many:=clampi(ceili(spots.size()*share*2),4 if wounded else 1,MOST if wounded else 2)
 many=mini(many,spots.size())
 # Only the soldiers standing where it landed.
 spots.sort_custom(func(a,b): return a[1].distance_squared_to(hit)<b[1].distance_squared_to(hit))
 center=Vector2.ZERO
 for k in many:
  var spot:Array=spots[k]
  var body:=Body.new()
  body.slot=spot[0]
  body.from=spot[1]
  body.tall=spot[2]*.81 # the cell keeps room above the helmet
  body.id=k+seed_id
  center+=body.from
  bodies.append(body)
 center/=many
 for body in bodies:
  var away:=body.from.x-hit.x
  var side:=signf(away) if absf(away)>8 else (1.0 if body.id%2==0 else -1.0)
  body.land=body.from+Vector2(side*lerpf(70,250,noise(body.id*1.7)),lerpf(-60,70,noise(body.id*4.3)))
  body.high=body.tall*(lerpf(1.1,2.5,noise(body.id*3.1+5)) if wounded else .55)
 # Far to near, so bodies overlap the right way.
 bodies.sort_custom(func(a,b): return a.from.y<b.from.y)
 if stops and wounded: hold=FREEZE+(10 if take==Take.IMPACT else 0)

func heavy()->float: return clampf(sqrt(amount/30.0),.35,1.0)

func force(now:float)->float:
 var age:=now-at
 if age<0: return 0.0
 # The blast, then a small knock as the bodies come down.
 var kick:=((.55+.45*heavy()) if direct else .16)*(1-age/.42) if age<.42 else 0.0
 if not direct: return kick
 var thud:=age-FLIGHT
 return maxf(kick,.34*heavy()*(1-thud/.2) if thud>=0 and thud<.2 else 0.0)

func struck(now:float)->bool: return hold>0 or now-at<.03

# The red light sits under the interface, over the road.
func draw_light(canvas,now:float):
 var age:=now-at
 if age<0 or age>=LIFE: return
 var power:=heavy()
 if struck(now):
  if not direct: return
  canvas.draw_rect(Rect2(0,0,540,960),Color(Color("4a0008"),.62*power))
  vignette(canvas,1,240)
  return
 var fade:=1-clampf(age/.6,0,1)
 if not direct:
  # Dodged: amber light at the edges, and it is over.
  vignette(canvas,.22*fade*fade,48,Color("ffb02e"))
  return
 canvas.draw_rect(Rect2(0,0,540,960),Color(1,.22,.18,.36*fade*fade))
 match take:
  Take.ALARM:
   # Red light pulses three times, like an alarm.
   vignette(canvas,maxf(0,1-age/LIFE)*(.35+.65*absf(cos(age*PI*2.6))),180)
  Take.SHIELD: vignette(canvas,.9*fade,150)
  Take.IMPACT: vignette(canvas,.95*(1-age/LIFE),230,Color("5a0008"))

func vignette(canvas,strength:float,width:float,hue:=RED):
 if strength<=0: return
 var edge:=Color(hue,minf(1,strength))
 var none:=Color(hue,0)
 var o:=PackedVector2Array([Vector2(0,0),Vector2(540,0),Vector2(540,960),Vector2(0,960)])
 var n:=PackedVector2Array([Vector2(width*.7,width),Vector2(540-width*.7,width),Vector2(540-width*.7,960-width),Vector2(width*.7,960-width)])
 for k in 4:
  var j:=(k+1)%4
  canvas.draw_polygon(PackedVector2Array([o[k],o[j],n[j],n[k]]),PackedColorArray([edge,edge,none,none]))

func draw_bodies(canvas,now:float,sheet:Texture2D):
 var age:=now-at
 if age<0 or age>=LIFE or bodies.is_empty(): return
 var frozen:=struck(now)
 if not frozen and age<1.2 and direct: draw_blast(canvas,age)
 for body in bodies:
  # The nearest go first. The rest follow within a blink.
  var t:=maxf(0,age-.03-.05*noise(body.id*2.3))
  var fly:=clampf(t/FLIGHT,0,1)
  var frame:=1 if frozen else mini(TAKE-1,int(fly*TAKE))
  var feet:=body.from.lerp(body.land,1-pow(1-fly,1.35))
  var lift:=body.high*4*fly*(1-fly)
  if fly>=1:
   # One low bounce and a short skid.
   var after:=clampf((t-FLIGHT)/.22,0,1)
   lift=body.tall*.16*sin(after*PI)
   feet.x+=signf(body.land.x-body.from.x)*26*(1-pow(1-after,2))
  # A lying body rests lower than a standing one.
  var rise:=lerpf(.5,.17,smoothstep(.72,1,fly))*body.tall
  var size:=body.tall*BODY*(1+.16*sin(PI*fly))
  var spot:=feet-Vector2(0,rise+lift)
  var fade:=1-smoothstep(LIFE-.32,LIFE-.05,age)
  if not frozen:
   # The shadow stays on the deck and tells how high each body is.
   canvas.draw_set_transform(feet,0,Vector2(1,.34))
   canvas.draw_circle(Vector2.ZERO,body.tall*.30*(1-.35*sin(PI*fly)),Color(0,0,0,.34*fade),true,-1,true)
   canvas.draw_set_transform(Vector2.ZERO)
   if fly<.5: canvas.reactions.glow(canvas,spot+Vector2(0,size*.25),Vector2.ONE*size*(1-fly),Color("ff7a2e",.5*(1-fly*2)))
   var dust:=(t-FLIGHT)/.34
   if dust>0 and dust<1:
    for k in 5: canvas.draw_circle(feet+Vector2((k-2)*body.tall*(.12+.20*dust),-10*dust*(k%2+1)),body.tall*(.07+.10*dust),Color(.86,.80,.74,.45*(1-dust)),true,-1,true)
  var tint:=Color(7,7,7) if frozen else Color(.88,.88,.90,fade)
  # A hot rim right after release sells the hit.
  if not frozen and t<.12: tint=tint.lerp(Color(2.6,1.5,1.2,fade),1-t/.12)
  var cell:=Vector2(frame%8,(body.id%2)*2+frame/8)*CELL
  canvas.draw_texture_rect_region(sheet,Rect2(spot-Vector2.ONE*size*.5,Vector2.ONE*size),Rect2(cell,Vector2.ONE*CELL),tint)

func draw_blast(canvas,age:float):
 if canvas.b.artillery() or canvas.fire(center+Vector2(0,24),330*heavy(),age): return
 var t:=age/.42
 if t>=1: return
 var fade:=1-t
 canvas.reactions.glow(canvas,center-Vector2(0,40),Vector2(420,300)*(.5+.6*t)*heavy(),Color("ff8a3a",.9*fade))
 canvas.draw_set_transform(center,0,Vector2(1,.40))
 canvas.draw_arc(Vector2.ZERO,30+250*sqrt(t)*heavy(),0,TAU,48,Color(1,.86,.7,fade),20*fade+2,true)
 canvas.draw_set_transform(Vector2.ZERO)
 for k in 18:
  var ray:=Vector2.from_angle(-PI*(.05+.90*noise(k+amount)))
  var tip:=center-Vector2(0,30)+ray*(40+lerpf(110,280,noise(k*3.0))*sqrt(t))+Vector2(0,90*t*t)
  canvas.draw_line(tip-ray*34*fade,tip,Color("ffe0a8" if k%2==0 else "ff6a3a",fade),6*fade+1,true)

# What she shows for it, drawn over the road and under the interface.
func draw_hero(canvas,now:float,font:Font):
 var age:=now-at
 if age<0 or age>=LIFE: return
 var chest:=hero_at
 if not direct and not dodged: return
 if not direct:
  # The attack goes wide: a streak past her, and a word for the dodge.
  var t:=clampf(age/.55,0,1)
  if take==Take.SHIELD and t<1:
   for k in 3: canvas.draw_arc(chest,64+16*k+26*t,-PI*.95,-PI*.05,28,Color("6fe8ff",(1-t)*(.8-.2*k)),5-k,true)
  elif t<1:
   for k in 6:
    var y:=chest.y-90+k*34
    var x:=lerpf(-60,640,clampf(t*1.7-k*.05,0,1))
    canvas.draw_line(Vector2(x-120,y+26),Vector2(x,y),Color(1,.92,.7,.65*(1-t)),4,true)
  write(canvas,font,"DODGED",chest+Vector2(0,-118-26*t),30,Color("8df5c0",1-smoothstep(.6,.95,age)),1+.5*pow(1-clampf(age/.12,0,1),2))
  return
 var frozen:=struck(now)
 match take:
  Take.SHIELD:
   # Her shield bursts into blue glass across the screen.
   var t:=clampf((age-.03)/.7,0,1)
   if frozen:
    canvas.draw_circle(chest,118,Color(.55,.93,1,.5),true,-1,true)
    canvas.draw_arc(chest,118,0,TAU,48,Color.WHITE,7,true)
    for k in 9: canvas.draw_line(chest,chest+Vector2.from_angle(k*.7+.2)*118,Color(1,1,1,.9),3,true)
   elif t<1:
    for k in 30:
     var ray:=Vector2.from_angle(k*2.39996)
     var spot:=chest+ray*(110+520*noise(k*1.3)*(1-pow(1-t,2)))+Vector2(0,280*t*t)
     var r:=(12+26*noise(k*2.9))*(1-.5*t)
     var spin:=k+t*7
     canvas.draw_colored_polygon(PackedVector2Array([spot+Vector2.from_angle(spin)*r,spot+Vector2.from_angle(spin+2.0)*r*.8,spot+Vector2.from_angle(spin+4.2)*r]),Color(Color("bff4ff") if k%3==0 else Color("4fcfff"),.9*(1-t)))
  Take.IMPACT:
   if frozen:
    # Speed lines rush in at her while time stands still.
    for k in 40:
     var ray:=Vector2.from_angle(k*TAU/40+noise(k)*.1)
     var from:=170+130*noise(k*5.0)
     canvas.draw_line(chest+ray*from,chest+ray*900,Color(1,1,1,.55),3+5*noise(k*3.0),true)
  Take.ALARM:
   if age<.4: canvas.draw_arc(chest,40+240*sqrt(age/.4),0,TAU,48,Color(RED,1-age/.4),16*(1-age/.4)+1,true)
 # The life square itself breaks: one square, one crack, two halves.
 var t:=clampf((age-.02)/1.1,0,1)
 var fade:=1-smoothstep(.75,1.0,t)
 var grow:=1+.55*pow(1-clampf(age/.13,0,1),2)
 var place:=chest+Vector2(0,-252)
 var part:=22*smoothstep(.12,.7,t)
 for side in [-1,1]:
  var shift:=Vector2(side*(4+part),part*part*.12)
  var square:=PackedVector2Array([Vector2(0,-20),Vector2(side*24+4,-20),Vector2(side*24-4,20),Vector2(-3,20),Vector2(4,4),Vector2(-4,-6)])
  for k in square.size(): square[k]=place+(square[k].rotated(side*.35*smoothstep(.12,.8,t))+shift)*grow+Vector2(-112*grow,0)
  canvas.draw_colored_polygon(square,Color("ffb84a",fade))
 write(canvas,font,"−1 LIFE",place+Vector2(30*grow,17*grow),46,Color("ff5048",fade),grow)

func write(canvas,font:Font,text:String,at_point:Vector2,size:int,tint:Color,grow:float):
 var wide:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 canvas.draw_set_transform(at_point,0,Vector2.ONE*grow)
 canvas.draw_string_outline(font,Vector2(-wide*.5,0),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,12,Color(.04,.08,.15,tint.a))
 canvas.draw_string(font,Vector2(-wide*.5,0),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)
 canvas.draw_set_transform(Vector2.ZERO)
