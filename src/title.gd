extends Node2D

signal deploy
signal commanders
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
   KEY_TAB, KEY_1, KEY_2: commanders.emit()
 elif (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT)) and e.pressed:
  if START.has_point(e.position): deploy.emit()
  elif CHOOSE.has_point(e.position): commanders.emit()
  elif Rect2(40,851,460,90).has_point(e.position): change(-1 if e.position.x<270 else 1)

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
 draw_rect(CHOOSE,Color("101827ed"))
 draw_rect(CHOOSE,Color("adbbca"),false,2)
 caption(806,"CHOOSE COMMANDER",27,Color.WHITE)
 caption(902,"ART  0%d    /    %s" % [theme_index+1,THEMES[theme_index]],21,Color("dce5f1"))
 for side in [-1,1]:
  var p := Vector2(270+side*138,895)
  draw_polyline(PackedVector2Array([p+Vector2(-side*8,-9),p,p+Vector2(-side*8,9)]),WARM,3,true)
