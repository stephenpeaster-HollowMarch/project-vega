extends CanvasLayer

# The game lives in an arcade cabinet. When she is down the countdown runs: tap
# the coin, hear it drop, slap the button. Let it run out and the picture pulls
# back to the cabinet, with the high scores on its monitor. A new game dives
# back into the glass.
signal again
signal leave
signal comment
signal leveled(value:int)
signal slapped
const Scores=preload("res://src/scores.gd")
const LETTERS:=preload("res://assets/arcade/letters.png")
const PIECES:=preload("res://assets/arcade/pieces.png")
const CABINET:=preload("res://assets/arcade/cabinet.png")
const DOWN:=[preload("res://assets/arcade/down.png"),preload("res://assets/arcade/nyx-down.png")]
const PANT:=[preload("res://assets/arcade/pant.png"),preload("res://assets/arcade/nyx-pant.png")]
# Where each kneels on the neon floor: middle, sole and width of the picture.
const KNEEL:=[Vector3(270,565,532),Vector3(286,572,292)]
const TYPE:=preload("res://assets/barlow/BarlowCondensed-BlackItalic.ttf")
const ORDER:=" ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789?!.-^v:+><"
enum Show { OFF, CONTINUE, BOARD, DIVE, MENU }
const COUNT:=10.0
const DROP:=.42 # the coin on its way into the slot
const PULL:=1.25 # seconds to step back from the glass
const PLUNGE:=.95
# The glass on the cabinet picture, and how large the picture hangs.
const GLASS:=Rect2(304,204,416,548)
const HANG:=.94
const START:=Rect2(120,690,300,250)
# On the cabinet the coin hovers over the panel and drops into the slot below.
const PANEL_COIN:=Vector2(408,806)
const SLOT:=Vector2(262,918)
const COIN:=Vector2(270,622)
const CAB_BUTTON:=Rect2(150,752,240,130)
const BREATHS:=12.0 # pictures of motion a second

var show:int=Show.OFF
var page:=Control.new() # behind her
var body:=Control.new() # Vega herself, bent by her breath
var front:=Control.new() # everything before her
var pen:Control=page
var lungs:=ShaderMaterial.new()
var table:Scores
var clock:=0.0
var age:=0.0 # since this screen came up
var coin_at:=-1.0
var press_at:=-1.0
var hero:=0
var score:=0
var won:=false
var row:=-1
var typing:=false
var typed:=PackedInt32Array([0,0,0])
var sound:Callable=func(_n,_v:=0.0,_p:=1.0): pass
var beeped:=10
const ABC:="ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"

func _init():
 layer=8
 soft.fill=GradientTexture2D.FILL_RADIAL
 soft.fill_from=Vector2(.5,.5)
 soft.fill_to=Vector2(1,.5)
 soft.width=128
 soft.height=128
 soft.gradient=Gradient.new()
 soft.gradient.offsets=PackedFloat32Array([0,.35,.7,1])
 soft.gradient.colors=PackedColorArray([Color(1,1,1,1),Color(1,1,1,.55),Color(1,1,1,.14),Color(1,1,1,0)])
 lungs.shader=preload("res://src/down.gdshader")
 lungs.set_shader_parameter("motion",PANT[0])
 body.material=lungs
 for part in [page,body,front]:
  part.set_anchors_preset(Control.PRESET_FULL_RECT)
  part.mouse_filter=Control.MOUSE_FILTER_IGNORE
  add_child(part)
 page.draw.connect(paint_back)
 body.draw.connect(paint_body)
 front.draw.connect(paint_front)
 hide()

# counts: runs that used the test menu are shown, but never enter the table.
var counts:=true
func open(who:int,points:int,victory:bool,ranked:=true):
 counts=ranked
 hero=who
 score=points
 won=victory
 coin_at=-1
 press_at=-1
 beeped=10
 row=-1
 typing=false
 visible=true
 if victory: board()
 else: turn(Show.CONTINUE)

# The cabinet waiting for a player. Art and high scores take turns on it.
const TITLES:=preload("res://assets/vega-menu.png")
const ATTRACT:=9.0 # seconds of art, then the scores for a while
const SCORES_FOR:=5.0
var level:=1
var from_afar:=true
func open_menu(who:int,hardness:int,pull:=false):
 hero=who
 level=hardness
 row=-1
 typing=false
 won=true
 from_afar=not pull
 coin_at=-1
 picking=false
 visible=true
 turn(Show.MENU)
 if pull: sound.call("zoom_out",-4)

func attract()->bool: return picking or coin_at>=0 or fmod(age,ATTRACT+SCORES_FOR)<ATTRACT

func turn(to:int):
 show=to
 age=0
 press_at=-1
 redraw()

func board():
 coin_at=-1
 row=table.rank_of(score) if counts else -1
 typing=row>=0
 if typing:
  for i in 3: typed[i]=ABC.find(table.initials[i])
 turn(Show.BOARD)
 sound.call("zoom_out",-4)

func close():
 show=Show.OFF
 hide()

func redraw():
 for part in [page,body,front]: part.queue_redraw()

func busy()->bool: return show!=Show.OFF

func _process(dt):
 if show==Show.OFF: return
 clock+=dt
 age+=dt
 match show:
  Show.CONTINUE:
   var left:=ceili(COUNT-age)
   if coin_at<0 and left<beeped and left>0:
    beeped=left
    sound.call("tick",-2,1.0+.035*(10-left))
   if coin_at<0 and age>=COUNT: board()
   if press_at>=0 and age-press_at>.34:
    close()
    again.emit()
  Show.BOARD,Show.MENU:
   if show==Show.MENU and not picking and paid():
    picking=true
    chosen_at=clock
    sound.call("ui_pick",-2)
   if press_at>=0 and age-press_at>.30:
    to_menu=show==Show.MENU and attract()
    turn(Show.DIVE)
    sound.call("zoom_in",-3)
    again.emit()
  Show.DIVE:
   if age>=PLUNGE: close()
 redraw()

# Every tap and key while one of these screens is up. The dive lets play begin.
func handle(e:InputEvent)->bool:
 if show==Show.OFF or show==Show.DIVE: return false
 var at:=Vector2(-1,-1)
 if (e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT) and e.pressed: at=e.position
 var go:bool=e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER,KEY_SPACE]
 if show==Show.CONTINUE: tap_continue(at,go)
 elif show==Show.MENU: tap_menu(at,go,e)
 else: tap_board(at,go,e)
 return true

func tap_continue(at:Vector2,go:bool):
 if age<.35 or press_at>=0: return
 if coin_at<0:
  if go or at.distance_to(COIN)<118:
   coin_at=age
   sound.call("coin",2)
  elif START.has_point(at): sound.call("ui_back",-4,.8)
  elif Rect2(0,0,140,60).has_point(at): board()
 elif age-coin_at>DROP and (go or START.has_point(at)): press()

# No coin, no game. Returns true once the machine has its credit.
func paid()->bool: return coin_at>=0 and clock-coin_at>DROP
func insert():
 if coin_at>=0: return
 coin_at=clock
 sound.call("coin",2)

func press():
 press_at=age
 sound.call("slap",2)
 slapped.emit()

func tap_board(at:Vector2,go:bool,e:InputEvent):
 if age<PULL*.8 or press_at>=0: return
 if typing:
  if e is InputEventKey and e.pressed:
   var c:=char(e.unicode).to_upper() if e.unicode>0 else ""
   if c.length()==1 and ABC.contains(c):
    typed[0]=typed[1]
    typed[1]=typed[2]
    typed[2]=ABC.find(c)
    sound.call("ui_move",-3,1.1)
   elif go: enter()
   return
  if at.x<0: return
  for i in 3:
   for way in [-1,1]:
    if arrow(i,way).has_point(at):
     typed[i]=posmod(typed[i]-way,ABC.length())
     sound.call("ui_move",-3,1.0+.04*typed[i]/12.0)
     return
  if CAB_BUTTON.has_point(at) or done_box().has_point(at): enter()
  return
 if Rect2(0,0,150,66).has_point(at):
  sound.call("ui_back",-2)
  close()
  leave.emit()
 elif Rect2(390,0,150,66).has_point(at): comment.emit()
 elif coin_at<0 and (go or at.distance_to(PANEL_COIN)<78 or Rect2(90,600,360,110).has_point(at)): insert()
 elif go or CAB_BUTTON.has_point(at) or Rect2(90,600,360,110).has_point(at):
  if paid(): press()
  elif coin_at<0: sound.call("ui_back",-4,.8)

# Boxes on the glass, in the monitor's own layout.
func level_box(i:int)->Rect2: return Rect2(28+i*124,452,112,38)
var picking:=false # the coin is in, she chooses
func tap_menu(at:Vector2,go:bool,e:InputEvent):
 if press_at>=0 or age<.3: return
 if e is InputEventKey and e.pressed and not e.echo:
  match e.keycode:
   KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D,KEY_UP,KEY_W,KEY_DOWN,KEY_S,KEY_TAB:
    if picking: swap()
   KEY_1,KEY_2,KEY_3:
    if picking: harden(e.keycode-KEY_1)
 if coin_at<0:
  # Any tap on the glass or the coin pays. The dead button only knocks.
  if go or at.distance_to(PANEL_COIN)<78 or at.x>=0 and Rect2(place()+GLASS.position*zoom(),GLASS.size*zoom()).has_point(at): insert()
  elif CAB_BUTTON.has_point(at): sound.call("ui_back",-4,.8)
  return
 if not picking: return
 if go or CAB_BUTTON.has_point(at) or Rect2(90,652,360,60).has_point(at):
  press()
  return
 if at.x<0: return
 var on_glass:=(at-place())/zoom()-GLASS.position
 for i in 3:
  if level_box(i).grow(5).has_point(on_glass):
   harden(i)
   return
 for i in ROSTER:
  if slot_box(i).grow(4).has_point(on_glass):
   if i<2 and i!=hero: swap()
   elif i>1: sound.call("ui_back",-4,.8)
   return
 # A tap on the big picture shows the other one.
 if Rect2(104,44,300,338).has_point(on_glass): swap()

func harden(value:int):
 level=value
 sound.call("ui_pick",-3,.9+.12*value)
 leveled.emit(value)
func swap():
 hero=1-hero
 chosen_at=clock
 sound.call("ui_move",-1)
 sound.call("ui_pick",-9,1.2)

func arrow(i:int,way:int)->Rect2: return Rect2(108+i*110,342 if way<0 else 508,104,84)
func done_box()->Rect2: return Rect2(170,612,200,74)

func enter():
 var who:=""
 for i in 3: who+=ABC[typed[i]]
 row=table.add(who,score)
 typing=false
 sound.call("jingle",-2)
 redraw()

# --- drawing ---------------------------------------------------------------
func text(at:Vector2,words:String,size:float,tint:Color,align:=1):
 var step:=size*.80
 var x:=at.x-(words.length()*step*.5 if align==1 else words.length()*step if align==2 else 0.0)
 for c in words:
  var k:=ORDER.find(c)
  if k>0: pen.draw_texture_rect_region(LETTERS,Rect2(x-size*.10,at.y,size,size),Rect2((k%16)*64,(k/16)*64,64,64),tint)
  x+=step

var soft:=GradientTexture2D.new()
func glow(at:Vector2,wide:Vector2,tint:Color): pen.draw_texture_rect(soft,Rect2(at-wide*1.35,wide*2.7),false,tint)

# Where things are drawn: the whole screen, or the glass of the cabinet.
var view:=Transform2D.IDENTITY
var far:=0.0 # 0 with the nose on the glass, 1 a step back
var clear:=0.0 # how much of the running game shows through the glass
var shrinking:=false # the last picture still hangs on the monitor
func place()->Vector2:
 return Vector2(270,480).lerp(Vector2(270,450),far)-GLASS.get_center()*zoom()
func zoom()->float: return lerpf((1010.0+2*preload("res://src/tall.gd").spare)/GLASS.size.y,HANG,far)

func aim_view():
 view=Transform2D.IDENTITY
 shrinking=false
 match show:
  Show.CONTINUE: return
  Show.BOARD:
   far=1-pow(1-clampf(age/PULL,0,1),3)
   clear=0
   shrinking=age<PULL*.55 and not won
  Show.MENU:
   far=1.0 if from_afar else 1-pow(1-clampf(age/PULL,0,1),3)
   clear=0
  Show.DIVE:
   far=1-pow(clampf(age/PLUNGE,0,1),2.2)
   clear=clampf(age/PLUNGE*1.6,0,1)
 var size:=zoom()
 var corner:=place()+GLASS.position*size
 if shrinking:
  var fit:=GLASS.size.y/960.0
  view=Transform2D(0,Vector2.ONE*size*fit,0,corner+Vector2((GLASS.size.x-540*fit)*.5*size,0))
 else: view=Transform2D(0,Vector2.ONE*size,0,corner)

func paint_back():
 pen=page
 aim_view()
 if show!=Show.CONTINUE: pen.draw_rect(Rect2(place()+GLASS.position*zoom(),GLASS.size*zoom()).grow(6),Color(.012,.010,.030,1-clear))
 pen.draw_set_transform_matrix(view)
 if show==Show.CONTINUE: scene_back(age)
 elif shrinking: scene_back(COUNT-.01)

func paint_body():
 pen=body
 if show!=Show.CONTINUE and not shrinking: return
 lungs.set_shader_parameter("motion",PANT[hero])
 lungs.set_shader_parameter("phase",fmod(clock*BREATHS,25.0))
 pen.draw_set_transform_matrix(view)
 var spot:Vector3=KNEEL[hero]
 var art:Texture2D=DOWN[hero]
 var tall:float=spot.z*art.get_height()/art.get_width()
 pen.draw_texture_rect(art,Rect2(spot.x-spot.z*.5,spot.y-tall,spot.z,tall),false)

func paint_front():
 pen=front
 pen.draw_set_transform_matrix(view)
 if show==Show.CONTINUE:
  scene_front(age)
  return
 if shrinking:
  scene_front(COUNT-.01)
  # It gives way to the scores.
  pen.draw_rect(Rect2(-400,-200,1340,1400),Color(.01,.01,.03,smoothstep(PULL*.2,PULL*.55,age)))
 elif clear<1:
  if show==Show.MENU and attract() or show==Show.DIVE and to_menu: draw_title(1-clear)
  else: draw_scores(1-clear)
 draw_cabinet()

func draw_cabinet():
 var size:=zoom()
 var corner:=place()
 view=Transform2D.IDENTITY
 pen.draw_set_transform_matrix(view)
 var sheet:=Rect2(corner,Vector2(1024,1024)*size)
 pen.draw_texture_rect(CABINET,sheet,false)
 # The cabinet runs on past its picture, for any shape of screen.
 pen.draw_rect(Rect2(sheet.position.x-900,-1500,900,4000),Color("0b0912"))
 pen.draw_rect(Rect2(sheet.end.x,-1500,900,4000),Color("080c12"))
 pen.draw_texture_rect_region(CABINET,Rect2(sheet.position.x,sheet.position.y-900,sheet.size.x,901),Rect2(0,0,1024,3))
 pen.draw_texture_rect_region(CABINET,Rect2(sheet.position.x,sheet.end.y-1,sheet.size.x,900),Rect2(0,1021,1024,3))
 if show in [Show.BOARD,Show.MENU] and far>.9:
  # The button on the panel begs to be hit.
  var hit:=corner+Vector2(512,858)*size
  var beat:=.5+.5*sin(clock*6)
  # It lights up for a coin, and to confirm the letters.
  var lit:=paid() or typing
  if lit: glow(hit,Vector2(90,56)*(1+.08*beat),Color(.25,1,.25,.55+.35*beat))
  var part:=2 if press_at>=0 else 1 if lit else 0
  pen.draw_texture_rect_region(PIECES,Rect2(hit-Vector2(58,54),Vector2(116,102)),Rect2(part*341,0,341,300))
  if not typing and show==Show.BOARD:
   chip(Rect2(10,10,122,44),"MENU")
   chip(Rect2(408,10,122,44),"NOTE")
  if not typing and not paid():
   # The coin floats in front of the panel, then arcs into its slot.
   var fly:=clampf((clock-coin_at)/DROP,0,1) if coin_at>=0 else 0.0
   var at:=PANEL_COIN.lerp(SLOT,fly)-Vector2(0,sin(fly*PI)*70)
   spin_coin(at,46*(1-.72*fly*fly),fly)

func chip(r:Rect2,word:String):
 pen.draw_rect(r,Color(.03,.02,.08,.82))
 pen.draw_rect(r,Color("ff5ad0"),false,2)
 text(Vector2(r.get_center().x,r.position.y+9),word,26,Color("ffd2f2"))

var to_menu:=false
func solid(at:Vector2,words:String,size:float,top:Color,low:Color,side:Color): preload("res://src/knockout.gd").pixels(pen,at,words,size,top,low,side)

func dark(alpha:float)->Color: return Color(.012,.010,.030,alpha)
func draw_title(alpha:float):
 if picking:
  draw_select(alpha)
  return
 # The painting for the commander fills the tube.
 var fade:=Color(1,1,1,alpha)
 var which:=int(clock/ATTRACT)%3
 pen.draw_texture_rect_region(TITLES,Rect2(0,0,416,548),Rect2(14+which*557,30,529,697),fade)
 for i in 26: pen.draw_rect(Rect2(0,300+i*10,416,11),dark(alpha*.94*smoothstep(0,16,i)))
 pen.draw_rect(Rect2(0,fmod(clock*60,640)-60,416,46),Color(1,1,1,.035*alpha))
 solid(Vector2(208,344),"BULLET",70,Color(1,1,1,alpha),Color(.72,.94,1,alpha),Color(.85,.10,.55,alpha))
 solid(Vector2(208,412),"BELLES",70,Color(1,.96,.52,alpha),Color(1,.64,.10,alpha),Color(.75,.19,.03,alpha))
 if fmod(clock,1.0)<.62: text(Vector2(208,492),"INSERT COIN",36,Color("8ffcff",alpha))

# Choose your belle: the list on the left, the chosen one full size beside it.
const SELECT:=preload("res://assets/arcade/select.png")
const ROSTER:=4 # two are still to come
func slot_box(i:int)->Rect2: return Rect2(18,52+i*82,74,74)
var chosen_at:=-9.0
func draw_select(alpha:float):
 var fade:=Color(1,1,1,alpha)
 var tint:Color=[Color("ff9a1e"),Color("a04dff")][hero]
 pen.draw_rect(Rect2(0,0,416,548),dark(alpha))
 # Her colour behind her, with rays that turn slowly.
 var stage:=Rect2(104,44,300,338)
 pen.draw_rect(stage,Color(tint.darkened(.72),alpha))
 var middle:=stage.position+Vector2(150,180)
 for i in 14:
  var a:=Vector2.from_angle(i*TAU/14+clock*.12)
  var b:=Vector2.from_angle(i*TAU/14+.22+clock*.12)
  var ray:=Geometry2D.intersect_polygons(PackedVector2Array([middle,middle+a*400,middle+b*400]),PackedVector2Array([stage.position,Vector2(stage.end.x,stage.position.y),stage.end,Vector2(stage.position.x,stage.end.y)]))
  for shape in ray: pen.draw_colored_polygon(shape,Color(tint,.20*alpha))
 var enter:=1-pow(1-clampf((clock-chosen_at)/.28,0,1),3)
 pen.draw_texture_rect_region(SELECT,Rect2(118+60*(1-enter),32,278,356),Rect2(hero*704,0,704,900),Color(1,1,1,alpha*enter))
 var flash:=1-clampf((clock-chosen_at)/.22,0,1)
 if flash>0: pen.draw_rect(stage,Color(1,1,1,.55*flash*alpha))
 pen.draw_rect(stage,Color(tint,alpha),false,3)
 text(Vector2(208,15),"CHOOSE YOUR BELLE",25,Color("8ffcff",alpha))
 for i in ROSTER:
  var r:=slot_box(i)
  if i<2: pen.draw_texture_rect_region(SELECT,r,Rect2(1410,4+i*128,124,124),fade if i==hero else Color(.55,.55,.62,alpha))
  else:
   pen.draw_rect(r,Color(.10,.08,.16,alpha))
   text(r.get_center()-Vector2(0,24),"?",48,Color(.42,.38,.55,alpha))
  if i==hero:
   var beat:=.5+.5*sin(clock*7)
   pen.draw_rect(r.grow(3+2*beat),Color("fff27a",alpha),false,4)
   text(Vector2(r.position.x-2,r.position.y+22),">",28,Color("fff27a",alpha),0)
  else: pen.draw_rect(r,Color(.45,.40,.62,alpha*(1.0 if i<2 else .5)),false,2)
 solid(Vector2(208,388),["VEGA","NYX"][hero],52,Color(1,1,1,alpha),Color(tint.lightened(.45),alpha),Color(tint.darkened(.45),alpha))
 for i in 3:
  var r:=level_box(i)
  var hue:Color=[Color("7ee6a1"),Color("ffc64a"),Color("ff5a5a")][i]
  hue.a=alpha
  if i==level: pen.draw_rect(r,Color(hue,.26*alpha))
  pen.draw_rect(r,hue if i==level else Color(hue,.45*alpha),false,2)
  text(Vector2(r.get_center().x,r.position.y+8),["EASY","MEDIUM","HARD"][i],21,hue if i==level else Color(hue,.65*alpha))
 if fmod(clock,1.0)<.62: text(Vector2(208,500),"PRESS START",34,Color("8ffcff",alpha))

const RAINBOW:=[Color("ff5a4a"),Color("ff8a3a"),Color("ffc23a"),Color("e8ff4a"),Color("6cff4a"),Color("4affc8"),Color("4ac8ff"),Color("6a8aff"),Color("b46aff"),Color("ff5ad8")]
func draw_scores(alpha:float):
 var fade:=Color(1,1,1,alpha)
 pen.draw_texture_rect_region(PIECES,Rect2(208-129,12,258,104),Rect2(230,310,416,168),fade)
 if typing:
  text(Vector2(208,120),"NO "+str(row+1)+"  "+str(score),32,Color("fff27a"))
  # Boxes are given in screen pixels, so turn them into the monitor's layout.
  var back:=view.affine_inverse()
  for i in 3:
   for way in [-1,1]:
    var r:=arrow(i,way)
    var a:=back*r.position
    var b:=back*r.end
    pen.draw_rect(Rect2(a,b-a).grow(-5),Color(.35,.10,.45,.75))
    pen.draw_rect(Rect2(a,b-a).grow(-5),Color("ff5ad0"),false,2)
    text(Vector2((a.x+b.x)*.5,(a.y+b.y)*.5-(16 if way<0 else 12)),"^" if way<0 else "v",48,Color.WHITE)
   var c:=back*Vector2(160+i*110,434)
   text(c,ABC[typed[i]],72,Color("fff27a") if fmod(clock+i*.15,.7)<.5 else Color("ff9d12"))
  var d:=back*done_box().position
  var e:=back*done_box().end
  pen.draw_rect(Rect2(d,e-d),Color(.10,.45,.12,.9))
  pen.draw_rect(Rect2(d,e-d),Color("8aff6a"),false,2)
  text(Vector2((d.x+e.x)*.5,(d.y+e.y)*.5-20),"OK",44,Color.WHITE)
  return
 for i in table.rows.size():
  var y:=128+i*33.0
  var shown:=clampf((age-PULL*.6-i*.06)/.12,0,1) if show==Show.BOARD and row<0 else 1.0
  var tint:Color=RAINBOW[i]
  var mine:=i==row
  if mine and fmod(clock,.5)<.25: tint=Color.WHITE
  tint.a=alpha*shown
  text(Vector2(84,y),str(i+1),30,tint,2)
  text(Vector2(106,y),table.rows[i][0],30,tint,0)
  text(Vector2(388,y),str(table.rows[i][1]),30,tint,2)
  if mine:
   text(Vector2(14,y),">",30,tint,0)
 if row<0 and show!=Show.MENU and not won: text(Vector2(208,464),"YOU "+str(score),30,Color("ffd2f2",alpha))
 if fmod(clock,1.0)<.62: text(Vector2(208,500),"PRESS START" if paid() else "INSERT COIN",32,Color("8ffcff",alpha))

# The countdown. t: seconds on this screen.
func scene_back(t:float):
 var beat:=fmod(t,1.0)
 for i in 24:
  var f:=i/24.0
  pen.draw_rect(Rect2(-500,-900+i*59.0,1540,60),Color("0c0618").lerp(Color("4a1260"),smoothstep(.45,1,f)))
 pen.draw_rect(Rect2(-500,505,1540,1400),Color("10061e"))
 glow(Vector2(270,505),Vector2(420,150),Color(1,.24,.66,.5))
 for i in 20:
  var k:=fmod(i+clock*.35,20.0)/20.0
  var y:=505+pow(k,2.3)*560
  pen.draw_line(Vector2(-500,y),Vector2(1040,y),Color(1,.36,.86,.10+.45*k),1.3)
 for i in range(-22,23): pen.draw_line(Vector2(270+i*15,505),Vector2(270+i*170,1070),Color(1,.36,.86,.26),1.3)
 var inserted:=coin_at>=0
 var left:=clampi(ceili(COUNT-(coin_at if inserted else t))-1,0,9)
 digit(str(left),[Vector2(138,182),Vector2(76,132)][hero],.45 if inserted else .75+.25*pow(1-beat,2),[1.0,.68][hero]*(1.0 if inserted else 1+.10*pow(1-beat,6)))
 glow(Vector2(270,512),Vector2(260,44),Color(0,0,0,.75))

func scene_front(t:float):
 var inserted:=coin_at>=0
 # Her breath hangs in the cold neon air, one puff for each time she lets go.
 for k in 2 if hero==0 else 0:
  var p:=fmod(clock*BREATHS/12.5+.35+k,2.0)
  if p<1: glow(Vector2(250-46*p,262+8*p),Vector2(14+30*p,10+22*p),Color(.92,.92,1,.55*(1-p)*smoothstep(0,.12,p)))
 for i in 26:
  var p:=fmod(i*.618+clock*(.10+.05*(i%3)),1.0)
  pen.draw_rect(Rect2(fmod(i*97.0,540)+16*sin(clock+i),560-p*430,2.6,2.6),Color(1,.6+.12*(i%3),.3,.8*(1-p)))
 var since:=t-coin_at if inserted else -1.0
 if since<DROP: draw_coin(clampf(since/DROP,0,1))
 draw_button(since)

# Barlow Black Italic advances at 300 px, verified in tests/arcade.gd.
# Shaping a single digit at logical size can allocate an extra 4 MiB atlas
# alongside the scaled viewport glyphs. Draw the same glyph directly.
const DIGIT_WIDTHS:=[134,88,135,132,154,134,134,127,131,133]

func digit(n:String,at:Vector2,bright:float,grow:float):
 var size:=300
 var wide:=float(DIGIT_WIDTHS[int(n)])
 var server:=TextServerManager.get_primary_interface()
 var rid:RID=TYPE.get_rids()[0]
 var glyph:=server.font_get_glyph_index(rid,size,n.unicode_at(0),0)
 var canvas:=pen.get_canvas_item()
 pen.draw_set_transform_matrix(view*Transform2D(0,Vector2.ONE*grow,0,at))
 for ring in [[44,Color(1,.05,.2,.10)],[30,Color(1,.08,.24,.18)],[18,Color(1,.15,.3,.85)],[8,Color("ffd0d8")]]:
  server.font_draw_glyph_outline(rid,canvas,size,ring[0],Vector2(-wide*.5,100),glyph,Color(ring[1],ring[1].a*bright))
 server.font_draw_glyph(rid,canvas,size,Vector2(-wide*.5,100),glyph,Color("1c0826"))
 pen.draw_set_transform_matrix(view)

func draw_coin(go:float): spin_coin(COIN+Vector2(0,go*go*150),74*(1-.62*go),go)

func spin_coin(at:Vector2,r:float,go:float):
 var k0:=r/74.0
 at.y+=sin(clock*2.6)*7*(1-go)*k0
 var wink:=.5+.5*sin(clock*6)
 glow(at,Vector2.ONE*(150+16*wink)*k0,Color(1,.45,.85,.55))
 glow(at,Vector2.ONE*108*k0,Color(1,.86,.42,.75))
 for i in 12:
  var way:=Vector2.from_angle(i*TAU/12+clock*.25)
  var fan:=way.orthogonal()
  var ray:=(r+58*(1-go)*k0)
  if ray>r+9: pen.draw_colored_polygon(PackedVector2Array([at+way*(r+8)-fan*4*k0,at+way*(r+8)+fan*4*k0,at+way*ray+fan*13*k0,at+way*ray-fan*13*k0]),Color(1,.88,.55,.16+.10*wink))
 var turn_to:=clock*2.7+go*go*9
 var wide:=maxf(.05,absf(cos(turn_to)))
 var edge:=sin(turn_to)*r*.16*(-1 if cos(turn_to)>0 else 1)
 for k in range(8,-1,-1):
  pen.draw_set_transform_matrix(view*Transform2D(0,Vector2(wide,1),0,at+Vector2(edge*k/8.0,0)))
  if k>0: pen.draw_circle(Vector2.ZERO,r*.99,Color("7a4300") if k==8 else Color("d18a14"),true,-1,true)
  else: pen.draw_texture_rect_region(PIECES,Rect2(-r,-r,r*2,r*2),Rect2(0,302,208,208))
 pen.draw_set_transform_matrix(view)

func draw_button(since:float):
 var lit:=since>=DROP
 var flash:=exp(-(since-DROP)*5) if lit else 0.0
 var pulse:=.5+.5*sin((since-DROP)*7) if lit else 0.0
 var middle:=Vector2(270,806)
 if lit: glow(middle,Vector2(230,150)*(1+.10*pulse),Color(.3,1,.28,.55+.3*pulse))
 else: glow(middle+Vector2(0,44),Vector2(160,60),Color(0,0,0,.6))
 var size:=.86+.015*pulse+.07*flash
 var part:=2 if press_at>=0 else 1 if lit else 0
 pen.draw_texture_rect_region(PIECES,Rect2(middle-Vector2(170.5,150)*size,Vector2(341,300)*size),Rect2(part*341,0,341,300))
 if flash>.02:
  for k in 22:
   var spot:=middle+Vector2.from_angle(k*2.4)*(60+230*(1-flash)*(.6+.2*(k%3)))*Vector2(1,.6)
   pen.draw_rect(Rect2(spot,Vector2(6,6)),Color(Color("fff096") if k%2 else Color("96ff8c"),flash))
 text(Vector2(270,914),"START",34,Color("eaffde") if lit else Color(.75,.75,.85,.5))
