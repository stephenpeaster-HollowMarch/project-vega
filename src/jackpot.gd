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
# In steps (b.showy): when the score cracks, for C once, for S four times. Her
# rank stays hidden until the last one.
const CRACKS:=[5.9,6.75,7.8,9.1]
const LIGHTS:=[Color("e58a3c"),Color("cfe0ff"),Color("ffc93c"),Color("fff1a8")] # bronze, silver, gold, all of it
static func cracks(b)->int: return 4-b.ranks[-1] if b.showy else 1
static func burst(b)->float: return CRACKS[cracks(b)-1] if b.showy else BURST
static func call_at(b)->float: return burst(b)+CALL-BURST
static func hop(b)->float: return burst(b)+HOP-BURST
# How many cracks are behind us.
static func cracked(b,age:float)->int:
 if not b.showy: return int(age>=BURST)
 var n:=0
 while n<cracks(b) and age>=CRACKS[n]: n+=1
 return n
# Before each crack it strains, 0 to 1. After one it is quiet for a moment.
static func strain(b,age:float)->float:
 var n:=cracked(b,age)
 if n==0: return clampf((age-HIT)/(BURST-HIT),0,1)
 if n>=cracks(b): return 1.0
 return clampf(((age-CRACKS[n-1])/(CRACKS[n]-CRACKS[n-1])-.38)/.62,0,1)
static func since_crack(b,age:float)->float:
 var n:=cracked(b,age)
 return age-(CRACKS[n-1] if b.showy else BURST) if n>0 else -1.0
static func force_now(b,age:float)->float:
 return power(b) if not b.showy else [.40,.40,.60,.80,1.0][clampi(cracked(b,age)+int(strain(b,age)>0 and cracked(b,age)<cracks(b)),0,4)]
const SCORE_AT:=Vector2(270,318)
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
 var text:=spread(value)
 var k:=high*1.12/160.0*minf(1,500/maxf(1,breadth(value,high)))
 var pen:=-breadth(value,high)*.5
 for letter in text:
  var kind:=int(letter) if letter!="," else 10
  var broad:float=(BROAD[kind] if kind<10 else 44)*k*.95
  canvas.draw_texture_rect_region(DIGITS,Rect2(at+Vector2(pen+broad*.5-68*k,-80*k),Vector2(136,160)*k),Rect2(kind*136,0 if pays else 320,136,160),Color.WHITE if pays else Color(.48,.50,.55))
  pen+=broad

# A price in the air, coins circling it. One she cannot pay is plain gray: no
# coins, no light, no sparkle (Stephen, December 29).
func price(canvas,at:Vector2,value:int,high:float,pays:bool,clock:float):
 at.y+=sin(clock*2.4)*high*.05
 if not pays:
  number(canvas,at,value,high,false)
  return
 var reach:=Vector2(breadth(value,high)*.5+high*.30,high*.32)
 canvas.reactions.glow(canvas,at,Vector2(reach.x*3.2,high*2.4),Color(1,.72,.18,.55+.12*sin(clock*5)))
 for front in 2:
  if front: number(canvas,at,value,high)
  for i in 5:
   var angle:=clock*1.7+i*TAU/5
   if (sin(angle)>0)!=(front==1): continue
   var spot:=at+Vector2(cos(angle)*reach.x,sin(angle)*reach.y+high*.12)
   coin(canvas,spot,high*(.50+.13*sin(angle)),clock*1.1+i*.27,true,1.0 if front else .92)
 for i in 6:
  var beat:=fposmod(clock*.9+rnd(i,3),1.0)
  var spot:=at+Vector2((rnd(i,1)-.5)*reach.x*2.1,(rnd(i,2)-.5)*high*1.2)
  var arm:=high*.17*sin(PI*beat)
  for turn in [Vector2.RIGHT,Vector2.DOWN]: canvas.draw_line(spot-turn*arm,spot+turn*arm,Color(1,.97,.8,.9),1.6,true)

# What is hers so far: counts up while the coins arrive and down as she pays.
func purse(canvas,b,age:float):
 var held:float=b.coins
 if age<hop(b): held=b.coins-b.coins_won*(1-clampf((age-call_at(b)-FLIGHT)/(HOP-CALL-FLIGHT),0,1))
 var kick:=0.0
 if age>call_at(b)+FLIGHT and age<hop(b)+.1: kick=.5+.5*sin(age*46)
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
 if b.stage>0 and age>=RUN and age<burst(b): cut+=burst(b)-age

static func spread(value:int)->String:
 var text:=str(value)
 var out:=""
 for i in text.length():
  if i>0 and (text.length()-i)%3==0: out+=","
  out+=text[i]
 return out

# The words and the light around the show. The golden score itself, her rank and
# the coins stand in the world (stage/coins.gd).
func draw(canvas,b,chest:Vector2,choosing:bool):
 if b.stage==0: return
 var age:=shown(b)
 if choosing or b.gate_no+1<=b.rows() and age>=call_at(b)-.25 and age<b.rest()+(b.rows()-1)*b.ROW_TIME+b.GATE_AT+.6: purse(canvas,b,age)
 if b.ranks.is_empty() or age<RUN or age>hop(b)+.5: return
 var force:=power(b)
 var since:=age-BURST
 if since<0:
  var come:=smoothstep(0,.22,age-RUN)
  var strain:=clampf((age-HIT)/(BURST-HIT),0,1)
  var beaten:=age-crossing(b)
  var shake:=Vector2(sin(age*83),cos(age*97))*pow(strain,1.4)*(4+8*force)
  headline(canvas,b,age,beaten,come,shake*.6)
  meter(canvas,b,age,beaten,come*(1-smoothstep(.0,.35,strain)))
  return
 if beaten_text(b) and since<1.5: headline(canvas,b,age,1.0,1-smoothstep(.0,.35,since),Vector2.ZERO)
 if b.showy: steps(canvas,b,age)
 var ring_in:=clampf((age-call_at(b)-FLIGHT)/(HOP-CALL-FLIGHT),0,1)
 if ring_in>0 and ring_in<1: canvas.reactions.glow(canvas,chest,Vector2.ONE*(150+50*sin(age*46)),Color(1,.8,.3,.45))
 elif age>=hop(b): canvas.reactions.glow(canvas,chest,Vector2.ONE*(200+300*(age-hop(b))),Color(1,.85,.4,.8*maxf(0,1-(age-hop(b))/.45)))

# The light of the metal that breaks open, out of the score itself.
func steps(canvas,b,age:float):
 var n:=cracked(b,age)
 var since:=since_crack(b,age)
 var tint:Color=LIGHTS[clampi(n-1,0,3)]
 var big:=1.0+.45*n
 canvas.reactions.glow(canvas,SCORE_AT,Vector2(520,300)*big*(.55+.45*exp(-since*3)),Color(tint,(.85*exp(-since*3.2)+.22*float(age<burst(b)))))

static func beaten_text(b)->bool: return b.banked>high

# Thin pixel letters get lost in front of the sea: a dark rim, and twice the weight.
func bold(canvas,at:Vector2,words:String,size:float,tint:Color,alpha:float):
 var w:=size*.085
 var dark:=Color(.03,.02,.10,.92*alpha)
 for way in [Vector2(-1.6,-1.2),Vector2(2.4,-1.2),Vector2(-1.6,2.2),Vector2(2.4,2.2),Vector2(.4,3.4),Vector2(.4,-1.8),Vector2(-2.0,.5),Vector2(3.0,.5)]: Crt.text(canvas,at+way*w,words,size,dark,1)
 for x in [0.0,.9]: Crt.text(canvas,at+Vector2(x*w,0),words,size,Color(tint,alpha),1)

# What there is to beat, and then that it is beaten.
func headline(canvas,b,age:float,beaten:float,alpha:float,off:Vector2):
 var at:=SCORE_AT+Vector2(0,62)+off
 if beaten>=0:
  var slam:=pow(1-clampf(beaten/.13,0,1),2)
  var beat:=.5+.5*sin(age*17)
  canvas.reactions.glow(canvas,at+Vector2(0,14),Vector2(520,120),Color(.35,.9,1,(.35+.2*beat)*alpha))
  bold(canvas,at,"NEW HIGH SCORE",36*(1+.42*slam),Color("7ff6ff").lerp(Color.WHITE,beat),alpha)
  return
 var words:="HIGH SCORE "+spread(high)
 if age>=HIT and b.banked<=high: words=spread(high-b.banked+1)+" TO GO"
 if high<=0: return
 bold(canvas,at+Vector2(0,2),words,25,Color.WHITE,alpha)

func meter(canvas,b,age:float,beaten:float,alpha:float):
 if alpha<=0: return
 var bar:=Rect2(82,SCORE_AT.y+112,376,15)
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

