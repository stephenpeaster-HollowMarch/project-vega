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
func strike(lost:int,share:float,now:float,spots:Array,hit:Vector2):
 if lost<=0 or spots.is_empty(): return
 if now-at<MERGE:
  amount+=lost
  return
 at=now
 amount=lost
 bodies.clear()
 var seed_id:=int(now*60)%97
 var many:=clampi(ceili(spots.size()*share*2),4 if lost>=HEAVY else mini(lost,3),MOST)
 many=mini(lost,mini(many,spots.size()))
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
  body.high=body.tall*lerpf(1.1,2.5,noise(body.id*3.1+5))
 # Far to near, so bodies overlap the right way.
 bodies.sort_custom(func(a,b): return a.from.y<b.from.y)
 if stops and lost>=HEAVY: hold=FREEZE

func heavy()->float: return clampf(sqrt(amount/30.0),.35,1.0)

func force(now:float)->float:
 var age:=now-at
 if age<0: return 0.0
 # The blast, then a small knock as the bodies come down.
 var kick:=(.45+.5*heavy())*(1-age/.42) if age<.42 else 0.0
 var thud:=age-FLIGHT
 return maxf(kick,.34*heavy()*(1-thud/.2) if thud>=0 and thud<.2 else 0.0)

func struck(now:float)->bool: return hold>0 or now-at<.03

# The red light sits under the interface, over the road.
func draw_light(canvas,now:float):
 var age:=now-at
 if age<0 or age>=LIFE: return
 var power:=heavy()
 if struck(now):
  if amount<HEAVY: return
  canvas.draw_rect(Rect2(0,0,540,960),Color(Color("4a0008"),.62*power))
  vignette(canvas,1,240)
  return
 var fade:=1-clampf(age/.6,0,1)
 canvas.draw_rect(Rect2(0,0,540,960),Color(1,.22,.18,.36*power*fade*fade))
 vignette(canvas,.9*power*fade,150)

func vignette(canvas,strength:float,width:float):
 if strength<=0: return
 var edge:=Color(RED,minf(1,strength))
 var none:=Color(RED,0)
 var o:=PackedVector2Array([Vector2(0,0),Vector2(540,0),Vector2(540,960),Vector2(0,960)])
 var n:=PackedVector2Array([Vector2(width*.7,width),Vector2(540-width*.7,width),Vector2(540-width*.7,960-width),Vector2(width*.7,960-width)])
 for k in 4:
  var j:=(k+1)%4
  canvas.draw_polygon(PackedVector2Array([o[k],o[j],n[j],n[k]]),PackedColorArray([edge,edge,none,none]))

func draw_bodies(canvas,now:float,sheet:Texture2D):
 var age:=now-at
 if age<0 or age>=LIFE or bodies.is_empty(): return
 var frozen:=struck(now)
 if not frozen and age<.42: draw_blast(canvas,age/.42)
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

func draw_blast(canvas,t:float):
 var fade:=1-t
 canvas.reactions.glow(canvas,center-Vector2(0,40),Vector2(420,300)*(.5+.6*t)*heavy(),Color("ff8a3a",.9*fade))
 canvas.draw_set_transform(center,0,Vector2(1,.40))
 canvas.draw_arc(Vector2.ZERO,30+250*sqrt(t)*heavy(),0,TAU,48,Color(1,.86,.7,fade),20*fade+2,true)
 canvas.draw_set_transform(Vector2.ZERO)
 for k in 18:
  var ray:=Vector2.from_angle(-PI*(.05+.90*noise(k+amount)))
  var tip:=center-Vector2(0,30)+ray*(40+lerpf(110,280,noise(k*3.0))*sqrt(t))+Vector2(0,90*t*t)
  canvas.draw_line(tip-ray*34*fade,tip,Color("ffe0a8" if k%2==0 else "ff6a3a",fade),6*fade+1,true)
