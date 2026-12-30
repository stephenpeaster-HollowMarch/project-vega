extends Node2D
@export var save_records:=false
const Bridge=preload("res://stage/bridge.gd")
const Stock=preload("res://stage/sword_edge.gdshader")
const Guard=preload("res://stage/guarded.gdshader")

func control(source:String)->Shader:
 var shader:=Shader.new()
 shader.code=Stock.code.split("void fragment()")[0]+"void fragment(){"+source+"}"
 return shader

func _ready():
 var s=Bridge.new()
 add_child(s)
 for child in s.get_children():
  if child is Node3D and child!=s.cam: child.hide()
 s.follow(270,1)
 var player:=VideoStreamPlayer.new()
 player.stream=load("res://stage/sword_sweep.ogv")
 player.volume_db=-80
 player.modulate=Color(1,1,1,0)
 add_child(player)
 var edge=s.sword.edge
 var clip:Dictionary=s.sword.clips.sweep
 var row:=lerpf(500,706,.85)
 var tall:float=496.5/s.pixels(row)
 edge.position=s.world(270,row)
 var box:=Vector4(clip.left*tall,(clip.top-clip.high)*tall,clip.wide*tall,clip.high*tall)
 var flat:="ALBEDO=vec3(0.5);"
 var materials:=[]
 for shader in [Stock,control(flat),control(flat+"ALPHA=0.5;"),control("ALBEDO=at_film(UV);ALPHA=0.5;"),Stock,Stock,Guard]:
  var ink:=ShaderMaterial.new()
  ink.shader=shader
  ink.render_priority=3
  materials.append(ink)
 player.play()
 for stage in 6:
  player.paused=false
  var target:=1.30+stage*.18
  for i in 300:
   await get_tree().process_frame
   if player.stream_position>=target: break
  player.paused=true
  for i in 3: await RenderingServer.frame_post_draw
  for i in materials.size():
   var ink=materials[i]
   ink.set_shader_parameter("box",box*.5 if i==4 else box)
   ink.set_shader_parameter("film",player.get_video_texture())
   ink.set_shader_parameter("plain",player.get_video_texture())
   ink.set_shader_parameter("over",.45 if stage==5 else 1.0)
  for rep in range(-2 if stage==0 else 0,4):
   var images:={}
   for j in 7:
    var mode:=(j+stage*4+rep+7)%7
    edge.visible=mode!=0
    edge.material_override=materials[mode]
    var start:=Time.get_ticks_usec()
    await RenderingServer.frame_post_draw
    var image:=get_viewport().get_texture().get_image()
    var us:=Time.get_ticks_usec()-start
    if rep>=0:
     var pixels:=image.get_data()
     images[mode]=pixels
     print("CPU sweep ",JSON.stringify([stage,rep,mode,us,hash(pixels),player.stream_position]))
   if rep>=0 and (images[5]!=images[6] or images[5].is_empty()):
    print("CPU FAIL pixel mismatch ",stage," ",rep)
    return
 player.stop()
 print("CPU DONE")
