extends RefCounted

# A fallen boss pays out. The score races toward her record, shakes, cracks and
# bursts into coins (stage/coins.gd). They rain on the road and then stream into
# her. Later the prices hang above the power gates.
# Everything follows the battle clock, so a break holds it.
const COINS:=preload("res://assets/arcade/coins.png") # 32 pictures of half a turn, gold and silver
const RUN:=2.95 # seconds after he fell: the counter starts
const HIT:=4.95 # it stops, and begins to shake
const BURST:=5.9
const CALL:=7.25 # the first coins leave the road
const HOP:=8.9 # they are all in
const SCORE_AT:=Vector2(270,300)
const DIGITS:=preload("res://assets/arcade/jackpot.png")
const BROAD:=[112,82,112,112,117,112,112,112,112,112]
const Crt:=preload("res://src/crt.gd")
const Tall:=preload("res://src/tall.gd")
const FLIGHT:=.42
var grays:={}

# The same picture without its colours, made once.
func gray_of(sheet:Texture2D)->Texture2D:
 if not grays.has(sheet):
  var image:=sheet.get_image()
  if image.is_compressed(): image.decompress()
  image.adjust_bcs(.86,.9,0)
  grays[sheet]=ImageTexture.create_from_image(image)
 return grays[sheet]

static func rnd(i:int,salt:float)->float: return fposmod(sin(i*12.9898+salt*78.233)*43758.5453,1.0)

func coin(canvas,at:Vector2,size:float,turn:float,pays:=true,alpha:=1.0):
 var frame:=int(fposmod(turn,1.0)*32)%32
 canvas.draw_texture_rect_region(COINS,Rect2(at-Vector2.ONE*size*.5,Vector2.ONE*size),Rect2(frame%8*128,frame/8*128+(0 if pays else 512),128,128),Color(1,1,1,alpha))

func breadth(value:int,high:float)->float:
 var wide:=0.0
 for letter in spread(value): wide+=(BROAD[int(letter)] if letter!="," else 44)*high*1.12/160*.95
 return wide

func number(canvas,at:Vector2,value:int,high:float,pays:=true):
 digits(canvas,at,value,high*1.12,0,-1.0,0 if pays else 2)

# A price in the air, coins circling it. One she cannot pay is silver, and just
# as alive: it hovers, turns and glints like the others.
func price(canvas,at:Vector2,value:int,high:float,pays:bool,clock:float):
 at.y+=sin(clock*2.4)*high*.05
 var reach:=Vector2(breadth(value,high)*.5+high*.30,high*.32)
 var glow:=Color(1,.72,.18,.55+.12*sin(clock*5)) if pays else Color(.62,.76,1,.26+.08*sin(clock*3))
 canvas.reactions.glow(canvas,at,Vector2(reach.x*3.2,high*2.4),glow)
 for front in 2:
  if front: number(canvas,at,value,high,pays)
  for i in 5:
   var angle:=clock*(1.7 if pays else 1.15)+i*TAU/5
   if (sin(angle)>0)!=(front==1): continue
   var spot:=at+Vector2(cos(angle)*reach.x,sin(angle)*reach.y+high*.12)
   coin(canvas,spot,high*(.50+.13*sin(angle)),clock*(1.1 if pays else .8)+i*.27,pays,1.0 if front else .92)
 for i in 6 if pays else 3:
  var beat:=fposmod(clock*.9+rnd(i,3),1.0)
  var spot:=at+Vector2((rnd(i,1)-.5)*reach.x*2.1,(rnd(i,2)-.5)*high*1.2)
  var arm:=high*.17*sin(PI*beat)
  for turn in [Vector2.RIGHT,Vector2.DOWN]: canvas.draw_line(spot-turn*arm,spot+turn*arm,Color(1,.97,.8,.9) if pays else Color(.9,.96,1,.8),1.6,true)

# What is hers so far: counts up while the coins arrive and down as she pays.
func purse(canvas,b,age:float):
 var held:float=b.coins
 if age<HOP: held=b.coins-b.coins_won*(1-clampf((age-CALL-FLIGHT)/(HOP-CALL-FLIGHT),0,1))
 var kick:=0.0
 if age>CALL+FLIGHT and age<HOP+.1: kick=.5+.5*sin(age*46)
 var paid:float=b.time-b.picked_at
 if paid>=0 and paid<.5: kick=maxf(kick,1-paid/.5)
 var value:=roundi(held)
 var high:=30.0+5*kick
 var wide:=breadth(value,high)+44
 var at:=Vector2(270,92)
 canvas.draw_style_box(plate(),Rect2(at-Vector2(wide*.5+14,22),Vector2(wide+28,44)))
 coin(canvas,at+Vector2(-wide*.5+17,0),36+5*kick,b.time*.5)
 number(canvas,at+Vector2(22,0),value,high)

var box:StyleBoxFlat
func plate()->StyleBoxFlat:
 if box==null:
  box=StyleBoxFlat.new()
  box.bg_color=Color(.04,.02,.09,.82)
  box.border_color=Color("ffd23a")
  box.set_border_width_all(2)
  box.set_corner_radius_all(22)
 return box

# The show after a boss, on its own clock: `cut` jumps ahead when it is skipped.
static var cut:=0.0
static var high:=0 # her best score before this run, 0 if there is none
static func shown(b)->float: return b.time-b.cleared_at+cut
static func first(b)->int: return b.banked-b.wave_score
static func crossing(b)->float:
 # The moment the counter passes the record, or never.
 if b.banked<=high: return INF
 if first(b)>=high: return RUN+.35
 for step in 81:
  if counted(b,RUN+(HIT-RUN)*step/80.0)>high: return RUN+(HIT-RUN)*step/80.0
 return HIT
# Races off and slows down toward the end, so the last thousands are exciting.
static func counted(b,age:float)->int:
 var u:=clampf((age-RUN)/(HIT-RUN),0,1)
 return roundi(lerpf(first(b),b.banked,1-pow(1-u,2.3)))
# The panel at the top counts along.
static func on_hud(b)->int:
 if b.stage==0 or not b.shop or b.ranks.is_empty() or b.result!="": return b.score()
 var age:=shown(b)
 return b.score() if age>=HIT else first(b) if age<RUN else counted(b,age)
static func power(b)->float: return [1.0,.70,.46,.28][b.ranks[-1]]

func skip(b):
 var age:=shown(b)
 if b.stage>0 and age>=RUN and age<BURST: cut+=BURST-age

func spread(value:int)->String:
 var text:=str(value)
 var out:=""
 for i in text.length():
  if i>0 and (text.length()-i)%3==0: out+=","
  out+=text[i]
 return out

# broken: 0 whole, 1 cracked. flown: seconds since it burst.
func digits(canvas,at:Vector2,value:int,tall:float,broken:float,flown:=-1.0,look:=0):
 var k:=tall/160.0
 var text:=spread(value)
 var wide:=0.0
 for letter in text: wide+=(BROAD[int(letter)] if letter!="," else 44)*k*.95
 k*=minf(1,500/wide)
 wide=minf(wide,500)
 var pen:=-wide*.5
 for n in text.length():
  var letter:=text[n]
  var kind:=int(letter) if letter!="," else 10
  var broad:float=(BROAD[kind] if kind<10 else 44)*k*.95
  var middle:=pen+broad*.5
  pen+=broad
  for row in (2 if broken>0 else 1):
   var ink:=Color(1,1,1,1.0 if row==0 else broken)
   if flown<0:
    canvas.draw_texture_rect_region(DIGITS,Rect2(at+Vector2(middle-68*k,-80*k),Vector2(136,160)*k),Rect2(kind*136,(row if look==0 else look)*160,136,160),ink)
    continue
   if row==0: continue
   # Six pieces of every digit fly apart, turning.
   for piece in 6:
    var part:=Vector2(piece%2,piece/2)
    var id:=n*7+piece
    var way:=Vector2(middle*2.4+(part.x-.5)*260+(rnd(id,1)-.5)*220,(part.y-1.2)*190-120*rnd(id,2))
    var spot:=at+Vector2(middle,0)+Vector2((part.x-.5)*68,(part.y-1)*53)*k+way*flown*1.5+Vector2(0,900*flown*flown)
    canvas.draw_set_transform(spot,(rnd(id,3)-.5)*18*flown,Vector2.ONE*(1+.8*flown))
    canvas.draw_texture_rect_region(DIGITS,Rect2(Vector2(-34,-27)*k,Vector2(68,53)*k),Rect2(kind*136+part.x*68,160+part.y*53,68,53),Color(1,1,1,1-smoothstep(.35,.7,flown)))
 if flown>=0: canvas.draw_set_transform(Vector2.ZERO)

func draw(canvas,b,chest:Vector2,choosing:bool):
 if b.stage==0: return
 var age:=shown(b)
 if choosing or b.gate_no+1<=b.rows() and age>=CALL-.25 and age<b.rest()+(b.rows()-1)*b.ROW_TIME+b.GATE_AT+.6: purse(canvas,b,age)
 if b.ranks.is_empty() or age<RUN or age>HOP+.5: return
 var force:=power(b)
 var since:=age-BURST
 if since<0:
  var come:=smoothstep(0,.22,age-RUN)
  var strain:=clampf((age-HIT)/(BURST-HIT),0,1)
  var beaten:=age-crossing(b)
  var shake:=Vector2(sin(age*83),cos(age*97))*pow(strain,1.4)*(5+11*force)
  var at:=SCORE_AT+shake+Vector2(0,-60*(1-come))
  var pulse:=.5+.5*sin(age*(9+30*strain))
  # Its light on the road and in the air grows with the strain.
  canvas.reactions.glow(canvas,at,Vector2(560,300)*(1+.5*strain*force),Color(1,.72,.22,(.30+.55*strain*(.6+.4*pulse))*come))
  canvas.draw_set_transform(Vector2(270,470),0,Vector2(1,.30))
  canvas.reactions.glow(canvas,Vector2.ZERO,Vector2.ONE*(420+120*strain),Color(1,.70,.25,(.35+.4*strain)*come))
  canvas.draw_circle(Vector2.ZERO,150,Color(.03,.03,.09,.16*come),true,-1,true)
  canvas.draw_set_transform(Vector2.ZERO)
  if strain>.12: rays(canvas,at,strain,force,age)
  var tilt:=sin(age*61)*.05*pow(strain,1.6)*(1+force)
  canvas.draw_set_transform(at,tilt,Vector2.ONE*(1+.05*strain+(.10*maxf(0,1-beaten/.3) if beaten>=0 else 0.0)))
  digits(canvas,Vector2.ZERO,counted(b,age),104,smoothstep(.10,.55,strain))
  canvas.draw_set_transform(Vector2.ZERO)
  headline(canvas,b,age,beaten,come,shake*.6)
  meter(canvas,b,age,beaten,come*(1-smoothstep(.0,.35,strain)))
  stamp(canvas,b,age,shake*.6)
  return
 # Jackpot.
 var flash:=maxf(0,1-since/.35)
 if flash>0:
  canvas.draw_rect(Tall.whole(),Color(1,.93,.70,.62*force*flash*flash))
  canvas.reactions.glow(canvas,SCORE_AT,Vector2.ONE*(420+900*force*(1-flash)),Color(1,.82,.36,flash))
 for ring in 2:
  var wave:=clampf((since-.09*ring)/.55,0,1)
  if wave>0 and wave<1:
   canvas.draw_set_transform(SCORE_AT,0,Vector2(1,.55+.45*ring))
   canvas.draw_arc(Vector2.ZERO,40+(260+260*force)*wave,0,TAU,56,Color(1,.88,.45,1-wave),16*(1-wave)*force+2,true)
   canvas.draw_set_transform(Vector2.ZERO)
 if since<.7: digits(canvas,SCORE_AT,b.banked,104,1,since)
 for i in int(34*force):
  # Splinters of light.
  var u:=since/(.5+.5*rnd(i,3))
  if u>=1: continue
  var way:=Vector2.from_angle(TAU*rnd(i,1))
  var far:=(120+330*rnd(i,2))*force*(1-pow(1-u,2.4))
  canvas.draw_line(SCORE_AT+way*far,SCORE_AT+way*(far+26*(1-u)),Color(1,.92,.55,1-u),3.2*(1-u)+.6,true)
 if beaten_text(b) and since<1.5: headline(canvas,b,age,1.0,1-smoothstep(1.1,1.5,since),Vector2(0,-40*smoothstep(0,1.5,since)))
 var ring_in:=clampf((age-CALL-FLIGHT)/(HOP-CALL-FLIGHT),0,1)
 if ring_in>0 and ring_in<1: canvas.reactions.glow(canvas,chest,Vector2.ONE*(150+50*sin(age*46)),Color(1,.8,.3,.45))
 elif age>=HOP: canvas.reactions.glow(canvas,chest,Vector2.ONE*(200+300*(age-HOP)),Color(1,.85,.4,.8*maxf(0,1-(age-HOP)/.45)))

static func beaten_text(b)->bool: return b.banked>high

func rays(canvas,at:Vector2,strain:float,force:float,age:float):
 for i in 12:
  var angle:=i*TAU/12+.35*sin(age*2+i)+rnd(i,4)
  var far:=(130+420*force)*strain*(.55+.45*sin(age*21+i*1.9))
  var side:=Vector2.from_angle(angle+PI*.5)*(4+16*strain)
  var tip:=Vector2.from_angle(angle)*far*Vector2(1,.8)
  canvas.draw_polygon(PackedVector2Array([at-side*.3,at+tip-side,at+tip+side,at+side*.3]),PackedColorArray([Color(1,.95,.65,.55*strain),Color(1,.8,.3,0),Color(1,.8,.3,0),Color(1,.95,.65,.55*strain)]))

# Thin pixel letters get lost in front of the sea: a dark rim, and twice the weight.
func bold(canvas,at:Vector2,words:String,size:float,tint:Color,alpha:float):
 var w:=size*.085
 var dark:=Color(.03,.02,.10,.92*alpha)
 for way in [Vector2(-1.6,-1.2),Vector2(2.4,-1.2),Vector2(-1.6,2.2),Vector2(2.4,2.2),Vector2(.4,3.4),Vector2(.4,-1.8),Vector2(-2.0,.5),Vector2(3.0,.5)]: Crt.text(canvas,at+way*w,words,size,dark,1)
 for x in [0.0,.9]: Crt.text(canvas,at+Vector2(x*w,0),words,size,Color(tint,alpha),1)

# What there is to beat, and then that it is beaten.
func headline(canvas,b,age:float,beaten:float,alpha:float,off:Vector2):
 var at:=SCORE_AT+Vector2(0,-88)+off
 if beaten>=0:
  var slam:=pow(1-clampf(beaten/.13,0,1),2)
  var beat:=.5+.5*sin(age*17)
  canvas.reactions.glow(canvas,at+Vector2(0,14),Vector2(520,120),Color(.35,.9,1,(.35+.2*beat)*alpha))
  bold(canvas,at,"NEW HIGH SCORE",36*(1+1.6*slam),Color("7ff6ff").lerp(Color.WHITE,beat),alpha)
  return
 var words:="HIGH SCORE "+spread(high)
 if age>=HIT and b.banked<=high: words=spread(high-b.banked+1)+" TO GO"
 if high<=0: return
 bold(canvas,at+Vector2(0,2),words,25,Color.WHITE,alpha)

func meter(canvas,b,age:float,beaten:float,alpha:float):
 if alpha<=0: return
 var bar:=Rect2(82,SCORE_AT.y+66,376,15)
 var full:=clampf(counted(b,age)/float(maxi(1,maxi(high,1) if high>0 else b.banked)),0,1)
 var tint:=Color("ffb52e") if beaten<0 else Color("7ff6ff")
 canvas.draw_rect(bar.grow(4),Color(.05,.03,.10,.85*alpha))
 canvas.draw_rect(bar.grow(4),Color(1,.86,.45,.9*alpha),false,2)
 var fill:=Rect2(bar.position,Vector2(bar.size.x*full,bar.size.y))
 canvas.draw_rect(fill,Color(tint,alpha))
 canvas.draw_rect(Rect2(fill.position,Vector2(fill.size.x,5)),Color(1,1,1,.55*alpha))
 var tip:=Vector2(fill.end.x,bar.get_center().y)
 if age<HIT:
  canvas.reactions.glow(canvas,tip,Vector2.ONE*76,Color(tint.lerp(Color.WHITE,.4),alpha))
  for i in 9:
   var u:=fposmod(age*2.6+rnd(i,1),1.0)
   var way:=Vector2.from_angle(-PI*.95+PI*.9*rnd(i+int(age*2.6+rnd(i,1))*5,2))
   canvas.draw_line(tip+way*36*u,tip+way*(36*u+9),Color(1,.93,.6,(1-u)*alpha),2,true)

# Her rank for the wave comes down like a stamp when the counter stops.
func stamp(canvas,b,age:float,off:Vector2):
 var since:=age-HIT
 if since<0: return
 var rank:int=b.ranks[-1]
 var tint:Color=[Color("ffcf2e"),Color("7ee6a1"),Color("63c8ff"),Color("c3cad6")][rank]
 var fall:=clampf(since/.13,0,1)
 var at:=Vector2(270,SCORE_AT.y-146)+off
 canvas.reactions.glow(canvas,at,Vector2.ONE*(150+190*maxf(0,1-(since-.13)/.4)),Color(tint,.55*fall))
 var tall:=80*lerpf(3.6,1,fall*fall)
 bold(canvas,at-Vector2(0,tall*.5),b.GRADES[rank],tall,tint,1.0)
