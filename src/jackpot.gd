extends RefCounted

# A fallen boss pays out. The score flashes, bursts into coins, they rain on
# the road and then fly into her. Later the prices hang above the power gates.
# Everything follows the battle clock, so a break holds it.
const SHEET:=preload("res://assets/arcade/gold.png")
const WIDTHS:=[85,54,82,81,89,82,83,81,84,83]
const BURST:=5.5 # seconds after he fell
const CALL:=6.75 # the first coin leaves the road
const HOP:=7.6 # they are all in, she jumps
const FLIGHT:=.42
const PIECES:=[84,64,46,30] # for S, A, B and C
var grays:={}

# The same picture without its colours, made once.
func gray_of(sheet:Texture2D)->Texture2D:
 if not grays.has(sheet):
  var image:=sheet.get_image()
  if image.is_compressed(): image.decompress()
  image.adjust_bcs(.86,.9,0)
  grays[sheet]=ImageTexture.create_from_image(image)
 return grays[sheet]

static func hopping(b)->float:
 var age:float=b.time-b.cleared_at-HOP
 return age if b.stage>0 and age>=0 and age<1.6 else -1.0

static func rnd(i:int,salt:float)->float: return fposmod(sin(i*12.9898+salt*78.233)*43758.5453,1.0)

# All ranks use a prefix of the same paths. Keep scalar calculations
# at GDScript float precision so frame selection stays identical.
var grounds:=PackedVector2Array()
var sides:=PackedVector2Array()
var sizes:=PackedFloat64Array()
var landings:=PackedFloat64Array()
var heights:=PackedFloat64Array()
var rates:=PackedFloat64Array()
var phases:=PackedFloat64Array()

func _init():
 for i in PIECES[0]:
  var far:=rnd(i,1)
  grounds.append(Vector2(270+(rnd(i,2)-.5)*(330+150*far),560+270*far))
  sizes.append(lerpf(24,46,far))
  landings.append(.42+.34*rnd(i,3))
  heights.append(190+150*rnd(i,4))
  rates.append(1.1+1.4*rnd(i,5))
  phases.append(rnd(i,6))
  sides.append(Vector2((rnd(i,7)-.5)*220,-120*rnd(i,8)))

func coin(canvas,at:Vector2,size:float,turn:float,pays:=true,alpha:=1.0):
 var frame:=int(fposmod(turn,1.0)*16)%16
 canvas.draw_texture_rect_region(SHEET,Rect2(at-Vector2.ONE*size*.5,Vector2.ONE*size),Rect2(frame*64,256 if pays else 320,64,64),Color(1,1,1,alpha))

func breadth(value:int,high:float)->float:
 var wide:=0.0
 for letter in str(value): wide+=WIDTHS[int(letter)]*high/122*.98
 return wide

func number(canvas,at:Vector2,value:int,high:float,pays:=true):
 var pen:=at.x-breadth(value,high)*.5
 for letter in str(value):
  var n:=int(letter)
  var wide:float=WIDTHS[n]*high/122
  canvas.draw_texture_rect_region(SHEET,Rect2(pen,at.y-high*.5,wide,high),Rect2(n*100+(100-WIDTHS[n])*.5,3 if pays else 131,WIDTHS[n],122))
  pen+=wide*.98

# A price in the air, coins circling it. One she cannot pay is dull stone.
func price(canvas,at:Vector2,value:int,high:float,pays:bool,clock:float):
 if pays: at.y+=sin(clock*2.4)*high*.05
 var reach:=Vector2(breadth(value,high)*.5+high*.26,high*.30)
 if pays: canvas.reactions.glow(canvas,at,Vector2(reach.x*3.2,high*2.4),Color(1,.72,.18,.55+.12*sin(clock*5)))
 for front in 2:
  if front: number(canvas,at,value,high,pays)
  for i in 4:
   var angle:=(clock*1.7 if pays else .5)+i*TAU/4
   if (sin(angle)>0)!=(front==1): continue
   coin(canvas,at+Vector2(cos(angle)*reach.x,sin(angle)*reach.y+high*.12),high*(.44+.09*sin(angle)),clock*1.3+i*.27 if pays else i*.3+.05,pays)
 if not pays: return
 for i in 5:
  var beat:=fposmod(clock*.9+rnd(i,3),1.0)
  var spot:=at+Vector2((rnd(i,1)-.5)*reach.x*2.1,(rnd(i,2)-.5)*high*1.2)
  var arm:=high*.17*sin(PI*beat)
  for turn in [Vector2.RIGHT,Vector2.DOWN]: canvas.draw_line(spot-turn*arm,spot+turn*arm,Color(1,.97,.8,.9),1.6,true)

# What is hers so far: counts up while the coins arrive and down as she pays.
func purse(canvas,b):
 var age:float=b.time-b.cleared_at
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

func draw(canvas,b,chest:Vector2,choosing:bool):
 if b.stage==0: return
 var age:float=b.time-b.cleared_at
 if choosing or b.gate_no+1<=b.rows() and age>=CALL-.25 and age<b.rest()+(b.rows()-1)*b.ROW_TIME+b.GATE_AT+.6: purse(canvas,b)
 if b.ranks.is_empty() or age<BURST or age>HOP+.5: return
 var from:=Vector2(270,232)
 var since:=age-BURST
 # The plate goes off like a bell.
 var flash:=maxf(0,1-since/.3)
 if flash>0:
  canvas.reactions.glow(canvas,from,Vector2.ONE*(260+520*(1-flash)),Color(1,.85,.4,flash))
  canvas.draw_arc(from,60+420*(1-flash),0,TAU,56,Color(1,.9,.5,flash),14*flash+1,true)
 var many:int=PIECES[b.ranks[-1]]
 var arrived:=0.0
 for i in many:
  var ground:=grounds[i]
  var size:=sizes[i]
  var lands:=landings[i]
  var up:=heights[i]
  var spin:float=age*rates[i]+phases[i]
  var at:=ground
  if since<lands:
   var t:=since/lands
   at=from.lerp(ground,t)-Vector2(0,up*4*t*(1-t))
   size*=lerpf(.55,1,t)
  else:
   # Two small bounces, then it lies there and glitters.
   var rest:=since-lands
   if rest<.24: at.y-=34*sin(PI*rest/.24)
   elif rest<.36: at.y-=11*sin(PI*(rest-.24)/.12)
   else: spin=phases[i]+rest*.25
  var leaves:=CALL-BURST+(HOP-CALL-FLIGHT)*float(i)/many
  if since>=leaves:
   var t:=(since-leaves)/FLIGHT
   if t>=1:
    arrived=maxf(arrived,1-(since-leaves-FLIGHT)/.12)
    continue
   var side:=sides[i]
   at=ground.lerp(chest,t*t)+side*sin(PI*t)*(1-t*.5)
   size*=1-.45*t
   canvas.draw_line(at,at-(chest-ground).normalized()*34*t,Color(1,.86,.35,.65*t),size*.35,true)
   spin=age*3
  elif since>=lands:
   canvas.draw_set_transform(ground+Vector2(0,size*.42),0,Vector2(1,.3))
   canvas.draw_circle(Vector2.ZERO,size*.42,Color(.03,.03,.09,.35),true,-1,true)
   canvas.draw_set_transform(Vector2.ZERO)
  coin(canvas,at,size,spin)
 if arrived>0:
  canvas.reactions.glow(canvas,chest,Vector2.ONE*(150+90*arrived),Color(1,.8,.3,.55*arrived))

