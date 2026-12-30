extends Node2D

var retained: Array[Texture2D]=[]

func memory():
 return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)

func _ready():
 var sprite:=Sprite2D.new()
 sprite.position=Vector2(100,100)
 sprite.scale=Vector2(.08,.08)
 add_child(sprite)
 for i in 8: await RenderingServer.frame_post_draw
 var names=JSON.parse_string(JavaScriptBridge.eval("JSON.stringify(window.sheetOrder)"))
 for key in names:
  var path:String="res://stage/"+key+".png"
  if ResourceLoader.has_cached(path):
   print("BBFAIL already cached ",key)
   return
  for i in 4: await RenderingServer.frame_post_draw
  var before:int=memory()
  JavaScriptBridge.eval("window.sheetBegin()")
  var start:=Time.get_ticks_usec()
  var tex=load(path)
  var cold:=Time.get_ticks_usec()-start
  retained.append(tex)
  var cached_start:=Time.get_ticks_usec()
  var again=load(path)
  var warm:=Time.get_ticks_usec()-cached_start
  if tex!=again:
   print("BBFAIL cache ",key)
   return
  sprite.texture=tex
  await RenderingServer.frame_post_draw
  var first:=Time.get_ticks_usec()-start
  var info=JSON.parse_string(JavaScriptBridge.eval("window.sheetEnd()"))
  for i in 3: await RenderingServer.frame_post_draw
  print("BBROW ",JSON.stringify([key,tex.get_width(),tex.get_height(),memory()-before,cold,warm,first,info]))
 print("BBDONE")
