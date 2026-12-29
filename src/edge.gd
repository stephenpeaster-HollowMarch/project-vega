extends Node2D

# The rounded, darker edge of the cabinet's glass around the running game.
# Only a thin ring along the edges is drawn, never the middle of the screen,
# and only again when the screen changes, so it costs next to nothing.
const Tall:=preload("res://src/tall.gd")
const ROUND:=9.0 # higher is squarer
const STEPS:=72
const RINGS:=[[.80,0.0],[.88,.10],[.94,.30],[.985,.62],[1.01,.95],[1.35,1.0]]
var strength:=.7

func _draw():
 var half:=Vector2(270,480+Tall.spare)
 var points:=PackedVector2Array()
 var tints:=PackedColorArray()
 var order:=PackedInt32Array()
 for k in RINGS.size():
  for i in STEPS:
   var way:=Vector2.from_angle(TAU*i/STEPS)
   var far:float=RINGS[k][0]/pow(pow(absf(way.x),ROUND)+pow(absf(way.y),ROUND),1/ROUND)
   points.append(Vector2(270,480)+way*far*half)
   tints.append(Color(.010,.004,.030,RINGS[k][1]*(strength if RINGS[k][0]<1 else minf(1,strength*1.25))))
 for k in RINGS.size()-1:
  for i in STEPS:
   var a:=k*STEPS+i
   var b:=k*STEPS+(i+1)%STEPS
   order.append_array([a,b,a+STEPS,b,b+STEPS,a+STEPS])
 RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),order,points,tints)
