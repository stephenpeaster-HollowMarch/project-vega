extends Control

# Shortcuts for testing: leave a comment, spawn anything, jump to a wave or a
# boss, fill the squad. The battle stands still while it is open.
signal chosen(what:String,value:int)
const INK:=Color("0b1424")
const BLUE:=Color("6fd3ff")
const GOLD:=Color("ffc64a")
const RED:=Color("ff6a5e")
const GREEN:=Color("7ee6a1")
const VIOLET:=Color("d6acff")
# Page: title, then rows of [text, tint, action, value].
const PAGES:={
 "home":["DEVELOPMENT",[["Comment",BLUE,"comment",0],["Spawn",GOLD,"page:spawn",0],["Waves",GREEN,"page:wave",0],["Bosses",RED,"page:boss",0],["Fill all",VIOLET,"fill",0],["Back to the game",Color.WHITE,"close",0]]],
 "spawn":["SPAWN",[
  ["Raider horde",RED,"spawn",0],["Mortar walker",RED,"spawn",1],["Bomb runner",RED,"spawn",2],["Laser gates",RED,"spawn",3],["War train",RED,"spawn",4],
  ["Hazard barrel",RED,"spawn",5],["Bursting reactor",RED,"spawn",6],["Soldier cage",GOLD,"spawn",7],["Double cage",GOLD,"spawn",8],["Heart",GREEN,"spawn",9],
  ["Skill orb",VIOLET,"spawn",10],["Gem",BLUE,"spawn",11],["Power gates",VIOLET,"spawn",12]]],
 "wave":["JUMP TO A WAVE",[["Wave 1",GREEN,"wave",0],["Wave 2",GREEN,"wave",1],["Wave 3",GREEN,"wave",2],["She goes down",RED,"fall",0]]],
 "boss":["JUMP TO A BOSS",[["Dreadnought",RED,"boss",0],["Hive Queen",VIOLET,"boss",1],["Thresher",GOLD,"boss",2],["NEW: Missile rain",GREEN,"move",0],["NEW: Twin lasers",GREEN,"move",3],["NEW: Visor laser",GREEN,"move",1],["NEW: Cannon volley",GREEN,"move",2],["NEW: All three",GREEN,"move",-1]]]}
var page:="home"
var font:Font
var pressed_row:=-1

func _init():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 size=Vector2(540,960)
 hide()

func open():
 page="home"
 show()
 queue_redraw()

func rows()->Array: return PAGES[page][1]

# Long lists use two columns.
func cell(i:int)->Rect2:
 var n:=rows().size()
 if n<=6: return Rect2(70,250+i*88,400,72)
 return Rect2(34+(i%2)*240,232+(i/2)*78,232,64)

const BACK:=Rect2(70,780,400,60)
func handle(e:InputEvent)->bool:
 if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
  if page=="home": chosen.emit("close",0)
  else: turn("home")
  return true
 var click:bool=e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT
 if not click or not e.pressed: return false
 if page!="home" and BACK.has_point(e.position):
  turn("home")
  return true
 for i in rows().size():
  if not cell(i).has_point(e.position): continue
  var row:Array=rows()[i]
  if row[2].begins_with("page:"): turn(row[2].substr(5))
  else: chosen.emit(row[2],row[3])
  return true
 return false

func turn(to:String):
 page=to
 queue_redraw()

func button(box:Rect2,text:String,tint:Color,big:int):
 var p:=box.position
 var q:=box.end
 var edge:=PackedVector2Array([p+Vector2(14,0),Vector2(q.x,p.y),q-Vector2(14,0),Vector2(p.x,q.y),p+Vector2(14,0)])
 draw_colored_polygon(edge,Color(tint.darkened(.78),.96))
 draw_polyline(edge,tint,3)
 draw_string(font,Vector2(p.x,p.y+box.size.y*.5+big*.36),text,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,big,Color.WHITE.lerp(tint,.25))

func _draw():
 if font==null: return
 draw_rect(Rect2(-200,-600,940,2200),Color(INK,.86))
 draw_string(font,Vector2(0,190),PAGES[page][0],HORIZONTAL_ALIGNMENT_CENTER,540,40,Color.WHITE)
 for i in rows().size():
  var row:Array=rows()[i]
  button(cell(i),row[0],row[1],26 if rows().size()<=6 else 20)
 if page!="home": button(BACK,"Back",BLUE,24)
