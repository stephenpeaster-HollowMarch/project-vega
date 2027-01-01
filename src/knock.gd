extends RefCounted

# Soldiers who fall are thrown, not deleted. The ones nearest the impact flash
# white, the world holds its breath, and then they are blown off their feet.
# Every body plays a baked tumble, so limbs whip and the landing is a crash.
const Tall:=preload("res://src/tall.gd")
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
# A trap went off: the red edges of a hit without one, no life is lost (Stephen, December 31).
const STING:=1.15
var stung_at:=-10.0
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
 var at:=0.0
 var flight:=.80
 var grow:=1.0
 var turns:=0.0
 var place:=Vector3.INF # where he stood, for the light that falls on him
 var faint:=1.0 # how solid he was drawn in the squad just before
var bodies:Array[Body]=[]

func reset():
 at=-10.0
 stung_at=-10.0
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
 # Those already in the air keep flying.
 if now<at: bodies.clear()
 bodies=bodies.filter(func(b): return now-b.at<BODY_LIFE)
 # A dodged blow has already thrown its people when it landed.
 var busy:=not wounded and bodies.size()>3
 at=now
 amount=lost
 direct=wounded
 if busy: return
 var seed_id:=int(now*60)%97
 var many:=clampi(ceili(spots.size()*share*2),4 if wounded else 1,MOST if wounded else 2)
 many=mini(many,spots.size())
 # Only the soldiers standing where it landed.
 spots.sort_custom(func(a,b): return a[1].distance_squared_to(hit)<b[1].distance_squared_to(hit))
 center=Vector2.ZERO
 for k in many:
  var spot:Array=spots[k]
  center+=spot[1]
  if bodies.any(func(b): return b.slot==spot[0]): continue
  if mowing: bodies.append(launch(spot,spot[1]-Vector2(40,0),now+mown_at(spot[1].x),k+seed_id,wounded))
  else: bodies.append(launch(spot,hit,now,k+seed_id,wounded))
 center/=many
 # Far to near, so bodies overlap the right way.
 bodies.sort_custom(func(a,b): return a.from.y<b.from.y)
 if stops and wounded: hold=FREEZE+(10 if take==Take.IMPACT else 0)

# The blade goes across the road from left to right. Everybody flies when it
# reaches him, and the way it was going. There is no blast in the middle.
var mowing:=false
var mow_from:=.05
var mow_time:=.42
func mown_at(x:float)->float: return mow_from+mow_time*clampf((x-24)/492.0,0,1)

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
 var ago:=now-stung_at
 if ago>=0 and ago<STING:
  canvas.draw_rect(Tall.whole(),Color(1,.22,.18,.30*pow(1-clampf(ago/.45,0,1),2)))
  vignette(canvas,.95*(1-ago/STING),230,Color("5a0008").lerp(RED,.35))
 var age:=now-at
 if age<0 or age>=LIFE: return
 var power:=heavy()
 if struck(now):
  if not direct: return
  canvas.draw_rect(Tall.whole(),Color(Color("4a0008"),.62*power))
  vignette(canvas,1,240)
  return
 var fade:=1-clampf(age/.6,0,1)
 if not direct:
  # Dodged: amber light at the edges, and it is over.
  vignette(canvas,.22*fade*fade,48,Color("ffb02e"))
  return
 canvas.draw_rect(Tall.whole(),Color(1,.22,.18,.36*fade*fade))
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
 var top:=-Tall.spare
 var low:=960+Tall.spare
 var o:=PackedVector2Array([Vector2(0,top),Vector2(540,top),Vector2(540,low),Vector2(0,low)])
 var n:=PackedVector2Array([Vector2(width*.7,top+width),Vector2(540-width*.7,top+width),Vector2(540-width*.7,low-width),Vector2(width*.7,low-width)])
 for k in 4:
  var j:=(k+1)%4
  canvas.draw_polygon(PackedVector2Array([o[k],o[j],n[j],n[k]]),PackedColorArray([edge,edge,none,none]))

# Troops where a blow lands go up at that instant, whether she dodged or not.
# blasts: screen spot, reach in pixels, seconds until it gets there.
func fling(blasts:Array,now:float,spots:Array,each:int):
 var taken:={}
 for body in bodies:
  if now-body.at<.6: taken[body.slot]=true # after that somebody new stands there, and the next blow takes him too
 for blast in blasts:
  var near:=[]
  for spot in spots:
   if taken.has(spot[0]): continue
   # The road is seen at a slant: a step up or down counts for more.
   var off:Vector2=(spot[1]-blast[0])*Vector2(1,2.2)
   if off.length()<=blast[1]: near.append([off.length(),spot])
  near.sort_custom(func(a,b): return a[0]<b[0])
  for n in mini(each,near.size()):
   if bodies.size()>=CROWD: break
   var spot:Array=near[n][1]
   taken[spot[0]]=true
   if mowing: bodies.append(launch(spot,spot[1]-Vector2(40,0),now+mown_at(spot[1].x),int(now*60)%97+spot[0]*7,true))
   else: bodies.append(launch(spot,blast[0],now+blast[2]+.05*n,int(now*60)%97+spot[0]*7,true))
 bodies.sort_custom(func(a,b): return a.from.y<b.from.y)

const CROWD:=40 # two blows right after each other each throw their own
const BODY_LIFE:=1.9
# Nobody comes down right behind her: the bodies are drawn over the stage, so he would lie in front of her. He lands beside her.
var her:=Vector2(270,760) # her feet on the glass
func beside(at:Vector2,id:int)->Vector2:
 if at.y<her.y+6 and absf(at.x-her.x)<84: at.x=her.x+(84+34*noise(id*7.7))*(1.0 if at.x>=her.x else -1.0)
 return at
# Four ways to go: sky high, sideways, at the lens, or away up the road.
func launch(spot:Array,hit:Vector2,when:float,id:int,wild:bool)->Body:
 var body:=Body.new()
 body.slot=spot[0]
 body.from=spot[1]
 body.tall=spot[2]*.81 # the cell keeps room above the helmet
 body.id=id
 body.at=when
 var away:=body.from.x-hit.x
 var side:=signf(away) if absf(away)>8 else (1.0 if id%2==0 else -1.0)
 if not wild:
  body.land=beside(body.from+Vector2(side*lerpf(70,250,noise(id*1.7)),lerpf(-60,70,noise(id*4.3))),id)
  body.high=body.tall*.55
  return body
 var style:=int(noise(id*2.9+3)*4)
 var out:float=[lerpf(20,110,noise(id*1.7)),lerpf(190,360,noise(id*1.7)),lerpf(20,150,noise(id*1.7)),lerpf(60,200,noise(id*1.7))][style]
 var deep:float=[lerpf(-20,40,noise(id*4.3)),lerpf(-40,60,noise(id*4.3)),lerpf(110,190,noise(id*4.3)),lerpf(-150,-90,noise(id*4.3))][style]
 body.land=beside(body.from+Vector2(side*out,deep),id)
 body.high=body.tall*[lerpf(2.6,3.9,noise(id*3.1)),lerpf(.9,1.5,noise(id*3.1)),lerpf(1.7,2.4,noise(id*3.1)),lerpf(1.6,2.6,noise(id*3.1))][style]
 body.grow=[1.0,1.0,1.55,.72][style]
 body.flight=[1.12,.78,.98,.95][style]+.12*noise(id*5.1)
 body.turns=(1.0 if noise(id*6.7)>.5 else -1.0)*[1.0,2.0,1.0,1.0][style]
 return body

func draw_bodies(canvas,now:float,sheet:Texture2D):
 while not bodies.is_empty() and bodies.all(func(b): return now-b.at>BODY_LIFE): bodies.clear()
 # On the stage they stand in the world, so she hides whoever is behind her. Without it they are painted here.
 var world=canvas.battlefield.thrown if canvas.battlefield and "thrown" in canvas.battlefield else null
 if world: world.start()
 if bodies.is_empty():
  if world: world.done()
  return
 if not struck(now) and now-at>=0 and now-at<1.2 and direct and not mowing: draw_blast(canvas,now-at)
 for body in bodies:
  var t:float=now-body.at
  if t<0 and t>-.4 and world and body.place.is_finite():
   # His place in the squad is empty already, and he is only torn off in a moment: until then he stands here.
   world.body(body.from,.5*body.tall,body.tall*BODY,0,Rect2(Vector2(1%8,(body.id%2)*2)*CELL,Vector2.ONE*CELL),Color(.88,.88,.90,lerpf(minf(.8,body.faint),.8,smoothstep(-.1,0,t))),0.0)
   continue
  if t<0 or t>=BODY_LIFE: continue
  var frozen:=hold>0 and t<.05
  var fly:=clampf(t/body.flight,0,1)
  # In the air arms and legs keep going round and round. The last poses are
  # kept for the landing.
  var frame:=1 if frozen else 2+int(t*24+body.id)%11 if fly<.86 else 13+mini(2,int((fly-.86)/.05))
  var feet:Vector2=body.from.lerp(body.land,1-pow(1-fly,1.25))
  var lift:=body.high*4*fly*(1-fly)
  var after:=t-body.flight
  if after>0:
   # Two bounces and a skid, legs still kicking in the air.
   var one:=clampf(after/.26,0,1)
   var two:=clampf((after-.26)/.16,0,1)
   lift=body.tall*(.34*sin(one*PI)+.12*sin(two*PI))
   feet.x+=signf(body.land.x-body.from.x)*46*(1-pow(1-clampf(after/.45,0,1),2))
   if one<1: frame=11+int(t*24)%4
   else: frame=TAKE-1
  var tall:float=body.tall*lerpf(1.0,body.grow,fly)
  # A lying body rests lower than a standing one.
  var rise:=lerpf(.5,.17,smoothstep(.72,1,fly))*tall
  var size:=tall*BODY*(1+.12*sin(PI*fly))
  var spot:=feet-Vector2(0,rise+lift)
  var fade:=1-smoothstep(BODY_LIFE-.30,BODY_LIFE-.03,t)
  if not frozen:
   # The shadow stays on the deck and tells how high each body is.
   # Behind her it would lie across her legs, so there it is left out.
   var clear:float=smoothstep(30,58,absf(feet.x-her.x)) if not world and feet.y<her.y and feet.y>her.y-190 else 1.0
   if clear>.02:
    if world: world.shade(feet,tall*.95*(1-.45*sin(PI*fly)),.9*fade)
    else:
     canvas.draw_set_transform(feet,0,Vector2(1,.34))
     canvas.draw_circle(Vector2.ZERO,tall*.30*(1-.45*sin(PI*fly)),Color(0,0,0,.34*fade*clear),true,-1,true)
     canvas.draw_set_transform(Vector2.ZERO)
   if fly<.4: canvas.reactions.glow(canvas,spot+Vector2(0,size*.25),Vector2.ONE*size*(1-fly),Color("ff7a2e",.5*(1-fly*2.5)))
   # Dust where he is torn off the road, dust where he comes down.
   if fly<.5: cloud(canvas,world,body.from,tall*.06,tall*(.35+.9*fly),fly*2,body.id*.37,.75*(1-fly*2))
   var dust:=after/.36
   if dust>0 and dust<1:
    # Three drawn clouds roll out to both sides, none like the other.
    for n in 3: cloud(canvas,world,feet+Vector2((n-1)*tall*(.10+.34*dust)+tall*.06*noise(body.id+n),0),tall*(.03+.05*dust*(1+n%2)),tall*(.30+.10*noise(body.id*1.7+n)+.30*dust),dust,body.id+n*.31,.80*(1-dust*dust))
  var tint:=Color(7,7,7) if frozen else Color(.88,.88,.90,fade)
  if not frozen and body.place.is_finite() and canvas.battlefield:
   var lit:float=canvas.battlefield.siege.glow_at(body.place+Vector3(0,2.0+3.0*sin(PI*fly),0))
   var hue:Color=canvas.battlefield.siege.hue_at
   tint=Color(tint.r*(1+lit*(2.6*hue.r-.25)),tint.g*(1+lit*(2.6*hue.g-.25)),tint.b*(1+minf(lit,1.5)*(2.6*hue.b-.25)),tint.a)
  # A hot rim right after release sells the hit.
  if not frozen and t<.16: tint=tint.lerp(Color(1.5,2.1,1.4,fade) if canvas.battlefield and canvas.battlefield.siege.green>.5 else Color(2.9,1.6,1.1,fade),1-t/.16)
  var cell:=Vector2(frame%8,(body.id%2)*2+frame/8)*CELL
  var spin:float=0.0 if frozen else body.turns*TAU*smoothstep(0,1,fly)
  if world:
   world.body(feet,rise+lift,size,spin,Rect2(cell,Vector2.ONE*CELL),Color.WHITE if frozen else tint,1.0 if frozen else 0.0)
   continue
  canvas.draw_set_transform(spot,spin)
  canvas.draw_texture_rect_region(sheet,Rect2(-Vector2.ONE*size*.5,Vector2.ONE*size),Rect2(cell,Vector2.ONE*CELL),tint)
 canvas.draw_set_transform(Vector2.ZERO)
 if world: world.done()

# One cloud of the dust that is painted for the bosses, so dust looks the same everywhere.
func cloud(canvas,world,feet:Vector2,high:float,wide:float,age:float,id:float,strong:float):
 if strong<=.01: return
 if world: world.cloud(feet,high,wide,noise(id)*TAU+age*.5,strong)
 else: canvas.draw_circle(feet-Vector2(0,high),wide*.3,Color(.86,.80,.74,.5*strong),true,-1,true)

func draw_blast(canvas,age:float):
 # Fire only where the blow is fire. The Queen's and the Thresher's have their own
 # dust, acid and craters (art rule number one, point 3).
 if canvas.b.artillery() or (canvas.b.boss>0 and canvas.b.stage>0) or canvas.fire(center+Vector2(0,24),330*heavy(),age): return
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
  canvas.draw_colored_polygon(square,Color(preload("res://src/palette.gd").LOSS if preload("res://src/palette.gd").strict else Color("ffb84a"),fade))
 write(canvas,font,"−1 LIFE",place+Vector2(30*grow,17*grow),46,Color("ff5048",fade),grow)

func write(canvas,font:Font,text:String,at_point:Vector2,size:int,tint:Color,grow:float):
 var wide:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 canvas.draw_set_transform(at_point,0,Vector2.ONE*grow)
 canvas.draw_string_outline(font,Vector2(-wide*.5,0),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,12,Color(.04,.08,.15,tint.a))
 canvas.draw_string(font,Vector2(-wide*.5,0),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)
 canvas.draw_set_transform(Vector2.ZERO)
