extends Node2D

signal deploy
signal practice
var practice_enabled:=false
const PRACTICE=Rect2(278,765,210,62)
signal commanders
signal leveled(value:int)
var level:=1
static func chip(i:int)->Rect2: return Rect2(52+148*i,842,140,46)
const ART = preload("res://assets/vega-menu.png")
const TYPE = preload("res://assets/barlow/BarlowCondensed-BlackItalic.ttf")
const DARK = Color("0a101e")
const WARM = Color("ffbd45")
const START = Rect2(52,668,436,82)
const CHOOSE = Rect2(52,765,436,62)
const THEMES = ["SUNSET", "NIGHT OPS", "POP ART"]
var theme_index := 0

func change(step:int):
 theme_index = posmod(theme_index+step,3)
 queue_redraw()

func handle(e):
 if e is InputEventKey and e.pressed and not e.echo:
  match e.keycode:
   KEY_LEFT, KEY_A: change(-1)
   KEY_RIGHT, KEY_D: change(1)
   KEY_ENTER, KEY_SPACE: deploy.emit()
   KEY_W:
    if practice_enabled: practice.emit()
   KEY_TAB, KEY_1, KEY_2: commanders.emit()
 elif (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT)) and e.pressed:
  if START.has_point(e.position): deploy.emit()
  elif practice_enabled and PRACTICE.has_point(e.position): practice.emit()
  elif CHOOSE.has_point(e.position) and (not practice_enabled or e.position.x<278): commanders.emit()
  elif e.position.y>=842 and e.position.y<888:
   for i in 3:
    if chip(i).has_point(e.position): leveled.emit(i)
  elif Rect2(40,894,460,56).has_point(e.position): change(-1 if e.position.x<270 else 1)

func caption(y:int, text:String, size:int, color:Color):
 draw_string(TYPE,Vector2(0,y),text,HORIZONTAL_ALIGNMENT_CENTER,540,size,color)

func _draw():
 draw_texture_rect_region(ART,Rect2(0,0,540,960),Rect2(14+theme_index*557,0,529,941))
 for i in 420:
  draw_rect(Rect2(0,540+i,540,1),Color(DARK,smoothstep(0,360,i)))
 var logo := "BULLET BELLES"
 for offset in [8,0]:
  draw_string_outline(TYPE,Vector2(0,97+offset),logo,HORIZONTAL_ALIGNMENT_CENTER,540,87,14,DARK)
  caption(97+offset,logo,87,Color("f04c24") if offset else Color("fff3d9"))
 draw_rect(Rect2(158,596,224,2),WARM)
 caption(633,"01   /   OPERATION BREAKWATER",25,Color.WHITE)
 draw_rect(START,WARM)
 caption(722,"PLAY AS VEGA   »",41,DARK)
 var choose:=Rect2(52,765,210,62) if practice_enabled else CHOOSE
 draw_rect(choose,Color("101827ed"))
 draw_rect(choose,Color("adbbca"),false,2)
 draw_string(TYPE,Vector2(choose.position.x,806),"CHOOSE COMMANDER",HORIZONTAL_ALIGNMENT_CENTER,choose.size.x,21 if practice_enabled else 27,Color.WHITE)
 if practice_enabled:
  draw_rect(PRACTICE,Color("082538f5"))
  draw_rect(PRACTICE,Color("66dfff"),false,2)
  draw_string(TYPE,Vector2(PRACTICE.position.x,806),"WAVE 2 PRACTICE",HORIZONTAL_ALIGNMENT_CENTER,PRACTICE.size.x,24,Color("66dfff"))

 for i in 3:
  var box:=chip(i)
  var tint:Color=[Color("7ee6a1"),WARM,Color("ff5366")][i]
  draw_rect(box,tint if i==level else Color("101827ed"))
  draw_rect(box,tint,false,2)
  draw_string(TYPE,Vector2(box.position.x,box.position.y+33),["EASY","MEDIUM","HARD"][i],HORIZONTAL_ALIGNMENT_CENTER,box.size.x,26,DARK if i==level else tint)
 caption(930,"ART  0%d    /    %s" % [theme_index+1,THEMES[theme_index]],21,Color("dce5f1"))
 for side in [-1,1]:
  var p := Vector2(270+side*138,923)
  draw_polyline(PackedVector2Array([p+Vector2(-side*8,-9),p,p+Vector2(-side*8,9)]),WARM,3,true)
