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
# With the chest (b.showy) the times come from the battle, see chest_age() there.
const HANG_UP:=5.35 # the score makes room for the chest
# No boss has fallen yet: the plainest rank stands in, nothing is shown then.
static func rank(b)->int: return b.ranks[-1] if not b.ranks.is_empty() else 3
static func lid_at(b)->float: return b.CHEST_POPS+(60.0/130*4 if rank(b)==0 else 0.0) # top rank: fireworks first
static func stop_at(b)->float: return b.CHEST_POPS+b.CHEST_PAYS[rank(b)]
static func call_at(b)->float: return stop_at(b)+(2.9 if b.straight else 1.25) if b.showy else CALL
# Straight to the chest: the score runs while it opens and pays.
static func run_at(b)->float: return b.CHEST_OPENS if b.straight else RUN
static func full_at(b)->float: return stop_at(b) if b.straight else HIT
# Bronze, silver, gold, platinum. The last one is the metal of her rank.
const METALS:=[Vector3(.95,.47,.22),Vector3(.80,.86,.95),Vector3(1.0,.68,.24),Vector3(.62,.95,1.0)]
const SHINES:=[Color("ff8a3a"),Color("cfe0ff"),Color("ffc62e"),Color("8ff4ff")]
const TURNS:=[[.26,.52,.78],[.34,.68],[.5],[]] # when it changes, for S, A, B and C
static func turn_at(b,n:int)->float: return lerpf(run_at(b),full_at(b),TURNS[rank(b)][n])
static func metal(b,age:float)->int:
 var n:=0
 while n<TURNS[rank(b)].size() and age>=turn_at(b,n): n+=1
 return n
# The blow of the last change, 1 and gone in half a second.
static func turned(b,age:float)->float:
 var n:=metal(b,age)
 return exp(-(age-turn_at(b,n-1))*6.0) if n>0 else 0.0

# The rockets over the chest: [when it leaves, x and y of its burst from the foot of
# the chest in layout pixels, width, colour, second colour, kind]. Real sparks, drawn
# by stage/sparks.gd, heard in sound.gd.
const CLIMB:=.72
const ROCKETS:=[Color("ff4f9a"),Color("37d9ff"),Color("ffc62e"),Color("a86bff"),Color("6dff9c"),Color("ff7a3c")]
static var shells:=[]
static var planned:=""
static func rockets(b)->Array:
 var key:="%s %d"%[b.cleared_at,rank(b)]
 if planned==key and not shells.is_empty(): return shells
 planned=key
 shells=[]
 var r:=rank(b)
 var seed:=roundi(b.cleared_at*60)%97
 var add:=func(at:float,big:float,tint:Color,kind:int):
  var i:=shells.size()
  var side:=1.0 if (i+seed)%2==0 else -1.0
  shells.append([at,side*lerpf(150,222,rnd(i,seed+1.0)),lerpf(130,330,rnd(i,seed+2.0)),big*lerpf(.85,1.15,rnd(i,seed+3.0)),tint,ROCKETS[(i*2+seed+3)%6],kind])
 var pause:float=[.80,1.05,1.35,1.75][r]
 var at:float=b.CHEST_POPS-.35
 while at<stop_at(b)-1.2:
  add.call(at,255.0,ROCKETS[(shells.size()+seed)%6],shells.size()%3)
  at+=pause*lerpf(.75,1.25,rnd(shells.size(),seed+4.0))
 for n in TURNS[r].size(): add.call(turn_at(b,n)-CLIMB,340.0,SHINES[n+1],3)
 # The climax: her rank stands, the coins pour, and all of them go up.
 for n in [11,8,5,3][r]: add.call(stop_at(b)-CLIMB+.18+n*[.19,.24,.34,.5][r],350.0 if n%3==0 else 270.0,SHINES[3-r] if n%3==0 else ROCKETS[(n+seed)%6],3 if n%3==0 else n%3)
 shells.sort_custom(func(p,q): return p[0]<q[0])
 return shells
static func hop(b)->float: return stop_at(b)+b.CHEST_REST-.10 if b.showy else HOP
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
 if age<hop(b): held=b.coins-b.coins_won*(1-clampf((age-call_at(b)-FLIGHT)/(hop(b)-call_at(b)-FLIGHT),0,1))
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
 var start:=run_at(b)
 var end:=full_at(b)
 if first(b)>=high: return start+.35
 for step in 81:
  if counted(b,start+(end-start)*step/80.0)>high: return start+(end-start)*step/80.0
 return end
# Races off and slows down toward the end, so the last thousands are exciting.
static func counted(b,age:float)->int:
 var u:=clampf((age-run_at(b))/(full_at(b)-run_at(b)),0,1)
 return roundi(lerpf(first(b),b.banked,1-pow(1-u,1.35 if b.straight else 2.3)))
# The panel at the top counts along.
static func on_hud(b)->int:
 if b.stage==0 or not b.shop or b.ranks.is_empty() or b.result!="": return b.score()
 var age:=shown(b)
 return b.score() if age>=full_at(b) else first(b) if age<run_at(b) else counted(b,age)
static func power(b)->float: return [1.0,.70,.46,.28][b.ranks[-1]]

func skip(b):
 var age:=shown(b)
 if b.stage>0 and age>=RUN and age<BURST: cut+=BURST-age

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
 if b.ranks.is_empty() or age<(b.CHEST_LANDS if b.straight else RUN) or age>hop(b)+.5: return
 if b.showy:
  with_chest(canvas,b,age,chest)
  return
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
 var ring_in:=clampf((age-CALL-FLIGHT)/(HOP-CALL-FLIGHT),0,1)
 if ring_in>0 and ring_in<1: canvas.reactions.glow(canvas,chest,Vector2.ONE*(150+50*sin(age*46)),Color(1,.8,.3,.45))
 elif age>=HOP: canvas.reactions.glow(canvas,chest,Vector2.ONE*(200+300*(age-HOP)),Color(1,.85,.4,.8*maxf(0,1-(age-HOP)/.45)))

# The words around the chest: what there is to beat, OPEN, and the coins counted.
func with_chest(canvas,b,age:float,her:Vector2):
 if b.straight:
  var won:=age-crossing(b)
  if won>=0 and won<1.7:
   # Beaten while it runs: a word under the score, and gone again.
   var alpha:=1-smoothstep(1.4,1.7,won)
   var beat:=.5+.5*sin(age*17)
   bold(canvas,Vector2(270,196),"NEW HIGH SCORE",30*(1+.42*pow(1-clampf(won/.13,0,1),2)),Color("7ff6ff").lerp(Color.WHITE,beat),alpha)
 elif age<HANG_UP+.2:
  var leave:=1-smoothstep(HANG_UP-.15,HANG_UP+.1,age)
  headline(canvas,b,age,age-crossing(b),smoothstep(0,.22,age-RUN)*leave,Vector2.ZERO)
  meter(canvas,b,age,age-crossing(b),smoothstep(0,.22,age-RUN)*leave*(1-smoothstep(HIT+.1,HIT+.3,age)))
 var wait:float=age-b.CHEST_LANDS-.45
 if wait>0 and age<b.CHEST_OPENS:
  var beat:=.5+.5*sin(wait*7.5)
  var at:=Vector2(270,487)
  var grow:=1-exp(-wait*12)*cos(wait*19)
  canvas.draw_set_transform(at,0,Vector2.ONE*grow*(1+.05*beat))
  canvas.reactions.glow(canvas,Vector2.ZERO,Vector2(330,120),Color(1,.8,.25,.30+.25*beat))
  canvas.draw_style_box(plate(),Rect2(-84,-28,168,56))
  Crt.text(canvas,Vector2(0,-17),"OPEN",36,Color("ffe14a").lerp(Color.WHITE,beat),1)
  for side in [-1,1]: Crt.text(canvas,Vector2(side*(112+7*beat)-14,-14),">" if side<0 else "<",30,Color("ffe14a"))
  canvas.draw_set_transform(Vector2.ZERO)
 var lid:=lid_at(b)
 if b.straight:
  # What the climax brings, counted as it pours.
  lid=stop_at(b)+.25
 if age>=lid and age<call_at(b)+.1:
  # The counter runs evenly as long as the coins pour, and turns gold when it stands.
  var stop:=stop_at(b)+(1.7 if b.straight else 0.0)
  var done:=age>=stop+.55
  var value:=roundi(b.coins_won*clampf((age-lid)/(stop+.55-lid),0,1))
  var kick:=1+.25*exp(-(age-stop-.55)*7) if done else 1.0
  canvas.reactions.glow(canvas,Vector2(270,486),Vector2(260,90),Color(.03,.02,.10,.55))
  coin(canvas,Vector2(270-breadth(value,40)*.5-22,486),38*kick,age*(1.4 if not done else .4))
  number(canvas,Vector2(270+14,486),value,40*kick)
 var ring_in:=clampf((age-call_at(b)-FLIGHT)/(hop(b)-call_at(b)-FLIGHT),0,1)
 if ring_in>0 and ring_in<1: canvas.reactions.glow(canvas,her,Vector2.ONE*(150+50*sin(age*46)),Color(1,.8,.3,.45))
 elif age>=hop(b): canvas.reactions.glow(canvas,her,Vector2.ONE*(200+300*(age-hop(b))),Color(1,.85,.4,.8*maxf(0,1-(age-hop(b))/.45)))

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

