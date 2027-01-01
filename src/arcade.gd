extends CanvasLayer

# The game lives in an arcade cabinet. When she is down you take a step back: the
# last picture shrinks into the monitor, and there the countdown runs. Tap the
# coin, see it go into the machine, slap the button, and it dives back into the
# glass. Let it run out and the high scores come up on the same monitor. Every
# button is on the monitor too; the stick and the green button work them as well.
signal again
signal leave
signal comment
signal leveled(value:int)
signal tuned(id:String)
signal slapped
const Scores=preload("res://src/scores.gd")
const LETTERS:=preload("res://assets/arcade/letters.png")
const COIN_TURN:=preload("res://assets/arcade/coin-turn.png")
const STAGES:=preload("res://assets/arcade/stages.jpg")
const KNOB:=preload("res://assets/arcade/knob.png")
const PIECES:=preload("res://assets/arcade/pieces.png")
const LOGO:=preload("res://assets/arcade/logo.png")
const BUTTONS:=preload("res://assets/arcade/button.png")
const CABINET:=preload("res://assets/arcade/cabinet.png")
# Filmed clips of her on the ground: out of breath, back on her feet, sulking.
enum Act { PANT, RISE, SULK }
const REELS:=[["vega_pant","vega_rise","vega_sulk"],["nyx_pant","nyx_rise","nyx_sulk"]]
const WIDE:=500.0
# Where her picture sits on the floor. She is one size in all three clips, so one
# runs into the next (Stephen, December 30). The sulk was filmed closer: how much
# larger she is in it, and where the others begin inside its frame. Measured from
# the first pictures: tools/art/reel_scale.py.
const STAND:=[Vector2(0,107),Vector2(0,90)]
const CLOSER:=[1.3636,1.4228]
const CLOSER_AT:=[Vector2(-.2240,-.3936),Vector2(-.1924,-.4028)]
const RISE_TIME:=3.05
const FIST_AT:=1.75
const SULK_TIME:=4.3
const CROSSED_AT:=1.75
const THUD_AT:=.62
# Where each kneels on the neon floor: middle, sole and width of the picture.
const TYPE:=preload("res://assets/barlow/BarlowCondensed-BlackItalic.ttf")
const ORDER:=" ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789?!.-^v:+><"
enum Show { OFF, CONTINUE, BOARD, DIVE, MENU }
# He says "Continue?", a flashing ten waits, and only then he counts, without hurry
# (Stephen, December 31).
const ASKS:=3.8
const EACH:=1.35
const COUNT:=ASKS+10*EACH
const BACK:=1.55 # the step back before the countdown begins
const PULL:=1.25 # seconds to step back from the glass
const PLUNGE:=.95
# The glass on the cabinet picture, and how large the picture hangs.
const GLASS:=Rect2(304,204,416,548)
const HANG:=.94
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
const BUTTON:=Vector2(512,858)
const ABOVE:=694.0 # how much of the cabinet's picture lies above the hood
const TALL_ART:=2412.0
func on_cabinet(at:Vector2)->Vector2: return place()+at*zoom()
func on_button(at:Vector2)->bool: return ((at-on_cabinet(BUTTON))*Vector2(.62,1)).length()<62*zoom()/HANG
func on_coin(at:Vector2)->bool: return at.distance_to(on_cabinet(PANEL_COIN))<76*maxf(.8,zoom()/HANG)

var show:int=Show.OFF
var page:=Control.new() # behind her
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
 bent.shader=preload("res://src/glass.gdshader")
 glass.material=bent
 glass.draw.connect(show_glass)
 wood.shader=preload("res://src/cabinet.gdshader")
 wood.set_shader_parameter("pane",Vector4(GLASS.position.x/1024,(GLASS.position.y+ABOVE)/TALL_ART,GLASS.size.x/1024,GLASS.size.y/TALL_ART))
 case.material=wood
 case.draw.connect(show_case)
 for part in [page,glass,case,front]:
  part.set_anchors_preset(Control.PRESET_FULL_RECT)
  part.mouse_filter=Control.MOUSE_FILTER_IGNORE
  add_child(part)
 page.draw.connect(paint_back)
 front.draw.connect(paint_front)
 hide()

# counts: runs that used the test menu are shown, but never enter the table.
var counts:=true
# The last picture of the game. It is what the monitor shows while you step back.
var photo:Texture2D
var bent:=ShaderMaterial.new()
func snap():
 photo=null
 if DisplayServer.get_name()=="headless" or not is_inside_tree(): return
 var image:=get_viewport().get_texture().get_image()
 if image and not image.is_empty(): photo=ImageTexture.create_from_image(image)

func open(who:int,points:int,victory:bool,ranked:=true):
 snap()
 from_floor=false
 focus=-1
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

# What the monitor shows. While it dives it keeps what was on it.
var last_shown:int=Show.MENU
func shown()->int:
 if show==Show.DIVE: return last_shown
 if photo and (show==Show.CONTINUE and age<BACK*.80 or show==Show.BOARD and not from_floor and age<PULL*.62): return Show.OFF
 return show
var from_floor:=false # the scores come up after the countdown

func attract()->bool: return picking or coin_at>=0 or focus>=0 or fmod(age,ATTRACT+SCORES_FOR)<ATTRACT

func turn(to:int):
 if to==Show.DIVE: last_shown=show
 show=to
 focus=-1
 list_open=false
 settings.up=false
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
 from_floor=show==Show.CONTINUE
 turn(Show.BOARD)
 if not from_floor: sound.call("zoom_out",-4)

func close():
 show=Show.OFF
 for reel in reels+idles: reel.stop()
 say_at=-1
 tube.render_target_update_mode=SubViewport.UPDATE_DISABLED
 faint.render_target_update_mode=SubViewport.UPDATE_DISABLED
 held=false
 hide()

func redraw():
 for part in [page,glass,case,front]: part.queue_redraw()
 var lit:=show!=Show.OFF and visible
 tube.render_target_update_mode=SubViewport.UPDATE_ALWAYS if lit else SubViewport.UPDATE_DISABLED
 faint.render_target_update_mode=tube.render_target_update_mode
 if lit:
  # Keep lettering above the animated tube without rebuilding it each frame.
  var state:=Vector3i.ZERO
  if showing_title():
   state=Vector3i(2,hero+2*go_beat(),level+3*name_beat()+100*shine()+10000*lit_focus()) if picking else Vector3i(1,int(fmod(clock,1.0)<.62),lit_focus())
  if list_open: state=Vector3i(3,leaf,place_of(playing())*2+int(tune_late.call()))
  if state!=label_state or settings.up or not showing_title() and not list_open:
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
 spring(dt)
 match show:
  Show.CONTINUE:
   ring()
   play_continue()
  Show.BOARD,Show.MENU:
   ring()
   if show==Show.MENU and not picking and paid():
    picking=true
    focus=-1
    came_at=clock
    greet(.45)
   if say_at>=0 and clock>=say_at:
    say_at=-1
    hush.call()
    sound.call(NAMES[hero]+"_pick",2)
   if press_at>=0 and age-press_at>(START if show==Show.MENU else .30):
    dive()
  Show.DIVE:
   if age>=PLUNGE: close()
 redraw()

func ring():
 if coin_at>=0 and not rang and clock-coin_at>=AIMS:
  rang=true
  sound.call("coin",2)

# Back into the glass, and the game runs again.
# The dive leads back into the fight she fell in, not into a new one.
var resumes:=false
# Off until she has her own drawn getting up (Stephen, January 1, 187: "It looks like you just reversed her following down").
static var goes_on:=true # live since January 1, his yes for both (pop-ups)
func dive():
 resumes=goes_on and show==Show.CONTINUE
 to_menu=show==Show.MENU and attract()
 turn(Show.DIVE)
 sound.call("zoom_in",-3)
 again.emit()

# She waits while the announcer counts. A coin and the button bring her back
# to her feet; nobody pays, and she sulks.
const NAMES:=["vega","nyx"]
# The old clip covers startup of the next one. Stop its looping decoder
# on the same tick that the monitor switches to the new texture.
func covering_start()->bool:
 return act!=Act.PANT and show==Show.CONTINUE and age-act_at<.12

func play_continue():
 if act!=Act.PANT and not covering_start() and reels[Act.PANT].is_playing():
  reels[Act.PANT].stop()
 match act:
  Act.PANT:
   if beeped==11 and age>BACK+.1:
    beeped=10
    sound.call("a_continue",1)
   var left:=number()
   if coin_at<0 and left<beeped and left<10 and age<BACK+COUNT and beeped<=10:
    beeped=left
    sound.call("a_%d"%left,1)
    sound.call("tick",-9,1.0+.035*(9-left))
   if press_at>=0 and age-press_at>.2: perform(Act.RISE)
   elif coin_at<0 and age>=BACK+COUNT:
    sound.call("a_over",1)
    perform(Act.SULK)
  Act.RISE:
   cue(0,FIST_AT,NAMES[hero]+"_back",2)
   if age-act_at>RISE_TIME: dive()
  Act.SULK:
   cue(0,THUD_AT,"stomp",-4,1.3)
   cue(1,CROSSED_AT,NAMES[hero]+"_nofair",2)
   if age-act_at>SULK_TIME: board()
var held_at:=9 # what the clock showed when the coin went in
func number()->int:
 var t:=age-BACK-ASKS
 return 10 if t<0 else clampi(9-int(t/EACH),0,9)

# Every tap and key while one of these screens is up. The dive lets play begin.
func handle(e:InputEvent)->bool:
 if show==Show.OFF or show==Show.DIVE: return false
 var at:=Vector2(-1,-1)
 if (e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT) and e.pressed: at=e.position
 var go:bool=e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER,KEY_SPACE]
 if stick(e): return true
 if list_open:
  tap_list(at,go,e)
  return true
 if settings.up:
  settings.handle(at,go,e)
  return true
 # Whoever is in a hurry taps once more and the coin is in.
 if coin_at>=0 and not paid() and (go or at.x>=0):
  coin_at=clock-SLIDE-.001
  if not rang: sound.call("coin",2)
  rang=true
  return true
 if show==Show.CONTINUE: tap_continue(at,go,e)
 elif show==Show.MENU: tap_menu(at,go,e)
 else: tap_board(at,go,e)
 return true

func tap_continue(at:Vector2,go:bool,e:InputEvent):
 # Whoever has seen it can tap it away.
 var tapped:=go or at.x>=0
 if act==Act.RISE:
  if tapped and age-act_at>.8: dive()
  return
 if age<BACK*.8 or press_at>=0: return
 if stick_keys(e) or tap_buttons(at,go): return
 if act==Act.SULK:
  if tapped and age-act_at>.8: board()
  return
 if coin_at<0:
  if go or on_coin(at) or on_monitor(at):
   held_at=number()
   insert()
  elif on_button(at): knock()
 elif paid() and (go or on_button(at) or on_monitor(at)): press()

func on_monitor(at:Vector2)->bool: return at.x>=0 and Rect2(place()+GLASS.position*zoom(),GLASS.size*zoom()).has_point(at)
func stick_keys(e:InputEvent)->bool:
 if not e is InputEventKey or not e.pressed or e.echo: return false
 match e.keycode:
  KEY_LEFT,KEY_A: key_lean(Vector2i.LEFT)
  KEY_RIGHT,KEY_D: key_lean(Vector2i.RIGHT)
  KEY_UP,KEY_W: key_lean(Vector2i.UP)
  KEY_DOWN,KEY_S: key_lean(Vector2i.DOWN)
  _: return false
 return true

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
 # Chosen: her name blinks and the machine plays its fanfare.
 if show==Show.MENU and picking:
  hush.call()
  sound.call("ui_start",0)
 slapped.emit()

# The buttons of the machine are on its monitor: the difficulty, back to the menu,
# a comment. A finger taps them, or the stick chooses and the green button hits.
const NAME_AT:=441.0 # the row of her name and the two buttons beside it
enum Key { EASY, MEDIUM, HARD, HOME, NOTE, TUNE, GEAR }
var settings:=preload("res://src/arcade_settings.gd").new(self)
var focus:=-1
func keys()->Array:
 match show:
  Show.CONTINUE,Show.BOARD:
   if typing or show==Show.BOARD and age<PULL*.8 or act==Act.RISE and show==Show.CONTINUE: return []
   # While the clock counts down there is no time for music.
   return [Key.EASY,Key.MEDIUM,Key.HARD,Key.HOME,Key.NOTE]+([Key.TUNE] if show==Show.BOARD else [])
  Show.MENU: return [Key.NOTE,Key.TUNE,Key.GEAR]
 return []
func key_box(k:int)->Rect2:
 if k<Key.HOME: return Rect2(26+k*123,440,118,46)
 if show==Show.MENU:
  # Left and right of her name, equally large.
  # The gear sits above MUSIC, where Stephen drew his circle.
  if picking: return Rect2(18 if k==Key.NOTE else 290,NAME_AT,108,38) if k!=Key.GEAR else Rect2(356,390,42,40)
  return [Rect2(24,498,150,40),Rect2(182,498,150,40),Rect2(340,498,52,40)][k-Key.NOTE]
 if show==Show.BOARD: return Rect2(26+(k-Key.HOME)*123,492,118,44)
 return Rect2(26 if k==Key.HOME else 210,492,180,44)
func use(k:int):
 focus=-1
 match k:
  Key.HOME:
   sound.call("ui_back",-2)
   close()
   leave.emit()
  Key.NOTE:
   sound.call("ui_move",-3)
   comment.emit()
  Key.TUNE:
   open_songs(false)
  Key.GEAR: settings.open()
  _:
   if k!=level: harden(k)
   else: sound.call("ui_move",-5,.9)
func tap_buttons(at:Vector2,go:bool)->bool:
 if focus>=0 and focus in keys() and (go or at.x>=0 and on_button(at)):
  pushed_at=clock
  use(focus)
  return true
 if at.x<0 or not on_monitor(at): return false
 var on_glass:=on_tube(at)
 for k:int in keys():
  if key_box(k).grow(3).has_point(on_glass):
   var from:=Vector2(208,key_box(k).get_center().y) # comment and music lie left and right of the middle
   if focus>=0 and focus in keys(): from=key_box(focus).get_center()
   elif Key.EASY in keys(): from=key_box(level).get_center()
   copy(from,key_box(k).get_center())
   use(k)
   return true
 return false
# The stick walks over the buttons. Up and off the top row it lets go of them.
func choose(way:Vector2i):
 var list:=keys()
 if list.is_empty(): return
 sound.call("ui_move",-5,.9)
 if focus<0: focus=level if way.y>=0 else -1
 elif focus<Key.HOME:
  if way.x!=0: focus=posmod(focus+way.x,3)
  elif way.y>0: focus=mini(Key.HOME+focus,list[-1])
  else: focus=-1
 elif way.x!=0: focus=Key.HOME+posmod(focus-Key.HOME+way.x,list.size()-3)
 elif way.y<0: focus=focus-Key.HOME

# --- the music list ----------------------------------------------------------
# Every track of the game, for the cabinet. A tap plays it at once. The stick goes
# up and down the list, the green button is done.
const Tunes:=preload("res://src/tunes.gd")
const AT_ONCE:=7
var tune:Callable=func(): return "menu"
var tune_late:Callable=func(): return false
# The same list for the songs of the fights, opened from the settings. AUTO: every
# road and every boss has its own.
var fight_tune:Callable=func(): return ""
signal fight_tuned(id:String)
var fights:=false
func songs()->Array: return [["","AUTO",0.0,"game"]]+Tunes.game() if fights else Tunes.LIST
func playing()->String: return fight_tune.call() if fights else tune.call()
func open_songs(of_fights:bool):
 sound.call("ui_pick",-4)
 fights=of_fights
 list_open=true
 leaf=maxi(0,place_of(playing()))/AT_ONCE
var list_open:=false
var leaf:=0
func leaves()->int: return ceili(songs().size()/float(AT_ONCE))
func place_of(id:String)->int:
 var all:=songs()
 for i in all.size():
  if all[i][0]==id: return i
 return 0
func tune_box(i:int)->Rect2: return Rect2(20,64+i*56,376,50)
func foot_box(i:int)->Rect2: return [Rect2(20,470,82,54),Rect2(182,470,82,54),Rect2(280,470,116,54)][i]
func turn_leaf(way:int):
 leaf=posmod(leaf+way,leaves())
 sound.call("ui_move",-4)
func put_on(i:int):
 var all:=songs()
 i=posmod(i,all.size())
 leaf=i/AT_ONCE
 sound.call("ui_move",-6,1.1)
 if fights: fight_tuned.emit(all[i][0])
 else: tuned.emit(all[i][0])
func shut_list():
 list_open=false
 pushed_at=clock
 sound.call("ui_back",-4)
func tap_list(at:Vector2,go:bool,e:InputEvent):
 if go or at.x>=0 and on_button(at) or e is InputEventKey and e.pressed and e.keycode in [KEY_ESCAPE,KEY_BACK]: return shut_list()
 if stick_keys(e) or at.x<0 or not on_monitor(at): return
 var on_glass:=on_tube(at)
 for i in AT_ONCE:
  if leaf*AT_ONCE+i<songs().size() and tune_box(i).grow(3).has_point(on_glass):
   follow(Vector2(0,signi(leaf*AT_ONCE+i-place_of(playing()))))
   return put_on(leaf*AT_ONCE+i)
 if foot_box(0).grow(8).has_point(on_glass):
  follow(Vector2.LEFT)
  turn_leaf(-1)
 elif foot_box(1).grow(8).has_point(on_glass):
  follow(Vector2.RIGHT)
  turn_leaf(1)
 elif foot_box(2).grow(8).has_point(on_glass): shut_list()
func draw_list():
 var now:=place_of(playing())
 var all:=songs()
 pen.draw_rect(Rect2(-20,-20,460,590),Color(.030,.016,.085,1))
 for i in 40: pen.draw_rect(Rect2(0,i*14,416,1.5),Color(1,.36,.86,.05))
 text(Vector2(210,22),"FIGHT SONGS" if fights else "MUSIC",34 if not fights else 28,Color("7a1f5c"))
 text(Vector2(208,20),"FIGHT SONGS" if fights else "MUSIC",34 if not fights else 28,Color("fff27a"))
 for i in AT_ONCE:
  var k:=leaf*AT_ONCE+i
  if k>=all.size(): break
  var r:=tune_box(i)
  var mine:=k==now
  var hue:=Color("7ff6ff") if all[k][3]=="menu" else Color("ff8ad8")
  pen.draw_rect(r,Color(hue,.26 if mine else .07))
  pen.draw_rect(r,Color("fff27a") if mine else Color(hue,.38),false,3 if mine else 2)
  text(Vector2(r.position.x+16,r.position.y+13),all[k][1],25,Color.WHITE if mine else hue,0)
  if mine: text(Vector2(r.end.x-12,r.position.y+13),"..." if not fights and tune_late.call() else "ON",25,Color("fff27a"),2)
 for i in 3:
  var r:=foot_box(i)
  var hue:=Color("8aff6a") if i==2 else Color("7ff6ff")
  pen.draw_rect(r,Color(hue,.14))
  pen.draw_rect(r,hue,false,2)
  text(r.get_center()-Vector2(0,15),["<",">","OK"][i],28,Color.WHITE)
 text(Vector2(142,484),"%d-%d"%[leaf+1,leaves()],22,Color("a8fdff"))

# Which button the stick is on, and the beat of its frame, for the kept lettering.
func lit_focus()->int: return 0 if focus<0 else 2*focus+2+int(fmod(clock,.5)<.25)
func mark(r:Rect2):
 if fmod(clock,.5)<.25: pen.draw_rect(r.grow(5),Color(1,.95,.48,.45),false,3)
 pen.draw_rect(r.grow(3),Color("fff27a"),false,3)

func draw_buttons():
 for k:int in keys():
  var r:=key_box(k)
  var hue:Color=[Color("7ee6a1"),Color("ffc64a"),Color("ff5a5a"),Color("ff5ad0"),Color("ff5ad0"),Color("7ff6ff"),Color("d6ceff")][k]
  var mine:=k==level
  pen.draw_rect(r,Color(.03,.02,.08,.86))
  if mine: pen.draw_rect(r,Color(hue,.34))
  pen.draw_rect(r,hue if mine or k>=Key.HOME else Color(hue,.5),false,3 if mine else 2)
  if k==Key.GEAR:
   settings.gear(pen,r.get_center(),29,hue)
   if k==focus: mark(r)
   continue
  var word:String=["EASY","MEDIUM","HARD","MENU","COMMENT","MUSIC"][k]
  label(r,word,Color.WHITE if mine else Color("ffd2f2") if k>=Key.HOME else Color(hue,.8))
  if k==focus: mark(r)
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
     follow(Vector2(0,way))
     turn_letter(way)
     return
  if on_button(at) or done_box().grow(8).has_point(on_glass): enter()
  return
 if stick_keys(e) or tap_buttons(at,go): return
 if coin_at<0 and (go or on_coin(at) or on_monitor(at)): insert()
 elif go or on_button(at) or on_monitor(at):
  if paid(): press()
  elif coin_at<0: sound.call("ui_back",-4,.8)

# Boxes on the glass, in the monitor's own layout.
func level_box(i:int)->Rect2: return Rect2(38+i*116,486,108,34)
var picking:=false # the coin is in, she chooses
var came_at:=-9.0
func tap_menu(at:Vector2,go:bool,e:InputEvent):
 if press_at>=0 or age<.3: return
 if tap_buttons(at,go): return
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
   copy(level_box(level).get_center(),level_box(i).get_center())
   harden(i)
   return
 for i in ROSTER:
  if slot_box(i).grow(4).has_point(on_glass):
   copy(slot_box(hero).get_center(),slot_box(i).get_center())
   if i<2 and i!=hero: swap()
   elif i==hero and clock-chosen_at>.8: greet()
   elif i>1: sound.call("ui_back",-4,.8)
   return
 # A tap on the big picture shows the other one.
 if hero_box().has_point(on_glass):
  copy(slot_box(hero).get_center(),slot_box(1-hero).get_center())
  swap()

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
  if step_at>0 and clock-step_at>over_for and lean_to!=Vector2.ZERO: lean_to=Vector2.ZERO
 var way:=Vector2i.ZERO
 if held and lean_to.length()>.55: way=Vector2i(int(signf(lean_to.x)),0) if absf(lean_to.x)>absf(lean_to.y) else Vector2i(0,int(signf(lean_to.y)))
 if way==Vector2i.ZERO: stepped=way
 # One pull is one button, however long it is held. Only the long rows, letters
 # and tracks, run on under a held stick.
 elif way!=stepped or (list_open or typing or settings.up) and clock-step_at>.42:
  stepped=way
  nudge(way)

# Whatever a finger or the mouse chooses on the glass, the stick does too, as if a
# hand had moved it (Stephen, December 31). From what was chosen to what is chosen now.
const FLICK:=.17 # so long it stays over
var over_for:=.12
func copy(from:Vector2,to:Vector2):
 var off:=to-from
 follow(Vector2(signf(off.x) if absf(off.x)>30 else 0.0,signf(off.y) if absf(off.y)>30 else 0.0))
func follow(way:Vector2):
 if held or way==Vector2.ZERO: return
 lean_to=way.normalized()
 step_at=clock
 over_for=FLICK

func key_lean(way:Vector2i):
 over_for=.12
 lean_to=Vector2(way)
 nudge(way)

func nudge(way:Vector2i):
 step_at=clock
 if list_open: return turn_leaf(way.x) if way.x!=0 else put_on(place_of(playing())+way.y)
 if settings.up: return settings.nudge(way)
 if show==Show.BOARD and typing and age>PULL*.8:
  # Across picks the letter, up and down turn it.
  if way.x!=0:
   spot=posmod(spot+way.x,3)
   sound.call("ui_move",-5,.9)
  else: turn_letter(way.y)
  return
 if press_at>=0 or show==Show.DIVE or show==Show.CONTINUE and age<BACK*.8: return
 if show!=Show.MENU:
  choose(way)
  return
 walk(way)

# The stick on the title and on the select screen: always to the button that lies
# that way. Up from the buttons it lets go of them.
func walk(way:Vector2i):
 var was:=focus
 var old:=[hero,level]
 if not picking:
  if focus<0: focus=Key.NOTE if way.y>0 or way.x!=0 else -1
  elif way.x!=0: focus=clampi(focus+way.x,Key.NOTE,Key.GEAR)
  elif way.y<0: focus=-1
 elif focus<0:
  # Among the faces: down the list, and below the last one come the buttons.
  if way.x!=0: harden_to(level+way.x)
  elif way.y>0 and hero==1: focus=Key.NOTE
  elif (way.y>0)==(hero==0): swap()
 elif focus==Key.GEAR:
  if way.y>0: focus=Key.TUNE
  elif way.y<0 or way.x<0: focus=-1
 elif focus==Key.TUNE and way.y<0: focus=Key.GEAR
 elif focus>=Key.HOME:
  if way.x!=0: focus=Key.NOTE if way.x<0 else Key.TUNE
  else: focus=level if way.y>0 else -1
 elif way.x!=0:
  harden_to(level+way.x)
  focus=level
 elif way.y<0: focus=Key.TUNE if focus==Key.HARD else Key.NOTE
 if focus!=was: sound.call("ui_move",-5,.9)
 elif old==[hero,level]: sound.call("ui_back",-6,.8)
func harden_to(next:int):
 if next>=0 and next<3: harden(next)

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
 # The worn steel shaft, round by the light painted on it.
 var side:=(ball-foot).normalized().orthogonal()*7.2*k
 var cut:=PackedVector2Array([Vector2(204,158),Vector2(276,158),Vector2(276,2),Vector2(204,2)])
 for s in 4: cut[s]/=KNOB.get_size()
 pen.draw_polygon(PackedVector2Array([foot-side,foot+side,ball+side*.9,ball-side*.9]),PackedColorArray([Color.WHITE]),cut,KNOB)
 # While there is a choice to make, it asks for a hand.
 if picking and not held and press_at<0: glow(ball,Vector2.ONE*(46+10*sin(clock*4))*k,Color(.55,.85,1,.22+.10*sin(clock*4)))
 pen.draw_texture_rect_region(KNOB,Rect2(ball-Vector2.ONE*size,Vector2.ONE*size*2),Rect2(0,0,160,160))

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

# Up is toward A, down toward Z (Stephen, December 30).
func turn_letter(way:int):
 typed[spot]=posmod(typed[spot]+way,ABC.length())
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
 match show:
  Show.CONTINUE:
   # A step back from the machine, all the way. The coin is in: over to the controls.
   far=2*smoothstep(0,1,pow(clampf(age/BACK,0,1),.8))
   # Once you have seen the whole machine, or the coin is in, over to the controls.
   far=minf(far,lerpf(2,1,smoothstep(BACK+1.5,BACK+2.5,age)))
   if paid(): far=minf(far,lerpf(2,1,smoothstep(0,.85,clock-coin_at-SLIDE)))
   clear=0
  Show.BOARD:
   far=lerpf(2,1,smoothstep(0,.9,age)) if from_floor else 1-pow(1-clampf(age/PULL,0,1),3)
   clear=0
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
 view=Transform2D(0,Vector2.ONE*size,0,corner)

func paint_back():
 pen=page
 aim_view()
 pen.draw_rect(Rect2(place()+GLASS.position*zoom(),GLASS.size*zoom()).grow(6),Color(.012,.010,.030,1-clear))

func paint_front():
 pen=front
 draw_cabinet()

func showing_title()->bool:
 return show==Show.MENU and attract() or show==Show.DIVE and to_menu

# The game's last picture, exactly where it was on the screen, then growing toward
# the edges of the monitor while you step back.
func draw_photo():
 var tall:=GLASS.size.y/(1010.0+2*Tall.spare)*(960.0+2*Tall.spare)
 var wide:=tall*photo.get_width()/photo.get_height()
 var grown:=lerpf(1,minf(1.22,GLASS.size.x/wide),smoothstep(0,.8,far))
 pen.draw_texture_rect(photo,Rect2(Vector2.ZERO,GLASS.size),false,Color(.22,.20,.30))
 pen.draw_texture_rect(photo,Rect2(GLASS.size*.5-Vector2(wide,tall)*grown*.5,Vector2(wide,tall)*grown),false)
 # The channel changes: the picture collapses to a line.
 var left:=(BACK*.80 if show==Show.CONTINUE else PULL*.62)-age
 if left<.10:
  var shut:=1-clampf(left/.10,0,1)
  pen.draw_rect(Rect2(-10,-10,436,284*shut),dark(1))
  pen.draw_rect(Rect2(-10,558-284*shut,436,284*shut),dark(1))
  pen.draw_rect(Rect2(0,272,416,4),Color(1,1,1,shut))

func paint_glass():
 if show==Show.OFF: return
 pen=inside
 pen.draw_rect(Rect2(-20,-20,460,590),dark(1))
 var keep:=view
 view=Transform2D.IDENTITY
 match shown():
  Show.OFF: if photo: draw_photo()
  Show.CONTINUE: scene_back()
  _:
   if showing_title(): draw_title(1)
   else: draw_scores(1)
 # The new picture jumps up bright.
 var fresh:=age-(BACK*.80 if show==Show.CONTINUE else PULL*.62)
 if photo and fresh>=0 and fresh<.16 and show in [Show.CONTINUE,Show.BOARD] and not from_floor: pen.draw_rect(Rect2(0,0,416,548),Color(.9,.95,1,.7*pow(1-fresh/.16,2)))
 view=keep

func show_case():
 wood.set_shader_parameter("tube",faint.get_texture())
 wood.set_shader_parameter("power",smoothstep(0,.6,far)*(1-.7*clear) if show!=Show.DIVE else 1-.7*clear)
 wood.set_shader_parameter("clock",clock)
 case.draw_texture_rect(CABINET,Rect2(place()-Vector2(0,ABOVE)*zoom(),Vector2(1024,TALL_ART)*zoom()),false)

func show_glass():
 if clear>=1: return
 # With the nose on the glass there is no glass. It bends as you step away.
 var real:=smoothstep(.05,.8,far) if show!=Show.DIVE else 1.0
 bent.set_shader_parameter("bend",.075*real)
 bent.set_shader_parameter("real",real)
 bent.set_shader_parameter("clock",fposmod(clock,3800.0))
 # Whoever plays never stands quite still.
 bent.set_shader_parameter("eye",.05*sin(clock*.31)+.02*sin(clock*.83)+.16*(far-1))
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
 if show!=Show.OFF:
  # The button on the panel begs to be hit. It is the same one at every distance,
  # also while the picture rushes into the glass.
  var near:=size/HANG
  var hit:=corner+BUTTON*size
  var beat:=.5+.5*sin(clock*6)
  # It lights up for a coin, and to confirm the letters.
  var lit:=paid() or typing or show==Show.DIVE
  if lit: glow(hit,Vector2(90,56)*near*(1+.08*beat),Color(.25,1,.25,.55+.35*beat))
  push_button(Rect2(hit-Vector2(72.8,62.4)*size,Vector2(145.6,124.8)*size),lit)
 if show in [Show.BOARD,Show.MENU,Show.CONTINUE] and far>.9 and not (show==Show.CONTINUE and act!=Act.PANT):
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

# A word that always fits its box.
func label(r:Rect2,word:String,tint:Color):
 # COMMENT and MUSIC stand side by side, so they share one size of letters.
 var letters:=maxi(word.length(),7 if word=="MUSIC" else 0)
 var size:=minf(26,(r.size.x-14)/(.80*letters))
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
 for i in 26: pen.draw_rect(Rect2(0,270+i*11,416,12),dark(alpha*.94*smoothstep(0,16,i)))
 pen.draw_rect(Rect2(0,fmod(clock*60,640)-60,416,46),Color(1,1,1,.035*alpha))

func paint_labels():
 if show==Show.OFF: return
 pen=labels
 if list_open: return draw_list()
 if settings.up: return settings.draw()
 match shown():
  Show.OFF: return
  Show.CONTINUE:
   scene_words()
   return
  Show.BOARD:
   draw_buttons()
   return
 if label_state.x==0: return
 if label_state.x==2:
  select_labels()
  draw_buttons()
  return
 var alpha:=1.0
 solid(Vector2(208,312),"BULLET",70,Color(1,1,1,alpha),Color(.72,.94,1,alpha),Color(.85,.10,.55,alpha))
 solid(Vector2(208,380),"BELLES",70,Color(1,.96,.52,alpha),Color(1,.64,.10,alpha),Color(.75,.19,.03,alpha))
 if label_state.y: text(Vector2(208,456),"INSERT COIN",34,Color("8ffcff",alpha))
 draw_buttons()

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
  if i==focus: mark(r)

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
# She kneels on the monitor, out of breath. The same film as ever, on the glass now.
func paint_reel():
 var picture:=reels[act].get_video_texture()
 # The next clip takes a moment to start: until then the last one stays.
 if covering_start(): picture=reels[Act.PANT].get_video_texture()
 if picture==null: return
 var place:=reel_box(act if not covering_start() else Act.PANT,hero)
 var scene:=SCENE.translated(Vector2(0,tilt()))
 idol.draw_texture_rect(picture,Rect2(scene*place.position,place.size*SCENE.get_scale().x),false)
static func reel_box(which:int,who:int)->Rect2:
 if which!=Act.SULK: return Rect2(STAND[who],Vector2.ONE*WIDE)
 return Rect2(STAND[who]-CLOSER_AT[who]*WIDE/CLOSER[who],Vector2.ONE*WIDE/CLOSER[who])
# She gets up: the camera looks up a little, floor and all, she keeps her size.
func tilt()->float:
 if act!=Act.RISE or covering_start(): return 0
 return 62*(smoothstep(.35,1.35,age-act_at) if show==Show.CONTINUE else 1.0)
# From the old full picture to the monitor.
const SCENE:=Transform2D(Vector2(.86,0),Vector2(0,.86),Vector2(-24,-116))

func paint_idol():
 if shown()==Show.CONTINUE: return paint_reel()
 if not picking or not showing_title() or not alive(): return
 var picture:=idles[hero].get_video_texture()
 if picture: idol.draw_texture_rect(picture,Rect2(250-366*704/1800.0,438-366,366*704/900.0,366),false)

# Her name between the buttons. It flashes when she is chosen, a shine runs over it
# every few seconds, and when the game starts it blinks on and off.
const START:=.95 # seconds from the green button to the dive
const SHINE_EVERY:=2.8
const SHINE_FOR:=.62
func go_beat()->int: return int((age-press_at)/.075)+1 if press_at>=0 and picking else 0
func shine()->int:
 if press_at>=0 or name_beat()>0: return 0
 var t:=fposmod(clock-chosen_at-1.0,SHINE_EVERY)
 return int(t/SHINE_FOR*26)+1 if t<SHINE_FOR and clock-chosen_at>1.0 else 0
func draw_name():
 var word:String=["VEGA","NYX"][hero]
 var tint:Color=TINTS[hero]
 var beat:=name_beat()
 var go:=go_beat()
 if go>0 and go%2==0: return
 var grown:=36.0+(22.0*pow(1-(beat-1)/12.0,2) if beat>0 else 0.0)+(5.0 if go>0 else 0.0)
 var at:=Vector2(208,NAME_AT+19-grown*.52)
 var hot:=beat%2==1 or go>0
 # In her own colour, so the white light that runs over it is seen.
 solid(at,word,grown,Color.WHITE if hot else tint.lightened(.42),Color("fff27a") if hot else tint,tint if hot else tint.darkened(.55))
 var run:=shine()
 if run==0: return
 # A slanted band of light, in the letters' own pixels, with a softer edge.
 var step:=grown*.80
 var left:=208-word.length()*step*.5
 var small:=grown/16.0
 var mid:=lerpf(left-24,left+word.length()*step+24,(run-1)/25.0)
 glow(Vector2(mid,at.y+grown*.5),Vector2(26,24),Color(tint.lightened(.6),.55*sin(PI*run/27.0)))
 for n in word.length():
  # Skip letters outside the diagonal band. Leave one cell of slack
  # around each row and retain the exact pixel test at its edges.
  var origin:=left+n*step-grown*.10
  if origin-6*small>mid+13 or origin+21*small<mid-13: continue
  var k:=ORDER.find(word[n])
  for y in 16:
   var center:=(mid-origin)/small-(y-8)*.7
   for x in range(maxi(0,floori(center-13/small)),mini(16,ceili(center+13/small)+1)):
    var spot:=Vector2(origin+x*small,at.y+y*small)
    var off:=absf(spot.x-mid+(y-8)*small*.7)
    if off>13: continue
    pen.draw_texture_rect_region(LETTERS,Rect2(spot,Vector2.ONE*small),Rect2((k%16)*64+x*4,(k/16)*64+y*4,4,4),Color(1,1,1,1.0 if off<7 else .5))

func select_labels():
 draw_name()
 for i in 14: pen.draw_rect(Rect2(0,i*6,416,6.5),dark(.80*(1-smoothstep(5,14,i))))
 text(Vector2(209,27),"CHOOSE YOUR BELLE",24,Color("3a0a52"))
 text(Vector2(208,25),"CHOOSE YOUR BELLE",24,Color("a8fdff"))
 levels()

const RAINBOW:=[Color("ff5a4a"),Color("ff8a3a"),Color("ffc23a"),Color("e8ff4a"),Color("6cff4a"),Color("4affc8"),Color("4ac8ff"),Color("6a8aff"),Color("b46aff"),Color("ff5ad8")]
func draw_scores(alpha:float):
 var fade:=Color(1,1,1,alpha)
 # The name of the game in our pixels, in the two colours of the neon sign above.
 var wide:=348.0 if typing else 292.0
 var logo:=Rect2(208-wide*.5,24.0 if typing else 6.0,wide,wide*LOGO.get_height()/LOGO.get_width())
 var hum:=.9+.1*sin(clock*2.3)
 glow(logo.get_center()-Vector2(0,logo.size.y*.22),Vector2(wide*.42,logo.size.y*.44),Color(1,.25,.62,.20*hum*alpha))
 glow(logo.get_center()+Vector2(0,logo.size.y*.22),Vector2(wide*.48,logo.size.y*.44),Color(.20,.80,1,.20*hum*alpha))
 pen.draw_texture_rect(LOGO,logo,false,fade)
 if typing:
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
  var y:=122+i*28.6
  var shown:=clampf((age-PULL*.6-i*.06)/.12,0,1) if show==Show.BOARD and row<0 else 1.0
  var tint:Color=RAINBOW[i]
  var mine:=i==row
  if mine and fmod(clock,.5)<.25: tint=Color.WHITE
  tint.a=alpha*shown
  text(Vector2(84,y),str(i+1),27,tint,2)
  text(Vector2(106,y),table.rows[i][0],27,tint,0)
  text(Vector2(388,y),str(table.rows[i][1]),27,tint,2)
  if mine:
   text(Vector2(14,y),">",27,tint,0)
 # Her score and what to do take turns under the table.
 var yours:=row<0 and show!=Show.MENU and not won and fmod(clock,4.0)<1.5
 if yours: text(Vector2(208,410),"YOU "+str(score),28,Color("ffd2f2",alpha))
 elif fmod(clock,1.0)<.62: text(Vector2(208,410 if show!=Show.MENU else 450),"PRESS START" if paid() else "INSERT COIN",28,Color("8ffcff",alpha))

# The countdown on the monitor: a neon floor, her, and the question above her.
func scene_back():
 pen.draw_set_transform_matrix(SCENE.translated(Vector2(0,tilt())))
 for i in 24:
  var f:=i/24.0
  pen.draw_rect(Rect2(-500,-900+i*59.0,1540,60),Color("0c0618").lerp(Color("4a1260"),smoothstep(.45,1,f)))
 pen.draw_rect(Rect2(-500,505,1540,1400),Color("10061e"))
 glow(Vector2(270,505),Vector2(420,150),Color(1,.24,.66,.5))
 for i in 20:
  var k:=fmod(i+clock*.35,20.0)/20.0
  var y:=505+pow(k,2.3)*560
  pen.draw_line(Vector2(-500,y),Vector2(1040,y),Color(1,.36,.86,.10+.45*k),1.6)
 for i in range(-22,23): pen.draw_line(Vector2(270+i*15,505),Vector2(270+i*170,1070),Color(1,.36,.86,.26),1.6)
 glow(Vector2(270,560),Vector2(250,30),Color(0,0,0,.8))
 for i in 26:
  var p:=fmod(i*.618+clock*(.10+.05*(i%3)),1.0)
  pen.draw_rect(Rect2(fmod(i*97.0,540)+16*sin(clock+i),560-p*430,2.6,2.6),Color(1,.6+.12*(i%3),.3,.8*(1-p)))
 pen.draw_set_transform_matrix(Transform2D.IDENTITY)

func scene_words():
 var asked:=age-BACK-ASKS
 var beat:=fmod(asked,EACH) if asked>=0 else 1.0
 var gone:=smoothstep(0,.5,age-act_at) if act==Act.RISE and show==Show.CONTINUE else 1.0 if act==Act.RISE else 0.0
 if act==Act.SULK: text(Vector2(208,36),"GAME OVER",42,Color("ff5a78"))
 elif gone<1:
  # It swells and shrinks slowly, asking.
  var swell:=1+.05*sin(clock*3.4)
  var hue:=Color("7ff6ff").lerp(Color.WHITE,.35+.35*sin(clock*3.4))
  text(Vector2(166,80-19*swell),"CONTINUE?",38*swell,Color(hue,1-gone))
  var n:=number() if coin_at<0 else held_at
  var lit:=.80 if coin_at>=0 else .75+.25*pow(maxf(0,1-beat),2)
  # Before he counts the ten flashes, like a machine that still waits for you.
  if n==10 and coin_at<0: lit=1.0 if fmod(maxf(0,age-BACK),.62)<.40 else .34
  digit(str(n),Vector2(352,84),lit*(1-gone),(.23 if n==10 else .32)*(1.0 if coin_at>=0 or n==10 else 1+.14*pow(maxf(0,1-beat),6)))
 # What it costs, seen before she pays and counted down when she does (Stephen, January 1).
 if goes_on and act!=Act.SULK and age>=BACK and score>0:
  var took:=smoothstep(.15,1.05,age-act_at) if act==Act.RISE else 0.0
  var word:="SCORE %d"%roundi(lerpf(score,score/2,took))
  var mine:=Color("ffd76a").lerp(Color("ff5a78"),sin(PI*took))
  if act==Act.RISE: text(Vector2(30,19),word,22+3*sin(PI*took),mine,0)
  else:
   text(Vector2(30,19),word,22,mine,0)
   text(Vector2(30+word.length()*17.6+12,19),"> %d"%(score/2),22,Color("ff5a78"),0)
 if act==Act.RISE: return
 for i in 10: pen.draw_rect(Rect2(0,396+i*16,416,17),dark(.72*smoothstep(0,6,i)))
 if act==Act.PANT and fmod(clock,1.0)<.62: text(Vector2(208,394),"PRESS START" if paid() else "INSERT COIN",32,Color("8ffcff") if not paid() else Color("a8ff9a"))
 draw_buttons()

func digit(n:String,at:Vector2,bright:float,grow:float):
 var size:=300
 var wide:=TYPE.get_string_size(n,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 pen.draw_set_transform_matrix(Transform2D(0,Vector2.ONE*grow,0,at))
 for ring in [[44,Color(1,.05,.2,.10)],[30,Color(1,.08,.24,.18)],[18,Color(1,.15,.3,.85)],[8,Color("ffd0d8")]]:
  pen.draw_string_outline(TYPE,Vector2(-wide*.5,100),n,HORIZONTAL_ALIGNMENT_LEFT,-1,size,ring[0],Color(ring[1],ring[1].a*bright))
 # The number glows from inside: only as an outline it was a dark patch on the small monitor.
 pen.draw_string(TYPE,Vector2(-wide*.5,100),n,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("1c0826").lerp(Color("ff4a63"),.72*clampf(bright,0,1)))
 pen.draw_set_transform_matrix(Transform2D.IDENTITY)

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
