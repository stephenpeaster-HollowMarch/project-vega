extends Node2D
@export var save_records:=false
const Arcade=preload("res://src/arcade.gd")
var a=Arcade.new()
var window

func now()->float:
 return Time.get_ticks_usec()/1000.0

func sample(p:VideoStreamPlayer,hold:bool):
 if hold:
  while not a.alive() and p.is_playing(): await RenderingServer.frame_post_draw
 p.paused=hold
 for i in 3: await RenderingServer.frame_post_draw
 var uploads:int=window.idleUploads
 var gaps:=[]
 var last:=now()
 var position:=p.stream_position
 var advances:=0
 var wraps:=0
 var covered:=0
 for i in 36:
  await RenderingServer.frame_post_draw
  var end:=now()
  gaps.append(end-last)
  last=end
  if p.stream_position>position: advances+=1
  if p.stream_position<position: wraps+=1
  position=p.stream_position
  if not a.alive(): covered+=1
  if not p.is_playing() or not a.showing_title() or a.idles[1-a.hero].is_playing() or not a.case.visible:
   print("CPU FAIL inactive cabinet ",[p.is_playing(),a.showing_title(),a.idles[1-a.hero].is_playing(),a.case.visible])
   return
 print("CPU sample ",JSON.stringify([a.hero,hold,int(window.idleUploads)-uploads,advances,wraps,covered,gaps]))

func _ready():
 window=JavaScriptBridge.get_interface("window")
 a.table=Arcade.Scores.new("")
 add_child(a)
 var first:=int(window.firstPilot)
 a.open_menu(first,1)
 for i in 24: await RenderingServer.frame_post_draw
 for slot in 2:
  var start:=now()
  if slot==0:
   a.picking=true
   a.came_at=a.clock
   a.greet(.45)
  else: a.swap()
  var play:=now()
  var p:VideoStreamPlayer=a.idles[a.hero]
  await RenderingServer.frame_post_draw
  var draw:=now()
  while not a.alive() and now()-start<8000:
   await RenderingServer.frame_post_draw
  if not a.alive() or p.get_video_texture().get_size()!=Vector2(576,1104):
   print("CPU FAIL playback")
   return
  print("CPU open ",JSON.stringify([a.hero,play-start,draw-start,now()-start]))
  while a.clock-a.chosen_at<1.3: await RenderingServer.frame_post_draw
  for hold in [slot==1,slot==0]:
   await sample(p,hold)
  p.paused=false
 a.close()
 if a.idles[0].is_playing() or a.idles[1].is_playing():
  print("CPU FAIL close")
  return
 print("CPU DONE")
