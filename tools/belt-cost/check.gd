extends Node2D
@export var save_records:=false
const Bridge=preload("res://stage/bridge.gd")
const Battle=preload("res://src/battle.gd")
var s
var b=Battle.new(0,true)

func _ready():
 b.stage=1
 b.fierce=true
 b.belt=Battle.Conveyor.new()
 s=Bridge.new()
 add_child(s)
 for child in s.get_children():
  if child is Node3D and child!=s.cam and child!=s.supplies: child.hide()
 for child in s.supplies.get_children():
  if child is Node3D:
   child.visible=child is MultiMeshInstance3D and child.multimesh in [s.goods,s.beams]
 s.show_goods=true
 for i in 5: await RenderingServer.frame_post_draw
 for step in range(-3,24):
  var t:=30.0+step*.13
  var x:float=[270,90,450][(step+3)%3]
  s.follow(x,1)
  for j in 3:
   var mode:=(j+step/3+3)%3
   for lane in [0,2]:
    for i in 10:
     var item=b.belt.tracks[lane][i]
     item.effect=[1,5,8,10,24][i%5]
     item.gem=mode==2
     item.hp=20
     item.maximum=20
     item.y=Battle.Conveyor.position_at(i,t)
   var start:=Time.get_ticks_usec()
   for rep in 8: s.scroll_supplies(t,0,b.belt)
   var cpu:=Time.get_ticks_usec()-start
   s.supplies.visible=mode!=0
   start=Time.get_ticks_usec()
   await RenderingServer.frame_post_draw
   var image:=get_viewport().get_texture().get_image()
   var us:=Time.get_ticks_usec()-start
   if step>=0:
    print("CPU belt ",JSON.stringify([step,mode,x,s.goods.visible_instance_count,s.beams.visible_instance_count,cpu,us,hash(image.get_data())]))
 s.supplies.hide()
 await sweep()
 print("CPU DONE")

func sweep():
 s.follow(270,1)
 var player:=VideoStreamPlayer.new()
 player.stream=load("res://stage/sword_sweep.ogv")
 player.volume_db=-80
 player.modulate=Color(1,1,1,0)
 add_child(player)
 player.play()
 for i in 300:
  await get_tree().process_frame
  if player.stream_position>=1.48: break
 player.paused=true
 print("CPU frozen ",player.stream_position)
 var edge=s.sword.edge
 var ink=s.sword.edge_paint
 var clip:Dictionary=s.sword.clips.sweep
 var row:=lerpf(500,706,.85)
 var tall:float=496.5/s.pixels(row)
 edge.position=s.world(270,row)
 ink.set_shader_parameter("box",Vector4(clip.left*tall,(clip.top-clip.high)*tall,clip.wide*tall,clip.high*tall))
 ink.set_shader_parameter("film",player.get_video_texture())
 ink.set_shader_parameter("plain",player.get_video_texture())
 ink.set_shader_parameter("over",1.0)
 for step in range(-2,16):
  for j in 2:
   edge.visible=(step+2+j)%2==0
   var start:=Time.get_ticks_usec()
   await RenderingServer.frame_post_draw
   var image:=get_viewport().get_texture().get_image()
   var us:=Time.get_ticks_usec()-start
   if step>=0: print("CPU edge ",JSON.stringify([step,edge.visible,us,hash(image.get_data())]))
 player.stop()
