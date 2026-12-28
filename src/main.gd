extends Node2D
const Battle = preload("res://src/battle.gd")
const GOLD = Color("ffbe62")
const BLUE = Color("66dfff")
const RED = Color("ff5366")
const INK = Color("101c2d")
var b = Battle.new()
var playing := false
var x := 270.0

func _physics_process(dt):
 if playing:
  b.tick(dt)
  x = move_toward(x, 100 + b.lane * 170, dt * 1450)
  queue_redraw()

func steer(pos: Vector2, pressed: bool):
 if not playing or b.result != "":
  if pressed:
   b = Battle.new()
   x = 270
   playing = true
  return
 if pos.y >= 866:
  if pressed: b.activate()
 else:
  b.lane = clampi(int(pos.x / 180), 0, 2)

func _input(e):
 if e is InputEventScreenTouch and e.pressed:
  steer(e.position,true)
 elif e is InputEventScreenDrag:
  steer(e.position,false)
 elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
  steer(e.position,true)
 elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
  steer(e.position,false)
 elif e is InputEventKey and e.pressed and not e.echo:
  if not playing or b.result != "":
   steer(Vector2.ZERO,true)
   return
  match e.keycode:
   KEY_SPACE: b.activate()
   KEY_LEFT, KEY_A: b.lane=maxi(0,b.lane-1)
   KEY_RIGHT, KEY_D: b.lane=mini(2,b.lane+1)

func label(cx, y, text, size=20, color=Color.WHITE):
 draw_string(ThemeDB.fallback_font,Vector2(cx-260,y),str(text),HORIZONTAL_ALIGNMENT_CENTER,520,size,color)

func dot(p, r, color):
 draw_circle(p+Vector2(0,3),r+1,INK)
 draw_circle(p,r,color)
 draw_circle(p-Vector2(r*.25,r*.35),r*.45,color.lightened(.35))

func _draw():
 draw_rect(Rect2(0,0,540,960),INK)
 for i in 3:
  var left := 180*i
  draw_rect(Rect2(left+5,95,170,764),Color("29455b") if i==b.lane else Color("192f44"))
  for j in 16:
   draw_line(Vector2(left+6,110+j*47),Vector2(left+174,110+j*47),Color("ffffff0e"),2)
  label(left+90,654,["RECRUIT","DEFEND","CACHE"][i],16,BLUE if i==b.lane else Color("96a9c1"))
 for i in [0,2]:
  var cx = 90+i*180
  var tint := BLUE if i==0 else GOLD
  draw_rect(Rect2(cx-65,275,130,100),INK)
  draw_rect(Rect2(cx-65,275,130,100),tint,false,3)
  label(cx,321,"FULL" if b.recruits==256 else ("+1" if i==0 else b.reward()),30,tint)
  label(cx,354,"DEFEND" if b.recruits==256 else str(b.small_hp if i==0 else b.cache_hp)+" HP",17)
 for i in range(b.threats.size()-1,-1,-1):
  var offset = ((i+b.kills)*67)%149-74
  dot(Vector2(270+offset,b.threats[i]),5,RED)
 if b.boss>0:
  dot(Vector2(270,b.boss_y),45,RED)
  label(270,b.boss_y+6,int(b.boss),20,INK)
 draw_line(Vector2(5,710),Vector2(535,710),RED,2)
 if b.flash>0:
  var aim = 90+180*b.fired_lane
  for i in mini(b.recruits+1,14):
   var offset = sin(i*17.2)
   draw_line(Vector2(x+offset*49,718),Vector2(aim+offset*24,b.target),GOLD if b.boost>0 else BLUE,2)
 for i in b.recruits:
  dot(Vector2(x+((i*7)%16-7.5)*10,750+int(i/16)*6.5),3.3,BLUE)
 dot(Vector2(x,714),21,GOLD)
 label(x,721,"V",20,INK)
 draw_rect(Rect2(0,0,540,95),INK)
 label(270,31,"BREAKWATER   /   %02ds" % int(b.time),16,GOLD)
 label(270,70,"VEGA  %d/5       SQUAD  %d       KILLS  %d" % [b.health,b.recruits,b.kills],19)
 draw_rect(Rect2(15,876,510,67),Color("2b405a"))
 draw_rect(Rect2(15,876,510*b.charge,67),Color("28647e") if b.charge<1 else Color("aa541a"))
 label(270,917,"OVERDRIVE  •  3×" if b.boost>0 else ("TAP FOR OVERDRIVE" if b.charge>=1 else "OVERDRIVE  %d%%" % int(b.charge*100)),22)
 if not playing or b.result!="":
  draw_rect(Rect2(0,395,540,221),INK)
  label(270,447,b.result if playing else "OPERATION BREAKWATER",29,GOLD)
  label(270,492,"Drag to aim  •  Center stops the horde",21)
  label(270,529,"Shoot side targets to grow your squad",20)
  label(270,581,"TAP TO RETRY" if playing else "TAP TO START",20,BLUE)
