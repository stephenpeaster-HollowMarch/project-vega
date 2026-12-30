extends Node2D

var retained:=[]
var sprite:=Sprite2D.new()
var signs
var early:bool

func memory():
 return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)

func _ready():
 var camera:=Camera3D.new()
 add_child(camera)
 camera.position=Vector3(0,0,10)
 var world:=Node3D.new()
 add_child(world)
 signs=preload("res://stage/signs.gd").new(world)
 sprite.position=Vector2(200,300)
 sprite.scale=Vector2(.1,.1)
 add_child(sprite)
 early=JavaScriptBridge.eval("window.sheetOrder[0]===1")
 for i in 8: await RenderingServer.frame_post_draw
 if early:
  for key in ["stance","run"]: await sample(key,true)
 for key in ["stance","run"]: await sample(key,false)
 sprite.hide()
 for count in [0,6,24,24,6,0]:
  await bars(count)
 print("BBDONE")

func sample(key:String,title:bool):
 var path:="res://stage/vega_"+key+".png"
 var cached:=ResourceLoader.has_cached(path)
 for i in 4: await RenderingServer.frame_post_draw
 var before:int=memory()
 JavaScriptBridge.eval("window.trackStart()")
 var start:=Time.get_ticks_usec()
 var tex=load(path)
 var cpu:=Time.get_ticks_usec()-start
 if not cached: retained.append(tex)
 if not title: sprite.texture=tex
 await RenderingServer.frame_post_draw
 var draw:=Time.get_ticks_usec()-start
 var events=JSON.parse_string(JavaScriptBridge.eval("window.trackEnd()"))
 for i in 3: await RenderingServer.frame_post_draw
 print("BBROW ",JSON.stringify([key,early,title,cached,cpu,draw,memory()-before,events]))

func bars(count:int):
 var samples:=[]
 var last:=Time.get_ticks_usec()
 for tick in 16:
  var start:=Time.get_ticks_usec()
  signs.clear()
  for i in count:
   signs.bar(Vector3(-1.4+(i%2)*2.8,4.5-(i/2)*.72,0),34,.35,Vector2(2,.36),.5,0,Color.WHITE)
  var cpu:=Time.get_ticks_usec()-start
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec()
  if tick>=4:
   samples.append([cpu,now-last,signs.bars.visible_instance_count,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
  last=now
 print("BBROW ",JSON.stringify(["bars",count,samples]))
