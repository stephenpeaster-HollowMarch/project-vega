extends Control

# Shortcuts for testing: leave a comment, spawn anything, jump to a wave or a
# boss, fill the squad. The battle stands still while it is open.
signal chosen(what:String,value:int)
const Crt:=preload("res://src/crt.gd")
const BLUE:=Color("7ff6ff")
const GOLD:=Color("ffb84a")
const RED:=Color("ff6f7d")
const GREEN:=Color("7dff9a")
const VIOLET:=Color("d79bff")
# Page: title, then rows of [text, tint, action, value]. Every list but the first
# ends with a way back to the list it came from.
const PAGES:={
 "home":["DEV MENU",[["Comment",BLUE,"comment",0],["Enemies",RED,"page:enemy",0],["Pickups",GOLD,"page:pickup",0],["Waves",GREEN,"page:wave",0],["Bosses",RED,"page:boss",0],["Treasure chest",GOLD,"page:chest",0],["Fill all",VIOLET,"fill",0],["Invincible",GREEN,"invincible",0],["No defeat",GOLD,"unbeaten",0],["Speed test",GOLD,"speed",0],["Play on",GREEN,"close",0]]],
 "enemy":["ENEMIES",[["Raider horde",RED,"spawn",0],["Mortar walker",RED,"spawn",1],["Bomb runner",RED,"spawn",2],["Laser gates",RED,"spawn",3],["War train",RED,"spawn",4],["Hazard barrel",RED,"spawn",5],["Bursting reactor",RED,"spawn",6],["Hornet squadron",RED,"spawn",18]]],
 "pickup":["PICKUPS",[["Soldier cage",GOLD,"spawn",7],["Double cage",GOLD,"spawn",8],["Heart",GREEN,"spawn",9],["Skill orb",VIOLET,"spawn",10],["Gem",BLUE,"spawn",11],["Power gates",VIOLET,"spawn",12],["Fire core",GOLD,"spawn",13],["Lightning core",GOLD,"spawn",14],["Rocket core",GOLD,"spawn",15]]],
 "chest":["TREASURE CHEST",[["Rank S",GOLD,"chest",0],["Rank A",VIOLET,"chest",1],["Rank B",BLUE,"chest",2],["Rank C",Color.WHITE,"chest",3],["Recruit soldiers",GREEN,"recruit",0]]],
 "wave":["WAVES",[["Wave 1",GREEN,"wave",0],["Wave 2",GREEN,"wave",1],["Wave 3",GREEN,"wave",2],["She goes down",RED,"fall",0]]],
 "boss":["BOSSES",[["Dreadnought",RED,"page:dread",0],["Hive Queen",VIOLET,"page:queen",0],["Thresher",GOLD,"page:thresher",0]]],
 "dread":["DREADNOUGHT",[["Whole fight",RED,"boss",0],["Sword phase",GREEN,"sword",0],["Duel",GOLD,"duel",0],["Final blow",GREEN,"film",0],["Twin lasers",GREEN,"move",3],["Missile rain",GREEN,"move",0],["Visor laser",GREEN,"move",1],["Cannon volley",GREEN,"move",2],["All three",GREEN,"move",-1],["Shield broken",GREEN,"bare",0]]],
 "queen":["HIVE QUEEN",[["Whole fight",VIOLET,"boss",1],["Sky dive",GREEN,"hive",0],["Acid rain",GREEN,"hive",1],["Laser drones",GREEN,"hive",2]]],
 "thresher":["THRESHER",[["Whole fight",GOLD,"boss",2],["Twin saws",GREEN,"yard",0],["Furnace blast",GREEN,"yard",1],["Bull charge",GREEN,"yard",2]]]}
const PARENT:={"dread":"boss","queen":"boss","thresher":"boss"} # all the others come from the first list
var page:="home"
var font:Font
var picked:=0
var clock:=0.0

func _init():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 size=Vector2(540,960)
 hide()

# Nothing happens at the first touch: it names what was chosen and asks. After
# a yes it says so, and she plays on or chooses more from the same list.
const ASK:=[["Yes",GREEN,"yes",0],["No",Color.WHITE,"no",0]]
const DONE:=[["Play now",GREEN,"close",0],["More options",Color.WHITE,"no",0]]
var wanted:=[] # the row that waits for an answer
var asked_on:="home"
# Both stay on from run to run until they are switched off.
const SWITCHES:=["unbeaten","invincible"]
var no_defeat:=false
var invincible:=false
func is_on(what:String)->bool: return invincible if what=="invincible" else no_defeat

func open():
 page="home"
 picked=0
 show()
 queue_redraw()

func asking()->bool: return page=="sure" or page=="done"
func rows()->Array: return ASK if page=="sure" else DONE if page=="done" else PAGES[page][1]

# All rows of a list fit between its title and the foot of the screen, as far
# apart as there is room, never closer than a thumb needs.
func count()->int: return rows().size()+int(page!="home" and not asking())
func pitch()->float: return 84.0 if asking() else minf(76.0,725.0/count())
func top()->float: return 340.0 if asking() else 205.0+(725.0-count()*pitch())*.3
func cell(i:int)->Rect2: return Crt.row(top(),pitch(),i)
func back()->Rect2: return cell(rows().size())

func _process(dt):
 if not visible: return
 clock+=dt
 queue_redraw()

func handle(e:InputEvent)->bool:
 if e is InputEventKey and e.pressed:
  if e.keycode==KEY_ESCAPE:
   if page=="home": chosen.emit("close",0)
   elif asking(): turn(asked_on)
   else: turn(PARENT.get(page,"home"))
  elif e.keycode in [KEY_DOWN,KEY_S]: picked=posmod(picked+1,count())
  elif e.keycode in [KEY_UP,KEY_W]: picked=posmod(picked-1,count())
  elif e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and not e.echo: take(picked)
  return true
 # A finger also arrives as a mouse. Counting both made every tap go through to
 # whatever stood on the next page (Stephen, December 30).
 if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION: return false
 if e is InputEventScreenTouch and e.index>0: return false
 if e is InputEventMouseMotion:
  for i in count():
   if cell(i).has_point(e.position): picked=i
  return true
 var click:bool=e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT
 if not click or not e.pressed: return false
 for i in count():
  if not cell(i).has_point(e.position): continue
  picked=i
  take(i)
  return true
 return false

func take(i:int):
 if i>=rows().size():
  turn(PARENT.get(page,"home"))
  return
 var row:Array=rows()[i]
 if row[2].begins_with("page:"): turn(row[2].substr(5))
 elif row[2]=="no": turn(asked_on)
 elif row[2]=="yes":
  turn("done")
  chosen.emit(wanted[2],wanted[3])
 elif row[2] in ["close","comment"]: chosen.emit(row[2],row[3])
 else:
  wanted=row
  asked_on=page
  chosen.emit("ask",-1)
  turn("sure")

func turn(to:String):
 page=to
 picked=0
 queue_redraw()

func _draw():
 Crt.veil(self)
 var n:=rows().size()
 var up:=preload("res://src/tall.gd").spare*.4
 if asking():
  Crt.title(self,wanted[0].to_upper(),170.0-up,46)
  Crt.text(self,Vector2(270,258),"ARE YOU SURE?" if page=="sure" else said(),30,Color.WHITE if page=="sure" else GREEN,1)
 else: Crt.title(self,PAGES[page][0],96.0-up,minf(56,410.0/(PAGES[page][0].length()*.80)))
 var size:=letters()
 for i in n:
  var row:Array=rows()[i]
  Crt.item(self,cell(i),row[0],">" if row[2].begins_with("page:") else ("ON" if is_on(row[2]) else "OFF") if row[2] in SWITCHES else "",row[1],size,i==picked,clock)
 if count()>n: Crt.item(self,back(),"Back","",Color.WHITE,size,picked==n,clock)

# One size for the whole list, small enough for its longest row.
func letters()->float:
 var longest:=1
 for row in rows(): longest=maxi(longest,row[0].length())
 return minf(minf(38,pitch()*.5),(Crt.RIGHT-Crt.LEFT)/(longest*.80+1.3))

func said()->String: return ("IS ON NOW" if is_on(wanted[2]) else "IS OFF NOW") if wanted[2] in SWITCHES else "IS READY"
