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
const COIN_TURN:=preload("res://assets/arcade/coin-turn.png")
const STAGES:=preload("res://assets/arcade/stages.jpg")
const KNOB:=preload("res://assets/arcade/knob.png")
const PIECES:=preload("res://assets/arcade/pieces.png")
const BUTTONS:=preload("res://assets/arcade/button.png")
const CABINET:=preload("res://assets/arcade/cabinet.png")
# Filmed clips of her on the ground: out of breath, back on her feet, sulking.
enum Act { PANT, RISE, SULK }
const REELS:=[["vega_pant","vega_rise","vega_sulk"],["nyx_pant","nyx_rise","nyx_sulk"]]
const WIDE:=500.0
# Where the picture sits, then where the rise clip begins inside its own frame.
const STAND:=[[Vector2(0,107),Vector2(.171,.298)],[Vector2(0,90),Vector2(.115,.277)]]
const RISE_SIZE:=.72 # she is drawn smaller there, to leave room to stand up
const RISE_TIME:=3.05
const FIST_AT:=1.75
const SULK_TIME:=4.3
const CROSSED_AT:=1.75
const THUD_AT:=.62
# Where each kneels on the neon floor: middle, sole and width of the picture.
const TYPE:=preload("res://assets/barlow/BarlowCondensed-BlackItalic.ttf")
const ORDER:=" ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789?!.-^v:+><"
enum Show { OFF, CONTINUE, BOARD, DIVE, MENU }
const COUNT:=11.4 # the announcer asks first, then counts from nine
const DROP:=.42 # the coin on its way into the slot
const PULL:=1.25 # seconds to step back from the glass
const PLUNGE:=.95
# The glass on the cabinet picture, and how large the picture hangs.
const GLASS:=Rect2(304,204,416,548)
const HANG:=.94
const START:=Rect2(120,690,300,250)
# On the cabinet the coin hovers over the panel and drops into the slot below.
const PANEL_COIN:=Vector2(673,862) # these are places on the cabinet
const SLOT:=Vector2(497,1013)
const WINDOW:=Vector2(521,1013) # the little lamp beside the slot
# The coin's way into the machine: it flies over, aims, and is pushed in.
const FLIES:=.42
const AIMS:=.52
const GONE:=.82
const SLIDE:=.92 # and the machine has counted it
const SLOT_TALL:=39.0
const COIN:=Vector2(270,622)
const BUTTON:=Vector2(512,858)
const ABOVE:=694.0 # how much of the cabinet's picture lies above the hood
const TALL_ART:=2412.0
func on_cabinet(at:Vector2)->Vector2: return place()+at*zoom()
func on_button(at:Vector2)->bool: return ((at-on_cabinet(BUTTON))*Vector2(.62,1)).length()<62*zoom()/HANG
func on_coin(at:Vector2)->bool: return at.distance_to(on_cabinet(PANEL_COIN))<76*maxf(.8,zoom()/HANG)

var show:int=Show.OFF
var page:=Control.new() # behind her
var body:=Control.new() # Vega herself, bent by her breath
var front:=Control.new() # everything before her
var pen:Control=page
var cut_out:=ShaderMaterial.new()
var reels:Array[VideoStreamPlayer]=[]
var idles:Array[VideoStreamPlayer]=[]
var idol:=Control.new()
var act:=Act.PANT
var act_at:=0.0 # when it began, on the screen's own clock
var cued:=0 # sounds of the act already played
var table:Scores
var clock:=0.0
var age:=0.0 # since this screen came up
var coin_at:=-1.0
var rang:=false # the coin has hit the metal
var press_at:=-1.0
var pushed_at:=-10.0 # on the clock that never stands still
var hero:=0
var score:=0
var won:=false
var row:=-1
var typing:=false
var typed:=PackedInt32Array([0,0,0])
var sound:Callable=func(_n,_v:=0.0,_p:=1.0): pass
var beeped:=11
const ABC:="ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"

# What is on the monitor is drawn flat in here and bent by the glass.
var tube:=SubViewport.new()
var inside:=Control.new()
var labels:=Control.new()
var label_state:=Vector3i(-1,-1,-1)
var glass:=Control.new()
var faint:=SubViewport.new() # the same picture, small and soft: its light
var lamp:=Control.new()
var case:=Control.new() # the machine around it, lit by the screen
var wood:=ShaderMaterial.new()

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
 cut_out.shader=preload("res://src/reel.gdshader")
 body.material=cut_out
 for i in 3:
  var reel:=VideoStreamPlayer.new()
  reel.loop=i==0
  reel.modulate=Color(1,1,1,0)
  reel.mouse_filter=Control.MOUSE_FILTER_IGNORE
  reels.append(reel)
  add_child(reel)
 tube.size=Vector2i(832,1096)
 tube.size_2d_override=Vector2i(416,548)
 tube.size_2d_override_stretch=true
 tube.disable_3d=true
 tube.render_target_update_mode=SubViewport.UPDATE_DISABLED
 tube.add_child(inside)
 labels.mouse_filter=Control.MOUSE_FILTER_IGNORE
 labels.draw.connect(paint_labels)
 # Whoever is chosen is alive: a filmed loop, cut out, over the painted stage.
 idol.material=cut_out
 idol.draw.connect(paint_idol)
 tube.add_child(idol)
 for i in 2:
  var living:=VideoStreamPlayer.new()
  living.loop=true
  living.modulate=Color(1,1,1,0)
  living.mouse_filter=Control.MOUSE_FILTER_IGNORE
  idles.append(living)
  add_child(living)
 tube.add_child(labels)
 add_child(tube)
 faint.size=Vector2i(24,32)
 faint.disable_3d=true
 faint.render_target_update_mode=SubViewport.UPDATE_DISABLED
 var soften:=ShaderMaterial.new()
 soften.shader=preload("res://src/soften.gdshader")
 lamp.material=soften
 lamp.draw.connect(func(): lamp.draw_texture_rect(tube.get_texture(),Rect2(0,0,24,32),false))
 faint.add_child(lamp)
 add_child(faint)
 inside.draw.connect(paint_glass)
 var bent:=ShaderMaterial.new()
 bent.shader=preload("res://src/glass.gdshader")
 glass.material=bent
 glass.draw.connect(show_glass)
 wood.shader=preload("res://src/cabinet.gdshader")
 wood.set_shader_parameter("pane",Vector4(GLASS.position.x/1024,(GLASS.position.y+ABOVE)/TALL_ART,GLASS.size.x/1024,GLASS.size.y/TALL_ART))
 case.material=wood
 case.draw.connect(show_case)
 for part in [page,body,glass,case,front]:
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
 beeped=11
 row=-1
 typing=false
 visible=true
 if victory: board()
 else:
  for i in 3: reels[i].stream=load("res://assets/arcade/%s.ogv"%REELS[who][i])
  turn(Show.CONTINUE)
  perform(Act.PANT)

func perform(which:int):
 act=which as Act
 act_at=age
 cued=0
 reels[which].play()

func cue(n:int,at:float,name:String,volume:=0.0,pitch:=1.0):
 if cued==n and age-act_at>=at:
  cued+=1
  sound.call(name,volume,pitch)

# The cabinet waiting for a player. Art and high scores take turns on it.
const TITLES:=preload("res://assets/vega-menu.png")
const TITLES_NYX:=preload("res://assets/nyx-menu.png")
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
 spot=0
 if typing:
  for i in 3: typed[i]=ABC.find(table.initials[i])
 turn(Show.BOARD)
 sound.call("zoom_out",-4)

func close():
 show=Show.OFF
 for reel in reels+idles: reel.stop()
 say_at=-1
 tube.render_target_update_mode=SubViewport.UPDATE_DISABLED
 faint.render_target_update_mode=SubViewport.UPDATE_DISABLED
 held=false
 hide()

func redraw():
 for part in [page,body,glass,case,front]: part.queue_redraw()
 var lit:=show in [Show.BOARD,Show.MENU,Show.DIVE] and visible
 tube.render_target_update_mode=SubViewport.UPDATE_ALWAYS if lit else SubViewport.UPDATE_DISABLED
 faint.render_target_update_mode=tube.render_target_update_mode
 if lit:
  # Keep lettering above the animated tube without rebuilding it each frame.
  var state:=Vector3i.ZERO
  if showing_title():
   state=Vector3i(2,hero,level+3*name_beat()) if picking else Vector3i(1,int(fmod(clock,1.0)<.62),0)
  if state!=label_state:
   label_state=state
   labels.queue_redraw()
  inside.queue_redraw()
  idol.queue_redraw()
  lamp.queue_redraw()

func busy()->bool: return show!=Show.OFF

func _process(dt):
 if show==Show.OFF: return
 clock+=dt
 age+=dt
 if show!=Show.CONTINUE: spring(dt)
 match show:
  Show.CONTINUE:
   play_continue()
  Show.BOARD,Show.MENU:
   if coin_at>=0 and not rang and clock-coin_at>=AIMS:
    rang=true
    sound.call("coin",2)
   if show==Show.MENU and not picking and paid():
    picking=true
    came_at=clock
    greet(.45)
   if say_at>=0 and clock>=say_at:
    say_at=-1
    hush.call()
    sound.call(NAMES[hero]+"_pick",2)
   if press_at>=0 and age-press_at>.30:
    to_menu=show==Show.MENU and attract()
    turn(Show.DIVE)
    sound.call("zoom_in",-3)
    again.emit()
  Show.DIVE:
   if age>=PLUNGE: close()
 redraw()

# She waits while the announcer counts. A coin and the button bring her back
# to her feet; nobody pays, and she sulks.
const NAMES:=["vega","nyx"]
# The old clip covers startup of the next one. Stop its looping decoder
# on the same tick that paint_body switches to the new texture.
func covering_start()->bool:
 return act!=Act.PANT and show==Show.CONTINUE and age-act_at<.12

func play_continue():
 if act!=Act.PANT and not covering_start() and reels[Act.PANT].is_playing():
  reels[Act.PANT].stop()
 match act:
  Act.PANT:
   if beeped==11 and age>.25:
    beeped=10
    sound.call("a_continue",1)
   var left:=number()
   if coin_at<0 and left<beeped and age>1.4 and age<COUNT and beeped<=10:
    beeped=left
    sound.call("a_%d"%left,1)
    sound.call("tick",-9,1.0+.035*(9-left))
   if press_at>=0 and age-press_at>.2: perform(Act.RISE)
   elif coin_at<0 and age>=COUNT:
    sound.call("a_over",1)
    perform(Act.SULK)
  Act.RISE:
   cue(0,FIST_AT,NAMES[hero]+"_back",2)
   if age-act_at>RISE_TIME:
    close()
    again.emit()
  Act.SULK:
   cue(0,THUD_AT,"stomp",-4,1.3)
   cue(1,CROSSED_AT,NAMES[hero]+"_nofair",2)
   if age-act_at>SULK_TIME: board()
var held_at:=9 # what the clock showed when the coin went in
func number()->int: return clampi(ceili(COUNT-age)-1,0,9)

# Every tap and key while one of these screens is up. The dive lets play begin.
func handle(e:InputEvent)->bool:
 if show==Show.OFF or show==Show.DIVE: return false
 var at:=Vector2(-1,-1)
 if (e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT) and e.pressed: at=e.position
 var go:bool=e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER,KEY_SPACE]
 if show!=Show.CONTINUE and stick(e): return true
 # Whoever is in a hurry taps once more and the coin is in.
 if show!=Show.CONTINUE and coin_at>=0 and not paid() and (go or at.x>=0):
  coin_at=clock-SLIDE-.001
  if not rang: sound.call("coin",2)
  rang=true
  return true
 if show==Show.CONTINUE: tap_continue(at,go)
 elif show==Show.MENU: tap_menu(at,go,e)
 else: tap_board(at,go,e)
 return true

func tap_continue(at:Vector2,go:bool):
 # Whoever has seen it can tap it away.
 var tapped:=go or at.x>=0
 if act!=Act.RISE and press_at<0 and tap_chips(at): return
 if act!=Act.PANT:
  if tapped and age-act_at>.8:
   if act==Act.SULK: board()
   else:
    close()
    again.emit()
  return
 if age<.35 or press_at>=0: return
 if coin_at<0:
  if go or at.distance_to(COIN)<118:
   held_at=number()
   coin_at=age
   sound.call("coin",2)
  elif START.has_point(at): knock()
 elif age-coin_at>DROP and (go or START.has_point(at)): press()

# No coin, no game. Returns true once the machine has its credit.
func paid()->bool: return coin_at>=0 and clock-coin_at>SLIDE
func insert():
 if coin_at>=0: return
 coin_at=clock
 rang=false
 sound.call("tick",-6,1.5)

# Without a coin it only goes down and comes back.
func knock():
 pushed_at=clock
 sound.call("ui_back",-4,.8)

func press():
 press_at=age
 pushed_at=clock
 sound.call("slap",2)
 slapped.emit()

# The buttons on the screen: back to the menu, a comment, another difficulty.
func edge()->float: return -Tall.lift()
func menu_chip()->Rect2: return Rect2(8,712,112,46) if show==Show.CONTINUE else Rect2(10,10+edge(),122,44)
func note_chip()->Rect2: return Rect2(8,768,112,46) if show==Show.CONTINUE else Rect2(396,10+edge(),134,44)
func hard_chip(i:int)->Rect2: return Rect2(424,712+i*56,108,46) if show==Show.CONTINUE else Rect2(86+i*126,66+edge(),116,40)
func tap_chips(at:Vector2)->bool:
 if at.x<0: return false
 if note_chip().grow(5).has_point(at):
  sound.call("ui_move",-3)
  comment.emit()
  return true
 if show==Show.MENU: return false
 if menu_chip().grow(5).has_point(at):
  sound.call("ui_back",-2)
  close()
  leave.emit()
  return true
 for i in 3:
  if hard_chip(i).grow(4).has_point(at):
   if i!=level: harden(i)
   return true
 return false
func draw_chips():
 chip(note_chip(),"COMMENT")
 if show==Show.MENU: return
 chip(menu_chip(),"MENU")
 for i in 3:
  var hue:Color=[Color("7ee6a1"),Color("ffc64a"),Color("ff5a5a")][i]
  var r:=hard_chip(i)
  pen.draw_rect(r,Color(.03,.02,.08,.82))
  if i==level: pen.draw_rect(r,Color(hue,.34))
  pen.draw_rect(r,hue if i==level else Color(hue,.5),false,3 if i==level else 2)
  label(r,["EASY","MEDIUM","HARD"][i],Color.WHITE if i==level else Color(hue,.8))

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
   elif e.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]: key_lean({KEY_LEFT:Vector2i.LEFT,KEY_RIGHT:Vector2i.RIGHT,KEY_UP:Vector2i.UP,KEY_DOWN:Vector2i.DOWN}[e.keycode])
   return
  if at.x<0: return
  var on_glass:=on_tube(at)
  for i in 3:
   for way in [-1,1]:
    if arrow(i,way).grow(8).has_point(on_glass):
     spot=i
     turn_letter(way)
     return
  if on_button(at) or done_box().grow(8).has_point(on_glass): enter()
  return
 if tap_chips(at): return
 if coin_at<0 and (go or on_coin(at) or Rect2(90,600,360,110).has_point(at)): insert()
 elif go or on_button(at) or Rect2(90,600,360,110).has_point(at):
  if paid(): press()
  elif coin_at<0: sound.call("ui_back",-4,.8)

# Boxes on the glass, in the monitor's own layout.
func level_box(i:int)->Rect2: return Rect2(38+i*116,486,108,34)
var picking:=false # the coin is in, she chooses
var came_at:=-9.0
func tap_menu(at:Vector2,go:bool,e:InputEvent):
 if press_at>=0 or age<.3: return
 if tap_chips(at): return
 if e is InputEventKey and e.pressed and not e.echo:
  match e.keycode:
   KEY_LEFT,KEY_A: key_lean(Vector2i.LEFT)
   KEY_RIGHT,KEY_D: key_lean(Vector2i.RIGHT)
   KEY_UP,KEY_W: key_lean(Vector2i.UP)
   KEY_DOWN,KEY_S: key_lean(Vector2i.DOWN)
   KEY_TAB:
    if picking: swap()
   KEY_1,KEY_2,KEY_3:
    if picking: harden(e.keycode-KEY_1)
 if coin_at<0:
  # Any tap on the glass or the coin pays. The dead button only knocks.
  if go or on_coin(at) or at.x>=0 and Rect2(place()+GLASS.position*zoom(),GLASS.size*zoom()).has_point(at): insert()
  elif on_button(at): knock()
  return
 if not picking: return
 if go or on_button(at):
  press()
  return
 if at.x<0: return
 var on_glass:=on_tube(at)
 for i in 3:
  if level_box(i).grow(5).has_point(on_glass):
   harden(i)
   return
 for i in ROSTER:
  if slot_box(i).grow(4).has_point(on_glass):
   if i<2 and i!=hero: swap()
   elif i==hero and clock-chosen_at>.8: greet()
   elif i>1: sound.call("ui_back",-4,.8)
   return
 # A tap on the big picture shows the other one.
 if hero_box().has_point(on_glass): swap()

# --- the stick ---------------------------------------------------------------
# Take the ball, pull it any way. It steps once, repeats while held over, and
# springs back when let go.
const STICK:=Vector2(361,861)
var held:=false
var pull_from:=Vector2.ZERO
var lean:=Vector2.ZERO # where the stick is, -1 to 1
var lean_to:=Vector2.ZERO
var lean_speed:=Vector2.ZERO
var stepped:=Vector2i.ZERO
var step_at:=0.0
func stick_home()->Vector2: return place()+(STICK-Vector2(0,40))*zoom()

func stick(e:InputEvent)->bool:
 if (e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT):
  if e.pressed and e.position.distance_to(stick_home())<66*zoom()/HANG:
   held=true
   pull_from=e.position
   sound.call("ui_move",-8,.7)
   return true
  if not e.pressed and held:
   held=false
   lean_to=Vector2.ZERO
   sound.call("ui_move",-10,.6)
   return true
 elif held and (e is InputEventScreenDrag or e is InputEventMouseMotion):
  lean_to=((e.position-pull_from)/34.0).limit_length(1)
  return true
 return false

func spring(dt:float):
 # Quick to the hand, with a little wobble on the way home.
 if held:
  lean=lean.lerp(lean_to,1-exp(-dt*30))
  lean_speed=Vector2.ZERO
 else:
  lean_speed+=((lean_to-lean)*420-lean_speed*15)*minf(dt,.03)
  lean+=lean_speed*minf(dt,.03)
  if step_at>0 and clock-step_at>.12 and lean_to!=Vector2.ZERO: lean_to=Vector2.ZERO
 var way:=Vector2i.ZERO
 if held and lean_to.length()>.55: way=Vector2i(int(signf(lean_to.x)),0) if absf(lean_to.x)>absf(lean_to.y) else Vector2i(0,int(signf(lean_to.y)))
 if way==Vector2i.ZERO: stepped=way
 elif way!=stepped or clock-step_at>.42:
  stepped=way
  nudge(way)

func key_lean(way:Vector2i):
 lean_to=Vector2(way)
 nudge(way)

func nudge(way:Vector2i):
 step_at=clock
 if show==Show.BOARD and typing and age>PULL*.8:
  # Across picks the letter, up and down turn it.
  if way.x!=0:
   spot=posmod(spot+way.x,3)
   sound.call("ui_move",-5,.9)
  else: turn_letter(way.y)
  return
 if show!=Show.MENU or press_at>=0: return
 if not picking:
  sound.call("ui_back",-6,.8)
  return
 var across:=way.x!=0
 # The list of faces runs down the glass, the levels run across.
 if not across:
  if (way.x+way.y>0)==(hero==0): swap()
  else: sound.call("ui_back",-6,.8)
 else:
  var next:=clampi(level+way.x+way.y,0,2)
  if next!=level: harden(next)
  else: sound.call("ui_back",-6,.8)

# The colour the room gets from what is on the screen now.
func screen_tint()->Color:
 if show==Show.MENU and picking: return TINTS[hero].lerp(Color.WHITE,.35)
 if show==Show.MENU and attract(): return [Color(1,.72,.42),Color(.72,.62,1),Color(.50,.88,1),Color(.80,.55,1),Color(1,.55,.85)][int(clock/ATTRACT)%5]
 return Color(.72,.66,1)

func draw_stick():
 var k:=zoom()
 var foot:=place()+STICK*k
 var ball:=foot+(Vector2(-1,-55)+Vector2(lean.x*27,lean.y*15))*k
 var size:=k*24.5*(1+.07*lean.y)
 # The screen is behind it, so its shadow falls toward us.
 for s in 5: glow(foot+Vector2(lean.x*(6+7*s),10+11*s)*k,Vector2(20+3*s,11)*k,Color(0,0,0,.34-.05*s))
 var side:=(ball-foot).normalized().orthogonal()*7*k
 for s in 6:
  var a:=lerpf(-1,1,s/6.0)
  var b:=lerpf(-1,1,(s+1)/6.0)
  var tone:Color=[Color("3a3842"),Color("6d6a78"),Color("a5a2b0"),Color("6d6a78"),Color("45434e"),Color("2b2a32")][s].lerp(screen_tint(),.16)
  pen.draw_colored_polygon(PackedVector2Array([foot+side*a,foot+side*b,ball+side*b*.9,ball+side*a*.9]),tone)
 # While there is a choice to make, it asks for a hand.
 if picking and not held and press_at<0: glow(ball,Vector2.ONE*(46+10*sin(clock*4))*k,Color(.55,.85,1,.22+.10*sin(clock*4)))
 pen.draw_texture_rect_region(KNOB,Rect2(ball-Vector2.ONE*size,Vector2.ONE*size*2),Rect2(0,0,160,160))
 pen.draw_texture_rect_region(KNOB,Rect2(ball-Vector2.ONE*size,Vector2.ONE*size*2),Rect2(160,0,160,160),screen_tint())

func harden(value:int):
 level=value
 sound.call("ui_pick",-3,.9+.12*value)
 leveled.emit(value)
# Chosen: the name flashes, the machine rings, she says her line.
var hush:Callable=func(): pass
var say_at:=-1.0
func greet(wait:=0.0):
 chosen_at=clock+wait
 say_at=clock+wait+.22
 sound.call("slap",-5,1.25)
 sound.call("ui_pick",0)
 for i in 2:
  if i!=hero: idles[i].stop()
  elif not idles[i].is_playing():
   if idles[i].stream==null: idles[i].stream=load("res://assets/arcade/%s_idle.ogv"%NAMES[i])
   idles[i].play()
# 0 at rest, else which of the flashes it is.
func name_beat()->int:
 var since:=clock-chosen_at
 return int(since/.07)+1 if since>=0 and since<.84 else 0
func swap():
 hero=1-hero
 greet()

# Three letters in the middle of the glass, in the glass's own measure.
func arrow(i:int,way:int)->Rect2: return Rect2(46+i*114,178 if way<0 else 366,96,68)
func done_box()->Rect2: return Rect2(128,456,160,54)
var spot:=0 # the letter the stick is on

func turn_letter(way:int):
 typed[spot]=posmod(typed[spot]-way,ABC.length())
 sound.call("ui_move",-3,1.0+.04*typed[spot]/12.0)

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
 if far>1: return Vector2(270,lerpf(450,480,far-1))-GLASS.get_center().lerp(Vector2(512,378),far-1)*zoom()
 return Vector2(270,480).lerp(Vector2(270,450),far)-GLASS.get_center()*zoom()
const Tall:=preload("res://src/tall.gd")
# far: 0 with the nose on the glass, 1 at the controls, 2 back far enough to
# see the whole machine under its sign.
func zoom()->float:
 if far>1: return lerpf(HANG,whole(),far-1)
 return lerpf((1010.0+2*Tall.spare)/GLASS.size.y,HANG,far)
func whole()->float: return minf(.80,(960+2*Tall.spare)/1570.0)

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
   far=2.0 if from_afar else 2-2*pow(1-clampf(age/(PULL*1.3),0,1),3)
   # The coin is in: over to the controls.
   if picking: far=minf(far,lerpf(2,1,smoothstep(0,.85,clock-came_at)))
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
 pen.draw_set_transform_matrix(view)
 var picture:=reels[act].get_video_texture()
 var from:Vector2=STAND[hero][0]
 var since:=age-act_at if show==Show.CONTINUE else 9.0
 # The next clip takes a moment to start: until then the last one stays.
 if covering_start(): picture=reels[Act.PANT].get_video_texture()
 elif act==Act.RISE:
  var wide:=WIDE/RISE_SIZE
  from-=STAND[hero][1]*wide
  # The camera steps back so her fist stays on the screen.
  var back:=lerpf(1,minf(1,(556+Tall.spare)/648),smoothstep(.5,1.5,since))
  var feet:=Vector2(270,572)
  if picture: pen.draw_texture_rect(picture,Rect2(feet+(from-feet)*back,Vector2.ONE*wide*back),false)
  return
 if picture: pen.draw_texture_rect(picture,Rect2(from,Vector2.ONE*WIDE),false)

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
 draw_cabinet()

func showing_title()->bool:
 return show==Show.MENU and attract() or show==Show.DIVE and to_menu

func paint_glass():
 pen=inside
 pen.draw_rect(Rect2(-20,-20,460,590),dark(1))
 var keep:=view
 view=Transform2D.IDENTITY
 if showing_title(): draw_title(1)
 else: draw_scores(1)
 view=keep

func show_case():
 if show==Show.CONTINUE: return
 wood.set_shader_parameter("tube",faint.get_texture())
 wood.set_shader_parameter("power",0.0 if shrinking else 1-.7*clear)
 wood.set_shader_parameter("clock",clock)
 case.draw_texture_rect(CABINET,Rect2(place()-Vector2(0,ABOVE)*zoom(),Vector2(1024,TALL_ART)*zoom()),false)

func show_glass():
 if show==Show.CONTINUE or shrinking or clear>=1: return
 glass.draw_texture_rect(tube.get_texture(),Rect2(place()+GLASS.position*zoom(),GLASS.size*zoom()),false,Color(1,1,1,1-clear))

# From a place on the screen to the same place in the bent picture.
func on_tube(at:Vector2)->Vector2:
 var p:=((at-place())/zoom()-GLASS.position)/GLASS.size*2-Vector2.ONE
 return (p*(Vector2.ONE+.075*Vector2(p.y*p.y,p.x*p.x))*.5+Vector2(.5,.5))*GLASS.size

func draw_cabinet():
 var size:=zoom()
 var corner:=place()
 view=Transform2D.IDENTITY
 pen.draw_set_transform_matrix(view)
 var sheet:=Rect2(corner-Vector2(0,ABOVE)*size,Vector2(1024,TALL_ART)*size)
 # The cabinet runs on past its picture, for any shape of screen.
 pen.draw_rect(Rect2(sheet.position.x-900,-1500,900,4000),Color("0b0912"))
 pen.draw_rect(Rect2(sheet.end.x,-1500,900,4000),Color("080c12"))
 pen.draw_texture_rect_region(CABINET,Rect2(sheet.position.x,sheet.position.y-900,sheet.size.x,901),Rect2(0,0,1024,3))
 pen.draw_texture_rect_region(CABINET,Rect2(sheet.position.x,sheet.end.y-1,sheet.size.x,900),Rect2(0,TALL_ART-3,1024,3))
 draw_stick()
 if show in [Show.BOARD,Show.MENU,Show.DIVE]:
  # The button on the panel begs to be hit. It is the same one at every distance,
  # also while the picture rushes into the glass.
  var near:=size/HANG
  var hit:=corner+BUTTON*size
  var beat:=.5+.5*sin(clock*6)
  # It lights up for a coin, and to confirm the letters.
  var lit:=paid() or typing or show==Show.DIVE
  if lit: glow(hit,Vector2(90,56)*near*(1+.08*beat),Color(.25,1,.25,.55+.35*beat))
  if not lit:
   for s in 4: glow(hit+Vector2(0,26+10*s)*near,Vector2(58-3*s,16)*near,Color(0,0,0,.30-.05*s))
  push_button(Rect2(hit-Vector2(58,54)*near,Vector2(116,102)*near),lit)
 if show in [Show.BOARD,Show.MENU] and far>.9:
  if not (typing or show==Show.MENU and press_at>=0): draw_chips()
  if not typing and not paid():
   # The coin floats in front of the panel, then arcs into its slot.
   if coin_at<0: spin_coin(on_cabinet(PANEL_COIN),46*size/HANG,0)
   else: feed_coin(clock-coin_at,size)
  if coin_at>=0:
   # Its lamp says thank you.
   var thanks:=(clock-coin_at-GONE)
   if thanks>0:
    var bright:=exp(-thanks*1.6)
    var lamp:=on_cabinet(WINDOW)
    # Green behind the glass, brightest in the middle, and a little of it around.
    pen.draw_rect(Rect2(lamp-Vector2(12,17.5)*size,Vector2(24,35)*size),Color(.05,.62,.20,minf(.88,bright*1.3)))
    glow(lamp,Vector2(9,14)*size,Color(.75,1,.72,.95*bright))
    glow(lamp,Vector2(30,34)*size*(.9+.3*bright),Color(.25,1,.40,.34*bright))

func chip(r:Rect2,word:String):
 pen.draw_rect(r,Color(.03,.02,.08,.82))
 pen.draw_rect(r,Color("ff5ad0"),false,2)
 label(r,word,Color("ffd2f2"))
# A word that always fits its box.
func label(r:Rect2,word:String,tint:Color):
 var size:=minf(26,(r.size.x-14)/(.80*word.length()))
 text(r.get_center()-Vector2(0,size*.54),word,size,tint)

var to_menu:=false
func solid(at:Vector2,words:String,size:float,top:Color,low:Color,side:Color): preload("res://src/knockout.gd").pixels(pen,at,words,size,top,low,side)

func dark(alpha:float)->Color: return Color(.012,.010,.030,alpha)
func draw_title(alpha:float):
 if picking:
  draw_select()
  return
 # The painting for the commander fills the tube.
 var fade:=Color(1,1,1,alpha)
 # The two heroines take turns: Vega, Nyx, Vega, Nyx, Vega.
 var turn:=int(clock/ATTRACT)%5
 var which:=turn>>1
 if turn%2==0: pen.draw_texture_rect_region(TITLES,Rect2(0,0,416,548),Rect2(14+which*557,30,529,697),fade)
 else: pen.draw_texture_rect_region(TITLES_NYX,Rect2(0,0,416,548),Rect2(which*529,0,529,697),fade)
 for i in 26: pen.draw_rect(Rect2(0,300+i*10,416,11),dark(alpha*.94*smoothstep(0,16,i)))
 pen.draw_rect(Rect2(0,fmod(clock*60,640)-60,416,46),Color(1,1,1,.035*alpha))

func paint_labels():
 if label_state.x==0: return
 pen=labels
 if label_state.x==2:
  select_labels()
  return
 var alpha:=1.0
 solid(Vector2(208,344),"BULLET",70,Color(1,1,1,alpha),Color(.72,.94,1,alpha),Color(.85,.10,.55,alpha))
 solid(Vector2(208,412),"BELLES",70,Color(1,.96,.52,alpha),Color(1,.64,.10,alpha),Color(.75,.19,.03,alpha))
 if label_state.y: text(Vector2(208,492),"INSERT COIN",36,Color("8ffcff",alpha))

# Choose your belle: the list on the left, the chosen one full size beside it.
const SELECT:=preload("res://assets/arcade/select.png")
const ROSTER:=4 # two are still to come
func slot_box(i:int)->Rect2: return Rect2(24,96+i*78,70,70)
func hero_box()->Rect2: return Rect2(104,60,290,380)
var chosen_at:=-9.0
const TINTS:=[Color("ff9a1e"),Color("a04dff")]

# One of them with her boots on the ground at feet.
func belle(who:int,feet:Vector2,tall:float,tint:=Color.WHITE,mirror:=false):
 var wide:=tall*704/900
 var from:=Rect2(who*704,0,704,900)
 if mirror: pen.draw_texture_rect_region(SELECT,Rect2(feet.x-wide*.5,feet.y+tall*.012,wide,-tall),from,tint)
 else: pen.draw_texture_rect_region(SELECT,Rect2(feet.x-wide*.5,feet.y-tall,wide,tall),from,tint)

func tile(i:int,r:Rect2):
 if i<2: pen.draw_texture_rect_region(SELECT,r,Rect2(1410,4+i*128,124,124),Color.WHITE if i==hero else Color(.42,.42,.50))
 else:
  pen.draw_rect(r,Color(.05,.04,.09,.85))
  text(r.get_center()-Vector2(0,20),"?",40,Color(.42,.38,.55))
 if i==hero:
  var beat:=.5+.5*sin(clock*6)
  pen.draw_rect(r.grow(2),Color("fff27a"),false,3)
  pen.draw_rect(r.grow(6+2*beat),Color(1,.95,.48,.35*(1-beat)),false,3)
 else: pen.draw_rect(r,Color(.62,.56,.82,.8 if i<2 else .35),false,2)

func levels():
 for i in 3:
  var r:=level_box(i)
  var hue:Color=[Color("7ee6a1"),Color("ffc64a"),Color("ff5a5a")][i]
  pen.draw_rect(r,Color(.02,.015,.05,.72))
  if i==level: pen.draw_rect(r,Color(hue,.30))
  pen.draw_rect(r,hue if i==level else Color(hue,.45),false,2)
  text(Vector2(r.get_center().x,r.position.y+7),["EASY","MEDIUM","HARD"][i],20,hue if i==level else Color(hue,.65))

func shade(from:float,to:float,most:float):
 for i in 20: pen.draw_rect(Rect2(0,lerpf(from,to,i/20.0),416,(to-from)/20+1),dark(most*smoothstep(0,20,i+1)))

func draw_select():
 var enter:=1-pow(1-clampf((clock-chosen_at)/.30,0,1),3)
 var sway:=sin(clock*.5)*5
 # She stands on her own ground, and the ground is wet.
 pen.draw_texture_rect_region(STAGES,Rect2(0,0,416,548),Rect2(hero*832+8+sway,8,816,1075))
 shade(430,548,.92)
 for i in 28: pen.draw_rect(Rect2(i*6,0,6.5,548),dark(.62*(1-smoothstep(8,28,i))))
 var feet:=Vector2(250+46*(1-enter),438)
 belle(hero,feet,366,Color(.8,.8,1,.20*enter),true)
 glow(feet-Vector2(0,4),Vector2(120,13),Color(0,0,0,.75*enter))
 if not alive(): belle(hero,feet,366,Color(1,1,1,enter))
 # A bar of light shoots across behind her name.
 var since:=clock-chosen_at
 if since>=0 and since<.5:
  var run:=since/.5
  glow(Vector2(lerpf(-60,480,run),466),Vector2(190,26),Color(TINTS[hero].lightened(.4),1-run))
  pen.draw_rect(Rect2(0,0,416,548),Color(1,1,1,.55*pow(maxf(0,1-since/.16),2)))
 for i in ROSTER: tile(i,slot_box(i))

# The film shows the same cut of her as the painting, so they swap unseen.
# Where the film starts over it keeps its last picture for a moment.
var alive_at:=-1.0
func alive()->bool:
 if idles[hero].is_playing() and idles[hero].stream_position>.06: alive_at=clock
 return clock-alive_at<.15 and clock-chosen_at>.30
func paint_idol():
 if not picking or not showing_title() or not alive(): return
 var picture:=idles[hero].get_video_texture()
 if picture: idol.draw_texture_rect(picture,Rect2(250-366*704/1800.0,438-366,366*704/900.0,366),false)

func select_labels():
 var tint:Color=TINTS[hero]
 var beat:=name_beat()
 var grown:=40.0+(26.0*pow(1-(beat-1)/12.0,2) if beat>0 else 0.0)
 if beat%2==1: solid(Vector2(250,444-(grown-40)*.5),["VEGA","NYX"][hero],grown,Color.WHITE,Color("fff27a"),tint)
 else: solid(Vector2(250,444-(grown-40)*.5),["VEGA","NYX"][hero],grown,Color.WHITE,tint.lightened(.45),tint.darkened(.45))
 for i in 14: pen.draw_rect(Rect2(0,i*6,416,6.5),dark(.80*(1-smoothstep(5,14,i))))
 text(Vector2(209,27),"CHOOSE YOUR BELLE",24,Color("3a0a52"))
 text(Vector2(208,25),"CHOOSE YOUR BELLE",24,Color("a8fdff"))
 levels()

const RAINBOW:=[Color("ff5a4a"),Color("ff8a3a"),Color("ffc23a"),Color("e8ff4a"),Color("6cff4a"),Color("4affc8"),Color("4ac8ff"),Color("6a8aff"),Color("b46aff"),Color("ff5ad8")]
func draw_scores(alpha:float):
 var fade:=Color(1,1,1,alpha)
 pen.draw_texture_rect_region(PIECES,Rect2(208-129,12,258,104),Rect2(230,310,416,168),fade)
 if typing:
  text(Vector2(208,120),"NO "+str(row+1)+"  "+str(score),32,Color("fff27a"))
  for i in 3:
   for way in [-1,1]:
    var r:=arrow(i,way)
    var here:=i==spot
    pen.draw_rect(r,Color(.35,.10,.45,.85 if here else .45))
    pen.draw_rect(r,Color("ff5ad0") if here else Color("8a4a9a"),false,3 if here else 2)
    var tip:=r.get_center()+Vector2(0,way*13)
    pen.draw_colored_polygon(PackedVector2Array([tip,tip-Vector2(20,way*25),tip-Vector2(-20,way*25)]),Color.WHITE if here else Color(.8,.72,.9))
   text(Vector2(94+i*114,258),ABC[typed[i]],92,(Color("fff27a") if fmod(clock,.7)<.5 else Color("ff9d12")) if i==spot else Color("ffb84a"))
  var d:=done_box()
  pen.draw_rect(d,Color(.10,.45,.12,.9))
  pen.draw_rect(d,Color("8aff6a"),false,2)
  text(Vector2(d.get_center().x,d.position.y+6),"OK",42,Color.WHITE)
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
 var top:=62-Tall.spare*.55
 var gone:=smoothstep(0,.5,age-act_at) if act==Act.RISE and show==Show.CONTINUE else 0.0
 if act==Act.SULK: text(Vector2(270,top+20),"GAME OVER",66,Color("ff5a78"))
 elif gone<1:
  # It swells and shrinks slowly, asking.
  var swell:=1+.07*sin(clock*3.4)
  var hue:=Color("7ff6ff").lerp(Color.WHITE,.35+.35*sin(clock*3.4))
  text(Vector2(196,top+20-24*swell),"CONTINUE?",46*swell,Color(hue,1-gone))
  digit(str(number() if coin_at<0 else held_at),Vector2(430,top+22),(.45 if coin_at>=0 else .75+.25*pow(1-beat,2))*(1-gone),.54*(1.0 if coin_at>=0 else 1+.14*pow(1-beat,6)))
 glow(Vector2(270,560),Vector2(250,30),Color(0,0,0,.8))

func scene_front(t:float):
 var inserted:=coin_at>=0
 for i in 26:
  var p:=fmod(i*.618+clock*(.10+.05*(i%3)),1.0)
  pen.draw_rect(Rect2(fmod(i*97.0,540)+16*sin(clock+i),560-p*430,2.6,2.6),Color(1,.6+.12*(i%3),.3,.8*(1-p)))
 var since:=t-coin_at if inserted else -1.0
 if act!=Act.RISE and press_at<0: draw_chips()
 if act==Act.SULK: return
 if since<DROP: draw_coin(clampf(since/DROP,0,1))
 draw_button(since)

func digit(n:String,at:Vector2,bright:float,grow:float):
 var size:=300
 var wide:=TYPE.get_string_size(n,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 pen.draw_set_transform_matrix(view*Transform2D(0,Vector2.ONE*grow,0,at))
 for ring in [[44,Color(1,.05,.2,.10)],[30,Color(1,.08,.24,.18)],[18,Color(1,.15,.3,.85)],[8,Color("ffd0d8")]]:
  pen.draw_string_outline(TYPE,Vector2(-wide*.5,100),n,HORIZONTAL_ALIGNMENT_LEFT,-1,size,ring[0],Color(ring[1],ring[1].a*bright))
 pen.draw_string(TYPE,Vector2(-wide*.5,100),n,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("1c0826"))
 pen.draw_set_transform_matrix(view)

func draw_coin(go:float): spin_coin(COIN+Vector2(0,go*go*150),74*(1-.62*go),go)

# From the panel to the slot, edge first, and in. What is inside is not drawn.
func feed_coin(since:float,size:float):
 var small:=SLOT_TALL*.5*size
 var fly:=smoothstep(0,1,clampf(since/FLIES,0,1))
 var r:=lerpf(46*size/HANG,small,fly*fly)
 # The spin runs out just as it turns its edge to the machine.
 const EDGE:=21.0 # of 64 drawings: seen from the side, a narrow oval
 var frame:=int(fposmod(EDGE+(1-fly)*(1-fly)*150,64))
 var narrow:=small*cos(EDGE/64.0*PI)
 var mouth:=on_cabinet(SLOT)
 var ready:=mouth+Vector2(narrow*1.45+4*size,0)
 var at:=on_cabinet(PANEL_COIN).lerp(ready,fly)-Vector2(0,sin(fly*PI)*70*size)
 # It taps the slot, waits a blink, and goes in with a push.
 at.x-=3*size*smoothstep(FLIES,AIMS,since)
 at.x-=narrow*2.6*pow(clampf((since-AIMS)/(GONE-AIMS),0,1),1.5)
 if since>=GONE: return
 if since<AIMS: glow(at,Vector2.ONE*r*1.75,Color(1,.76,.36,.26*(1-.5*fly)))
 var left:=at.x-r*1.02
 var hidden:=maxf(0,mouth.x-left) if since>FLIES else 0.0
 var wide:=r*2.04
 if hidden>=wide: return
 var cell:=Rect2((frame%8)*208,(frame/8)*208,208,208)
 # Its shadow lies on the steel plate.
 if since>FLIES*.8: pen.draw_circle(at+Vector2(3,5)*size,r*.75,Color(0,0,0,.28*(1-hidden/wide)),true,-1,true)
 pen.draw_texture_rect_region(COIN_TURN,Rect2(left+hidden,at.y-r*1.02,wide-hidden,wide),Rect2(cell.position.x+208*hidden/wide,cell.position.y,208*(1-hidden/wide),208))
 # A spark where gold scrapes over steel.
 if hidden>0 and since>AIMS:
  for i in 5:
   var way:=Vector2.from_angle(-1.2+i*.55+sin(since*90+i)*.3)
   pen.draw_line(mouth+way*4*size,mouth+way*(9+5*sin(since*70+i*2))*size,Color(1,.9,.55,.85),1.4*size,true)

func spin_coin(at:Vector2,r:float,go:float):
 var k0:=r/74.0
 at.y+=sin(clock*2.6)*7*(1-go)*k0
 # A gentle glow from the gold itself, slowly breathing.
 var breath:=.5+.5*sin(clock*1.9)
 glow(at,Vector2.ONE*(128+10*breath)*k0,Color(1,.76,.36,.20+.16*breath))
 # 64 drawings of the real coin for half a turn; both faces are the same.
 var turn_to:=fposmod(clock*.46+go*go*1.6,1.0)*64
 var frame:=int(turn_to)
 pen.draw_texture_rect_region(COIN_TURN,Rect2(at-Vector2.ONE*r*1.02,Vector2.ONE*r*2.04),Rect2((frame%8)*208,(frame/8)*208,208,208))

# The one green button. Pressing it only moves its cap: down at once, held for a
# moment, and back up. Its light is a matter of what is going on, not of the press.
const DOWN:=.05
const HOLD:=.13
const UP:=.14
func push_button(place:Rect2,lit:bool):
 var deep:=0.0
 var since:=clock-pushed_at
 if since>=0 and since<DOWN+HOLD+UP: deep=clampf(since/DOWN,0,1) if since<DOWN+HOLD else 1-(since-DOWN-HOLD)/UP
 pen.draw_texture_rect_region(BUTTONS,place,Rect2(roundi(deep*4)*341,300 if lit else 0,341,300))

func draw_button(since:float):
 var lit:=since>=DROP
 var flash:=exp(-(since-DROP)*5) if lit else 0.0
 var pulse:=.5+.5*sin((since-DROP)*7) if lit else 0.0
 var middle:=Vector2(270,806)
 if lit: glow(middle,Vector2(230,150)*(1+.10*pulse),Color(.3,1,.28,.55+.3*pulse))
 else: glow(middle+Vector2(0,44),Vector2(160,60),Color(0,0,0,.6))
 var size:=.86+.015*pulse+.07*flash
 push_button(Rect2(middle-Vector2(170.5,150)*size,Vector2(341,300)*size),lit)
 if flash>.02:
  for k in 22:
   var spot:=middle+Vector2.from_angle(k*2.4)*(60+230*(1-flash)*(.6+.2*(k%3)))*Vector2(1,.6)
   pen.draw_rect(Rect2(spot,Vector2(6,6)),Color(Color("fff096") if k%2 else Color("96ff8c"),flash))
 text(Vector2(270,914),"START",34,Color("eaffde") if lit else Color(.75,.75,.85,.5))
