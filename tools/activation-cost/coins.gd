extends Node2D
@export var save_records:=false
var paths:=[preload("res://src/before_payout.gd").new(),preload("res://src/after_payout.gd").new()]
var b=preload("res://src/battle.gd").new(0,true)
var reactions=preload("res://src/reactions.gd").new()
var index:=0
var elapsed:=-1

func _draw():
 var start:=Time.get_ticks_usec()
 paths[index].draw(self,b,Vector2(270,500),false)
 elapsed=Time.get_ticks_usec()-start

func _ready():
 b.shop=true
 b.time=30
 b.bonus_points=100000
 b.advance_stage()
 if b.ranks[-1]!=0:
  print("CPU FAIL rank")
  return
 for frame in range(-4,128):
  b.time=b.cleared_at+5.5+maxi(0,frame)/60.0
  var times:=[0,0]
  var first:=PackedByteArray()
  for step in 2:
   index=posmod(frame+step,2)
   elapsed=-1
   queue_redraw()
   await RenderingServer.frame_post_draw
   times[index]=elapsed
   var pixels:=get_viewport().get_texture().get_image().get_data()
   if elapsed<0 or pixels.is_empty() or (step==1 and pixels!=first):
    print("CPU FAIL mismatch ",frame)
    return
   first=pixels
  if frame>=0: print("CPU coin ",JSON.stringify(times))
 print("CPU DONE")
