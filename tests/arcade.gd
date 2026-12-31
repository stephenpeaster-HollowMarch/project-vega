extends SceneTree
const Arcade=preload("res://src/arcade.gd")
const Scores=preload("res://src/scores.gd")
var heard:=[]
var calls:={"again":0,"leave":0}

func tap(a,at:Vector2):
 var e:=InputEventScreenTouch.new()
 e.pressed=true
 e.position=at
 assert(a.handle(e))

# Where on the screen a place on the bent glass is seen.
func seen(a,want:Vector2)->Vector2:
 var at:Vector2=a.place()+(a.GLASS.position+want)*a.zoom()
 for i in 30: at+=(want-a.on_tube(at))*a.zoom()*.8
 assert(a.on_tube(at).distance_to(want)<1.0)
 return at

func wait(a,seconds:float):
 for i in ceili(seconds*60): a._process(1.0/60)

func fresh(path:=""):
 var a=Arcade.new()
 a.table=Scores.new(path)
 a.sound=func(n,_v:=0.0,_p:=1.0): heard.append(n)
 a.again.connect(func(): calls.again+=1)
 a.leave.connect(func(): calls.leave+=1)
 root.add_child(a)
 a.set_process(false)
 return a

class Keeper:
 var films:=true
 var shake_step:=0
 var sound:={"music_level":1.0,"effect_level":1.0}
 func toggle_films(): films=not films
 func next_shake(): shake_step=(shake_step+1)%3
 func set_volume(music:bool,to:float): sound["music_level" if music else "effect_level"]=to
func _init(): call_deferred("run")
func run():
 var file:="user://arcade-test.json"
 if FileAccess.file_exists(file): DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
 # The button does nothing before the coin. After it, one slap starts again.
 var a=fresh(file)
 a.open(0,21350,false)
 wait(a,a.BACK+1)
 tap(a,a.on_cabinet(a.BUTTON))
 wait(a,1)
 assert(calls.again==0 and a.show==a.Show.CONTINUE and a.coin_at<0)
 wait(a,2)
 tap(a,a.on_cabinet(a.PANEL_COIN))
 wait(a,a.SLIDE*.8)
 assert(heard.has("coin") and not a.paid())
 assert(calls.again==0) # the coin is still on its way
 wait(a,16) # and the clock has stopped
 assert(a.show==a.Show.CONTINUE and a.paid())
 tap(a,a.on_cabinet(a.BUTTON))
 # First she gets back on her feet and shouts, then it dives into the glass.
 wait(a,1)
 assert(calls.again==0 and a.act==a.Act.RISE)
 assert(not a.reels[a.Act.PANT].is_playing())
 wait(a,a.RISE_TIME)
 assert(calls.again==1 and a.show==a.Show.DIVE and a.shown()==a.Show.CONTINUE and heard.has("slap") and heard.has("vega_back"))
 wait(a,a.PLUNGE+.1)
 assert(a.show==a.Show.OFF)
 # A second tap skips it.
 a.open(1,21350,false)
 wait(a,a.BACK+1)
 tap(a,seen(a,Vector2(208,250)))
 wait(a,1.2)
 tap(a,a.on_cabinet(a.BUTTON))
 wait(a,1.2)
 assert(a.act==a.Act.RISE and calls.again==1)
 tap(a,Vector2(270,400))
 assert(calls.again==2 and a.show==a.Show.DIVE)
 wait(a,a.PLUNGE+.1)
 calls.again=1
 assert(not a.handle(InputEventScreenTouch.new()))
 # She is one size in all her clips: what one ends with, the next begins with.
 for who in 2:
  var sits:Rect2=a.reel_box(a.Act.PANT,who)
  assert(a.reel_box(a.Act.RISE,who)==sits)
  var sulks:Rect2=a.reel_box(a.Act.SULK,who)
  for spot in [Vector2(.3,.4),Vector2(.6,.9)]:
   var there:Vector2=(spot*a.CLOSER[who]+a.CLOSER_AT[who])
   assert((sulks.position+there*sulks.size/1.0).distance_to(sits.position+spot*sits.size)<.5)
 # Every button is on the monitor, a finger finds it there, and so does the stick.
 a.open(0,21350,false)
 wait(a,a.BACK+3)
 assert(a.keys().size()==5)
 var full:=Rect2(Vector2.ZERO,a.GLASS.size).grow(-8)
 for k in a.keys():
  assert(full.encloses(a.key_box(k)))
  for other in a.keys(): assert(k==other or not a.key_box(k).intersects(a.key_box(other)))
 var levels:=[]
 a.leveled.connect(func(v): levels.append(v))
 var notes:=[0]
 a.comment.connect(func(): notes[0]+=1)
 tap(a,seen(a,a.key_box(a.Key.HARD).get_center()))
 assert(a.level==2 and levels==[2] and a.coin_at<0)
 a.nudge(Vector2i.DOWN)
 assert(a.focus==a.Key.HARD)
 a.nudge(Vector2i.LEFT)
 tap(a,a.on_cabinet(a.BUTTON))
 assert(a.level==1 and a.focus==-1 and a.press_at<0 and a.coin_at<0)
 a.nudge(Vector2i.DOWN)
 a.nudge(Vector2i.DOWN)
 assert(a.focus==a.Key.NOTE)
 tap(a,a.on_cabinet(a.BUTTON))
 assert(notes[0]==1)
 tap(a,seen(a,a.key_box(a.Key.HOME).get_center()))
 assert(calls.leave==1 and a.show==a.Show.OFF)
 calls.leave=0
 # No coin: ten seconds, then the cabinet asks for three letters.
 a.open(0,21350,false)
 heard.clear()
 # He asks, then the ten waits a few seconds before the first number is called.
 wait(a,a.BACK+a.ASKS-.2)
 assert(heard.has("a_continue") and not heard.has("a_9") and a.number()==10)
 wait(a,.4)
 assert(heard.has("a_9") and not heard.has("a_8") and a.number()==9)
 wait(a,a.EACH-.4)
 assert(not heard.has("a_8"))
 wait(a,a.COUNT-a.ASKS-a.EACH-.3)
 assert(heard.has("a_0") and not heard.has("a_over"))
 for i in 40: if a.act!=a.Act.SULK: wait(a,1/60.0)
 wait(a,.08)
 # The announcer asks, counts to nothing and calls it. Then she sulks.
 assert(heard.has("a_continue") and heard.has("a_over"))
 for n in 10: assert(heard.has("a_%d"%n))
 assert(a.show==a.Show.CONTINUE and a.act==a.Act.SULK)
 assert(a.covering_start() and a.reels[a.Act.PANT].is_playing())
 wait(a,.05)
 assert(not a.covering_start() and not a.reels[a.Act.PANT].is_playing())
 wait(a,a.SULK_TIME+.1)
 assert(heard.has("vega_nofair"))
 assert(a.show==a.Show.BOARD and a.row==2 and a.typing)
 wait(a,2)
 # Everything sits in the middle of the glass.
 assert(is_equal_approx(a.arrow(1,-1).get_center().x,a.GLASS.size.x*.5) and is_equal_approx(a.done_box().get_center().x,a.GLASS.size.x*.5))
 for i in 3: for way in [-1,1]: assert(Rect2(Vector2.ZERO,a.GLASS.size).grow(-20).encloses(a.arrow(i,way)))
 tap(a,seen(a,a.arrow(0,-1).get_center()))
 tap(a,seen(a,a.arrow(2,1).get_center()))
 # The stick does the same: one letter to the left, two turns up.
 var middle:int=a.typed[1]
 a.nudge(Vector2i.LEFT)
 assert(a.spot==1)
 a.nudge(Vector2i.UP)
 a.nudge(Vector2i.UP)
 assert(a.typed[1]==posmod(middle-2,a.ABC.length()))
 tap(a,seen(a,a.done_box().get_center()))
 var name_now:String=a.table.rows[2][0]
 assert(a.table.rows[2][1]==21350 and a.table.rows[2][2] and not a.typing and name_now.length()==3 and name_now!="AAA")
 assert(a.table.rows.size()==10 and heard.has("jingle"))
 # Without a coin the button is dead. With one it dives back in, and the
 # running game already gets the taps.
 tap(a,a.on_cabinet(a.BUTTON))
 wait(a,.5)
 assert(a.show==a.Show.BOARD)
 tap(a,a.on_cabinet(a.PANEL_COIN))
 tap(a,a.on_cabinet(a.BUTTON))
 wait(a,a.SLIDE+.1)
 assert(a.show==a.Show.BOARD)
 tap(a,a.on_cabinet(a.BUTTON))
 wait(a,.4)
 assert(calls.again==2 and a.show==a.Show.DIVE and not a.handle(InputEventScreenTouch.new()))
 wait(a,1.2)
 assert(a.show==a.Show.OFF)
 # The table survives, remembers the letters, and refuses nonsense.
 var again:=Scores.new(file)
 assert(again.rows[2][0]==name_now and again.rows[2][1]==21350 and again.initials==name_now)
 assert(again.rank_of(0)==-1 and again.rank_of(30000)==1 and again.rank_of(1)==-1 and again.rank_of(99999)==0)
 assert(Scores.clean("a!b")=="ABA" and Scores.clean("")=="AAA" and Scores.clean("vega")=="VEG")
 FileAccess.open(file,FileAccess.WRITE).store_string("{\"rows\":[[1,2,3]],\"initials\":5}")
 assert(Scores.new(file).rows.size()==10)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
 # A win goes straight to the cabinet. Test runs never enter the table.
 a.open(1,99999,true)
 assert(a.show==a.Show.BOARD and a.row==0)
 a.open(1,99999,true,false)
 assert(a.row==-1 and not a.typing)
 wait(a,2)
 tap(a,seen(a,a.key_box(a.Key.HOME).get_center()))
 assert(calls.leave==1 and a.show==a.Show.OFF)
 # The menu on the monitor: commander, difficulty, and START dives in.
 var picked:=[]
 a.leveled.connect(func(v): picked.append(v))
 a.open_menu(0,1)
 wait(a,1)
 var glass:=func(at:Vector2)->Vector2: return a.place()+(a.GLASS.position+at)*a.zoom()
 a.aim_view()
 # Retained lettering must track the blink even before a coin is inserted.
 a.clock=0.1
 a.redraw()
 var title=a.label_state
 wait(a,.6)
 assert(a.label_state!=title)
 # The title asks for a coin. Only then she can choose.
 tap(a,a.on_cabinet(a.BUTTON))
 wait(a,.5)
 assert(a.show==a.Show.MENU and not a.picking)
 tap(a,a.on_cabinet(a.PANEL_COIN))
 wait(a,a.SLIDE+.1)
 assert(a.picking)
 var vega=a.label_state
 wait(a,.1)
 assert(a.label_state==vega and vega!=title)
 tap(a,glass.call(a.level_box(2).get_center()))
 wait(a,.05)
 var hard=a.label_state
 assert(hard!=vega)
 tap(a,glass.call(a.slot_box(1).get_center()))
 wait(a,.05)
 assert(a.label_state!=hard)
 assert(picked==[2] and a.level==2 and a.hero==1)
 tap(a,glass.call(a.slot_box(3).get_center()))
 assert(a.hero==1 and a.press_at<0)
 # Her name stands between the two buttons, a shine runs over it, and at the
 # start it blinks with a fanfare before the camera dives in.
 var note:Rect2=a.key_box(a.Key.NOTE)
 var tune:Rect2=a.key_box(a.Key.TUNE)
 assert(note.size==tune.size and note.position.y==tune.position.y and is_equal_approx(note.get_center().x+tune.get_center().x,416))
 assert(not note.intersects(a.level_box(0)) and not tune.intersects(a.level_box(2)) and tune.position.x-note.end.x>36*.8*4)
 var shone:=0
 for i in 90:
  wait(a,.05)
  shone+=int(a.shine()>0)
 assert(shone>8 and shone<45)
 heard.clear()
 tap(a,a.on_cabinet(a.BUTTON))
 assert(heard.has("ui_start") and heard.has("slap"))
 var blinks:={}
 for i in 14:
  wait(a,.05)
  blinks[a.go_beat()%2]=true
 assert(blinks.size()==2 and a.show==a.Show.MENU and calls.again==2)
 wait(a,.4)
 assert(calls.again==3 and a.show==a.Show.DIVE)
 wait(a,1.2)
 # The stick: pulled down it takes the next name, held it does not run away,
 # sideways it changes the level, and let go it stands straight again.
 a.open_menu(0,1,true)
 wait(a,.5)
 tap(a,a.on_cabinet(a.PANEL_COIN))
 wait(a,a.SLIDE+.1)
 wait(a,1)
 var pull:=func(by:Vector2,down:bool):
  var e:=InputEventScreenTouch.new()
  e.position=a.stick_home()+by
  e.pressed=down
  a.handle(e)
 var drag:=func(by:Vector2):
  var e:=InputEventScreenDrag.new()
  e.position=a.stick_home()+by
  a.handle(e)
 pull.call(Vector2.ZERO,true)
 assert(a.held)
 drag.call(Vector2(0,40))
 wait(a,.2)
 assert(a.hero==1 and a.lean.y>.8)
 drag.call(Vector2.ZERO)
 wait(a,.1)
 drag.call(Vector2(40,0))
 wait(a,.2)
 assert(a.level==2 and a.hero==1)
 pull.call(Vector2(40,0),false)
 wait(a,1.5)
 assert(not a.held and a.lean.length()<.05)
 # From button to button: the faces, below them COMMENT and MUSIC, below those
 # the levels. The green button presses the one in hand, else it starts.
 var go:=func(way:Vector2i):
  a.nudge(way)
  wait(a,.05)
 a.hero=1
 go.call(Vector2i.DOWN)
 assert(a.focus==a.Key.NOTE and a.hero==1)
 go.call(Vector2i.RIGHT)
 assert(a.focus==a.Key.TUNE)
 go.call(Vector2i.RIGHT)
 assert(a.focus==a.Key.TUNE)
 go.call(Vector2i.DOWN)
 assert(a.focus==a.level and a.level==2)
 go.call(Vector2i.LEFT)
 assert(a.focus==1 and a.level==1)
 go.call(Vector2i.UP)
 assert(a.focus==a.Key.NOTE)
 notes[0]=0
 tap(a,a.on_cabinet(a.BUTTON))
 assert(notes[0]==1 and a.press_at<0 and a.picking)
 go.call(Vector2i.UP)
 assert(a.hero==0 and a.focus==-1)
 # Held for two seconds it is still one step.
 pull.call(Vector2.ZERO,true)
 drag.call(Vector2(0,40))
 wait(a,2)
 assert(a.hero==1 and a.focus==-1)
 pull.call(Vector2(0,40),false)
 wait(a,1)
 # Whatever a finger chooses on the glass, the stick does too: from what was
 # chosen to what is chosen now. Then it springs home by itself.
 var copies:=func(at:Vector2,way:Vector2,what:String):
  tap(a,seen(a,at))
  wait(a,.1)
  assert(a.lean.dot(way.normalized())>.6 and absf(a.lean.dot(way.normalized().orthogonal()))<.2,"%s %s"%[what,a.lean])
  wait(a,1.2)
  assert(a.lean.length()<.06,what)
 a.focus=-1
 a.hero=0
 a.level=1
 a.tune=func(): return "menu"
 copies.call(a.slot_box(1).get_center(),Vector2.DOWN,"second name")
 copies.call(a.slot_box(0).get_center(),Vector2.UP,"first name")
 copies.call(a.hero_box().get_center(),Vector2.DOWN,"big picture")
 copies.call(a.level_box(2).get_center(),Vector2.RIGHT,"hard")
 copies.call(a.level_box(0).get_center(),Vector2.LEFT,"easy")
 copies.call(a.key_box(a.Key.NOTE).get_center(),Vector2.LEFT,"comment")
 copies.call(a.key_box(a.Key.TUNE).get_center(),Vector2.RIGHT,"music")
 assert(a.list_open)
 var row:int=a.place_of("menu")%a.AT_ONCE
 a.leaf=a.place_of("menu")/a.AT_ONCE
 for i in [0,a.AT_ONCE-1]: if i!=row: copies.call(a.tune_box(i).get_center(),Vector2.UP if i<row else Vector2.DOWN,"song %d"%i)
 copies.call(a.foot_box(1).get_center(),Vector2.RIGHT,"next page")
 copies.call(a.foot_box(0).get_center(),Vector2.LEFT,"page before")
 tap(a,seen(a,a.foot_box(2).get_center()))
 assert(not a.list_open)
 # The board: the letters turn up and down, and MENU lies below EASY.
 var was:=[a.show,a.age,a.act]
 a.show=a.Show.BOARD
 a.age=5
 a.act=a.Act.SULK
 a.typing=true
 copies.call(a.arrow(1,-1).get_center(),Vector2.UP,"letter up")
 copies.call(a.arrow(2,1).get_center(),Vector2.DOWN,"letter down")
 a.typing=false
 a.level=1
 copies.call(a.key_box(a.Key.HARD).get_center(),Vector2.RIGHT,"harder")
 a.level=1
 copies.call(a.key_box(a.Key.NOTE).get_center(),Vector2.DOWN,"comment below medium")
 a.show=was[0]
 a.age=was[1]
 a.act=was[2]
 # The gear opens the settings: every row by finger, by stick, and out again.
 var keeper:=Keeper.new()
 a.settings.game=keeper
 for on_title in [false,true]:
  a.picking=not on_title
  for k:int in a.keys():
   assert(Rect2(4,4,408,540).encloses(a.key_box(k)))
   for other:int in a.keys(): assert(k==other or not a.key_box(k).grow(3).intersects(a.key_box(other).grow(3)))
 a.picking=true
 a.focus=-1
 copies.call(a.key_box(a.Key.GEAR).get_center(),Vector2.RIGHT,"gear")
 assert(a.settings.up)
 for i in 7: for k in 7: assert(i==k or not a.settings.box(i).intersects(a.settings.box(k)))
 a.level=1
 copies.call(Vector2(360,a.settings.box(0).get_center().y),Vector2.RIGHT,"harder")
 assert(a.level==2)
 copies.call(Vector2(212,a.settings.box(0).get_center().y),Vector2.LEFT,"easier")
 assert(a.level==1)
 copies.call(a.settings.box(1).get_center(),Vector2.DOWN,"films")
 assert(not keeper.films)
 copies.call(a.settings.box(3).position+Vector2(a.settings.BAR.position.x-20+a.settings.BAR.size.x*.5,28),Vector2.DOWN,"music")
 assert(absf(keeper.sound.music_level-.5)<.051)
 a.nudge(Vector2i.RIGHT)
 assert(absf(keeper.sound.music_level-.6)<.051)
 a.nudge(Vector2i.UP)
 a.nudge(Vector2i.RIGHT)
 assert(keeper.shake_step==1)
 var fight:=[""]
 a.fight_tune=func(): return fight[0]
 a.fight_tuned.connect(func(id): fight[0]=id)
 copies.call(a.settings.box(5).get_center(),Vector2.DOWN,"fight songs")
 assert(a.list_open and a.fights and a.songs()[0][1]=="AUTO")
 a.nudge(Vector2i.DOWN)
 assert(fight[0]==a.songs()[1][0])
 tap(a,seen(a,a.foot_box(2).get_center()))
 assert(not a.list_open and a.settings.up)
 tap(a,seen(a,a.settings.box(6).get_center()))
 assert(not a.settings.up and a.picking)
 # With the stick: up from MUSIC lies the gear, below it MUSIC again.
 a.focus=a.Key.TUNE
 go.call(Vector2i.UP)
 assert(a.focus==a.Key.GEAR)
 go.call(Vector2i.DOWN)
 assert(a.focus==a.Key.TUNE)
 a.focus=-1
 a.level=0
 # What is chosen already moves nothing.
 wait(a,1.2)
 tap(a,seen(a,a.level_box(a.level).get_center()))
 wait(a,.1)
 assert(a.lean.length()<.05)
 # The title: down takes the first button, right the next, up lets go.
 a.open_menu(0,1,true)
 wait(a,a.ATTRACT+1)
 assert(not a.attract())
 go.call(Vector2i.DOWN)
 assert(a.focus==a.Key.NOTE and a.attract())
 go.call(Vector2i.RIGHT)
 assert(a.focus==a.Key.TUNE)
 tap(a,a.on_cabinet(a.BUTTON))
 assert(a.list_open and a.coin_at<0)
 tap(a,a.on_cabinet(a.BUTTON))
 assert(not a.list_open)
 go.call(Vector2i.DOWN)
 go.call(Vector2i.UP)
 assert(a.focus==-1)
 # Left alone, it shows the scores for a while. A tap on the glass pays.
 a.open_menu(0,1,true)
 wait(a,a.ATTRACT+1)
 assert(not a.attract() and a.label_state==Vector3i.ZERO)
 tap(a,glass.call(Vector2(208,200)))
 assert(a.coin_at>=0 and not a.paid())
 # A second tap puts it in at once.
 wait(a,.2)
 tap(a,glass.call(Vector2(208,200)))
 assert(a.paid() and a.rang)
 wait(a,a.SLIDE+.1)
 assert(a.picking and a.attract() and a.show==a.Show.MENU)
 # Choosing her starts the film, flashes the name and lets her speak. A new
 # choice cuts the old line off.
 var cuts:=[0]
 a.hush=func(): cuts[0]+=1
 heard.clear()
 wait(a,1.5)
 var who:int=a.hero
 a.swap()
 assert(a.hero!=who and a.name_beat()>0 and a.idles[a.hero].stream!=null and heard.has("ui_pick"))
 wait(a,.4)
 assert(heard.has(a.NAMES[a.hero]+"_pick") and cuts[0]>0)
 wait(a,1)
 assert(a.name_beat()==0)
 # A comment can be left from every screen, and after a fall there are buttons
 # for the menu and another difficulty. None of them pays or skips anything.
 notes[0]=0
 tap(a,seen(a,a.key_box(a.Key.NOTE).get_center()))
 a.open(0,500,false)
 wait(a,a.BACK+3)
 tap(a,seen(a,a.key_box(a.Key.NOTE).get_center()))
 picked.clear()
 tap(a,seen(a,a.key_box(a.Key.EASY).get_center()))
 assert(notes[0]==2 and picked==[0] and a.level==0 and a.coin_at<0 and a.show==a.Show.CONTINUE)
 var gone:int=calls.leave
 tap(a,seen(a,a.key_box(a.Key.HOME).get_center()))
 assert(calls.leave==gone+1 and a.show==a.Show.OFF)
 a.open(1,99999,true,false)
 wait(a,2)
 tap(a,seen(a,a.key_box(a.Key.NOTE).get_center()))
 tap(a,seen(a,a.key_box(a.Key.HARD).get_center()))
 assert(notes[0]==3 and a.level==2 and a.show==a.Show.BOARD)
 print("Passed coin, button, countdown, initials, table and dive checks.")
 quit()
