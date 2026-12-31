extends RefCounted

# The settings on the monitor of the cabinet (Stephen, December 31: they can be reached
# from the main screen). The same ones as in the break menu, in the look of the music
# list. Up and down picks a row, left and right changes it, the green button is done.
const ROWS:=["DIFFICULTY","CUTSCENES","SHAKE","MUSIC","EFFECTS","FIGHT SONGS"]
const OK:=6
const BAR:=Rect2(196,0,186,24)
var a # the cabinet
var game # who keeps the values
var up:=false
var row:=0
var sliding:=-1

func _init(owner): a=owner

func box(i:int)->Rect2: return Rect2(20,62+i*64,376,56) if i<OK else Rect2(128,464,160,58)
func open():
 up=true
 row=0
 sliding=-1
 a.sound.call("ui_pick",-4)
func shut():
 up=false
 a.pushed_at=a.clock
 a.sound.call("ui_back",-4)

func loud(i:int)->float: return game.sound.music_level if ROWS[i]=="MUSIC" else game.sound.effect_level
func slide(i:int,to:float):
 to=clampf(snappedf(to,.05),0,1)
 if is_equal_approx(to,loud(i)): return
 game.set_volume(ROWS[i]=="MUSIC",to)
 # Hear how loud it is now.
 a.sound.call("ui_move" if ROWS[i]=="MUSIC" else "ui_pick",-4)

func change(i:int,way:int):
 match ROWS[i]:
  "DIFFICULTY": a.harden(posmod(a.level+way,3))
  "CUTSCENES": game.toggle_films()
  "SHAKE": game.next_shake()
  "MUSIC","EFFECTS": slide(i,loud(i)+.1*way)
  "FIGHT SONGS": if way>0: a.open_songs(true)

func nudge(way:Vector2i):
 if way.y!=0:
  row=posmod(row+way.y,OK+1)
  a.sound.call("ui_move",-5)
 elif row<OK: change(row,way.x)

func handle(at:Vector2,go:bool,e:InputEvent):
 if e is InputEventScreenTouch or e is InputEventMouseButton:
  if not e.pressed: sliding=-1
 elif sliding>=0 and (e is InputEventScreenDrag or e is InputEventMouseMotion):
  slide(sliding,(a.on_tube(e.position).x-BAR.position.x)/BAR.size.x)
  return
 if go or at.x>=0 and a.on_button(at):
  if row<OK and ROWS[row]=="FIGHT SONGS":
   a.pushed_at=a.clock
   change(row,1)
  else: shut()
  return
 if e is InputEventKey and e.pressed and e.keycode in [KEY_ESCAPE,KEY_BACK]: return shut()
 if a.stick_keys(e) or at.x<0 or not a.on_monitor(at): return
 var on_glass:Vector2=a.on_tube(at)
 for i in OK+1:
  if not box(i).grow(3).has_point(on_glass): continue
  # The stick goes with the finger: to another row, or to one side in this one.
  var side:=1 if i==OK or on_glass.x>=BAR.get_center().x or on_glass.x<BAR.position.x-16 else -1
  var slider:bool=i<OK and ROWS[i] in ["MUSIC","EFFECTS"]
  var to:float=(on_glass.x-BAR.position.x)/BAR.size.x
  if i!=row: a.follow(Vector2(0,signi(i-row)))
  elif slider and to>-.1: a.follow(Vector2(signf(to-loud(i)),0))
  elif i<OK: a.follow(Vector2(side,0))
  row=i
  if i==OK: shut()
  elif not slider: change(i,side if ROWS[i]!="FIGHT SONGS" else 1)
  elif to>-.1:
   sliding=i
   slide(i,to)
  return

func draw():
 var pen=a.pen
 pen.draw_rect(Rect2(-20,-20,460,590),Color(.030,.016,.085,1))
 for i in 40: pen.draw_rect(Rect2(0,i*14,416,1.5),Color(1,.36,.86,.05))
 a.text(Vector2(210,20),"SETTINGS",32,Color("7a1f5c"))
 a.text(Vector2(208,18),"SETTINGS",32,Color("fff27a"))
 for i in OK+1:
  var r:=box(i)
  var mine:=i==row
  var hue:=Color("8aff6a") if i==OK else Color("7ff6ff") if i<3 else Color("ff8ad8")
  pen.draw_rect(r,Color(hue,.26 if mine else .14 if i==OK else .07))
  pen.draw_rect(r,Color("fff27a") if mine else hue if i==OK else Color(hue,.38),false,3 if mine else 2)
  if i==OK:
   a.text(r.get_center()-Vector2(0,15),"OK",28,Color.WHITE)
   break
  var y:=r.position.y+17
  var ink:=Color.WHITE if mine else hue
  var name:String=ROWS[i]
  a.text(Vector2(r.position.x+12,y+1),name,19,ink,0)
  var bright:=Color("fff27a") if mine else Color(1,1,1,.85)
  match name:
   "DIFFICULTY","CUTSCENES","SHAKE":
    var value:String=["EASY","MEDIUM","HARD"][a.level] if i==0 else "ON" if i==1 and game.films else "OFF" if i==1 else ["FULL","LOW","OFF"][game.shake_step]
    a.text(Vector2(BAR.position.x+14,y),"<",21,ink)
    a.text(Vector2(BAR.end.x-6,y),">",21,ink)
    a.text(Vector2(BAR.get_center().x+4,y),value,21,bright)
   "FIGHT SONGS": a.text(Vector2(BAR.end.x-6,y),">",21,ink)
   _:
    # Glowing blocks, like the level meter of an old machine.
    var many:=12
    for k in many:
     var cell:=Rect2(BAR.position.x+k*BAR.size.x/many,r.get_center().y-12,BAR.size.x/many-4,24)
     var tint:=Color("8aff6a").lerp(Color("fff27a"),clampf((k-5)/6.0,0,1))
     if loud(i)*many>k+.25:
      pen.draw_rect(cell.grow(3),Color(tint,.18))
      pen.draw_rect(cell,tint)
      pen.draw_rect(Rect2(cell.position,Vector2(cell.size.x,5)),Color(1,1,1,.45))
     else: pen.draw_rect(cell,Color(.30,.32,.45,.5))

# The gear, in the coarse pixels of the lettering.
const GEAR:=[".....###.....",".##..###..##.",".###########.","..#########..","..###...###..","####.....####","####.....####","####.....####","..###...###..","..#########..",".###########.",".##..###..##.",".....###....."]
static func gear(pen:CanvasItem,center:Vector2,size:float,tint:Color):
 var step:=size/13.0
 for layer in [[Vector2(step,step)*.9,Color(tint.darkened(.72),tint.a)],[Vector2.ZERO,tint]]:
  for y in 13:
   var x:=0
   while x<13:
    if GEAR[y][x]!="#":
     x+=1
     continue
    var from:=x
    while x<13 and GEAR[y][x]=="#": x+=1
    pen.draw_rect(Rect2(center+layer[0]+Vector2(from-6.5,y-6.5)*step,Vector2((x-from)*step,step*1.04)),layer[1])
