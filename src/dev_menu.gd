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
# Page: title, then rows of [text, tint, action, value].
const PAGES:={
 "home":["DEV MENU",[["Comment",BLUE,"comment",0],["Spawn",GOLD,"page:spawn",0],["Waves",GREEN,"page:wave",0],["Bosses",RED,"page:boss",0],["Sounds",BLUE,"page:sound",0],["Fill all",VIOLET,"fill",0],["No defeat",GOLD,"unbeaten",0],["Back",Color.WHITE,"close",0]]],
 "spawn":["SPAWN",[
  ["Raider horde",RED,"spawn",0],["Mortar walker",RED,"spawn",1],["Bomb runner",RED,"spawn",2],["Laser gates",RED,"spawn",3],["War train",RED,"spawn",4],
  ["Hazard barrel",RED,"spawn",5],["Bursting reactor",RED,"spawn",6],["Soldier cage",GOLD,"spawn",7],["Double cage",GOLD,"spawn",8],["Heart",GREEN,"spawn",9],
  ["Skill orb",VIOLET,"spawn",10],["Gem",BLUE,"spawn",11],["Power gates",VIOLET,"spawn",12],
  ["Fire core",GOLD,"spawn",13],["Lightning core",GOLD,"spawn",14],["Rocket core",GOLD,"spawn",15],["Laser soldier",BLUE,"spawn",16],["Mortar soldier",BLUE,"spawn",17]]],
 "sound":["MORTAR SOUND",[["Deep thump",GREEN,"mortar",0],["Robot cannon",GREEN,"mortar",1],["Plasma shot",GREEN,"mortar",2],["Howitzer",GREEN,"mortar",3],["Old one",Color.WHITE,"mortar",4]]],
 "wave":["WAVES",[["Wave 1",GREEN,"wave",0],["Wave 2",GREEN,"wave",1],["Wave 3",GREEN,"wave",2],["She goes down",RED,"fall",0]]],
 "boss":["BOSSES",[["Dreadnought",RED,"page:dread",0],["Hive Queen",VIOLET,"page:queen",0],["Thresher",GOLD,"page:thresher",0]]],
 "dread":["DREADNOUGHT",[["Whole fight",RED,"boss",0],["Sword phase",GREEN,"sword",0],["Final blow",GREEN,"film",0],["Twin lasers",GREEN,"move",3],["Missile rain",GREEN,"move",0],["Visor laser",GREEN,"move",1],["Cannon volley",GREEN,"move",2],["All three",GREEN,"move",-1]]],
 "queen":["HIVE QUEEN",[["Whole fight",VIOLET,"boss",1],["Sky dive",GREEN,"hive",0],["Acid rain",GREEN,"hive",1],["Laser drones",GREEN,"hive",2]]],
 "thresher":["THRESHER",[["Whole fight",GOLD,"boss",2],["Twin saws",GREEN,"yard",0],["Furnace blast",GREEN,"yard",1],["Bull charge",GREEN,"yard",2]]]}
var page:="home"
var font:Font
var picked:=0
var clock:=0.0

func _init():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 size=Vector2(540,960)
 hide()

# Nothing happens at the first touch: it names what was chosen and asks.
const ASK:=[["Yes",GREEN,"yes",0],["No",Color.WHITE,"no",0]]
var wanted:=[] # the row that waits for an answer
var asked_on:="home"
var no_defeat:=false # stays on from run to run until it is switched off
var notice:=""
var noticed_at:=-10.0
var in_use:=-1 # which mortar sound the game uses now

func open():
 page="home"
 picked=0
 show()
 queue_redraw()

func rows()->Array: return ASK if page=="sure" else PAGES[page][1]

# One list, tighter when it is long. The way back is its last row.
func pitch()->float: return 76.0 if rows().size()<=8 else 54.0 if rows().size()<=13 else 46.0
func top()->float: return 330.0 if rows().size()<=7 else 300.0 if rows().size()==8 else 150.0 if rows().size()<=13 else 136.0
func cell(i:int)->Rect2: return Crt.row(top(),pitch(),i)
func back()->Rect2: return cell(rows().size())
func count()->int: return rows().size()+int(page!="home" and page!="sure")

func _process(dt):
 if not visible: return
 clock+=dt
 queue_redraw()

func handle(e:InputEvent)->bool:
 if e is InputEventKey and e.pressed:
  if e.keycode==KEY_ESCAPE:
   if page=="sure": turn(asked_on)
   elif page=="home": chosen.emit("close",0)
   else: turn("home")
  elif e.keycode in [KEY_DOWN,KEY_S]: picked=posmod(picked+1,count())
  elif e.keycode in [KEY_UP,KEY_W]: picked=posmod(picked-1,count())
  elif e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and not e.echo: take(picked)
  return true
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
  turn("home")
  return
 var row:Array=rows()[i]
 if row[2].begins_with("page:"): turn(row[2].substr(5))
 elif row[2]=="no": turn("home")
 elif row[2]=="yes":
  # Back to the start, so more can be chosen. A line there says what was done.
  turn("home")
  notice=wanted[0]+" - done"
  noticed_at=clock
  chosen.emit(wanted[2],wanted[3])
 elif row[2] in ["close","comment"]: chosen.emit(row[2],row[3])
 else:
  wanted=row
  asked_on=page
  chosen.emit("ask",row[3] if row[2]=="mortar" else -1)
  turn("sure")

func turn(to:String):
 page=to
 picked=0
 queue_redraw()

func _draw():
 Crt.veil(self)
 var n:=rows().size()
 if page=="sure":
  Crt.title(self,wanted[0].to_upper(),170.0-preload("res://src/tall.gd").spare*.4,46)
  Crt.text(self,Vector2(270,262),"ARE YOU SURE?",30,Color.WHITE,1)
 else: Crt.title(self,PAGES[page][0],(200.0 if n<=6 else 70.0)-preload("res://src/tall.gd").spare*.4,64 if n<=6 else 50)
 for i in n:
  var row:Array=rows()[i]
  Crt.item(self,cell(i),row[0],">" if row[2].begins_with("page:") else "ON" if row[2]=="mortar" and row[3]==in_use or row[2]=="unbeaten" and no_defeat else "OFF" if row[2]=="unbeaten" else "",row[1],38 if n<=8 else 25,i==picked,clock)
 var age:=clock-noticed_at
 if page=="home" and age<2.6: Crt.text(self,Vector2(270,262),notice,24,Color(GREEN,1-smoothstep(2.0,2.6,age)),1)
 if page!="home" and page!="sure": Crt.item(self,back(),"Back","",Color.WHITE,38 if n<=8 else 25,picked==n,clock)
