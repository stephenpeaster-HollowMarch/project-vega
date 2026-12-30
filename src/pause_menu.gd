extends RefCounted

# The break menu on the arcade screen. Settings has two pages: Game with the
# difficulty, the films and the shake, and Sound with one slider for the music
# and one for the effects.
const Crt:=preload("res://src/crt.gd")
const TOP:=404.0
const PITCH:=76.0
const PAGES:={
 "":["RESUME","SETTINGS","END RUN"],
 "settings":["GAME","SOUND","BACK"],
 "game":["DIFFICULTY","CUTSCENES","SHAKE","BACK"],
 "sound":["MUSIC","EFFECTS","BACK"]}
const TITLES:={"":"PAUSED","settings":"SETTINGS","game":"GAME","sound":"SOUND"}
const TINTS:={"RESUME":Crt.GREEN,"END RUN":Crt.RED,"BACK":Crt.GREEN}
const BAR:=Rect2(290,0,206,30) # where a slider lies in its row
var game
var page:=""
var row:=0
var sliding:="" # the slider under the finger

func _init(owner): game=owner

func open():
 page=""
 row=0
 sliding=""

static func place(i:int)->Rect2: return Rect2(0,TOP+PITCH*i,540,PITCH)

func go(to:String,at:=0):
 page=to
 row=at
 sliding=""
 game.still.queue_redraw()

func back():
 game.sound.play("ui_back",-4)
 if page=="settings": go("",1)
 else: go("settings",0 if page=="game" else 1)

func volume(name:String)->float: return game.sound.music_level if name=="MUSIC" else game.sound.effect_level

func slide(name:String,to:float):
 to=clampf(snappedf(to,.05),0,1)
 if is_equal_approx(to,volume(name)): return
 game.set_volume(name=="MUSIC",to)
 # Hear how loud it is now.
 if name=="EFFECTS": game.sound.play("ui_pick",-2)
 game.still.queue_redraw()

func choose(name:String):
 match name:
  "RESUME":
   game.sound.play("ui_pick",-4)
   game.set_break(false)
  "END RUN":
   game.sound.play("ui_back",-3)
   game.set_break(false)
   game.go_to_menu()
  "SETTINGS","GAME","SOUND":
   game.sound.play("ui_pick",-4)
   go(name.to_lower())
  "BACK": back()
  "DIFFICULTY":
   game.sound.play("ui_pick",-4,.9+.12*((game.level+1)%3))
   game.change_level((game.level+1)%3)
  "CUTSCENES": game.toggle_films()
  "SHAKE": game.next_shake()
 game.still.queue_redraw()

func handle(e:InputEvent,leave:bool):
 # A finger also sends a make-believe mouse. One tap is one tap.
 if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION: return
 var rows:Array=PAGES[page]
 if leave:
  if page=="": choose("RESUME")
  else: back()
  return
 if e is InputEventKey:
  if not e.pressed: return
  var way:=int(e.keycode in [KEY_DOWN,KEY_S])-int(e.keycode in [KEY_UP,KEY_W])
  var side:=int(e.keycode in [KEY_RIGHT,KEY_D])-int(e.keycode in [KEY_LEFT,KEY_A])
  if side!=0 and rows[row] in ["MUSIC","EFFECTS"]: slide(rows[row],volume(rows[row])+.1*side)
  if e.echo: return
  if way!=0:
   row=posmod(row+way,rows.size())
   game.sound.play("ui_move",-3)
   game.still.queue_redraw()
  elif e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: choose(rows[row])
  return
 var press:bool=(e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT or e is InputEventScreenTouch) and e.pressed
 var lift:bool=(e is InputEventMouseButton or e is InputEventScreenTouch) and not e.pressed
 if lift: sliding=""
 if not (press or e is InputEventMouseMotion or e is InputEventScreenDrag): return
 if sliding!="" and not press:
  slide(sliding,(e.position.x-BAR.position.x)/BAR.size.x)
  return
 var over:=int(floorf((e.position.y-TOP)/PITCH))
 if over<0 or over>=rows.size(): return
 if over!=row:
  row=over
  game.still.queue_redraw()
 if not press: return
 if rows[row] in ["MUSIC","EFFECTS"]:
  sliding=rows[row]
  if e.position.x>BAR.position.x-24: slide(sliding,(e.position.x-BAR.position.x)/BAR.size.x)
 else: choose(rows[row])

func draw(on:CanvasItem):
 Crt.veil(on)
 Crt.title(on,TITLES[page],256)
 var clock:=Time.get_ticks_msec()*.001
 var rows:Array=PAGES[page]
 for i in rows.size():
  var name:String=rows[i]
  var value:=""
  match name:
   "DIFFICULTY": value=["EASY","MEDIUM","HARD"][game.level]
   "CUTSCENES": value="ON" if game.films else "OFF"
   "SHAKE": value=["FULL","LOW","OFF"][game.shake_step]
  Crt.item(on,place(i),name,value,TINTS.get(name,Crt.CYAN),32 if page=="game" else 30 if page=="sound" and name!="BACK" else 38,i==row,clock)
  if name in ["MUSIC","EFFECTS"]: slider(on,place(i),volume(name),i==row,clock)

# Glowing blocks, like the level meter of an old machine.
func slider(on:CanvasItem,box:Rect2,value:float,picked:bool,clock:float):
 var y:=box.get_center().y
 var many:=12
 for i in many:
  var lit:=value*many>i+.25
  var cell:=Rect2(BAR.position.x+i*BAR.size.x/many,y-16,BAR.size.x/many-5,32)
  var tint:Color=Crt.GREEN.lerp(Crt.YELLOW,clampf((i-5)/6.0,0,1))
  if lit:
   on.draw_rect(cell.grow(4),Color(tint,.16+(.06*sin(clock*6+i*.5) if picked else 0.0)))
   on.draw_rect(cell,tint)
   on.draw_rect(Rect2(cell.position,Vector2(cell.size.x,7)),Color(1,1,1,.45))
  else: on.draw_rect(cell,Color(.30,.32,.45,.55))
