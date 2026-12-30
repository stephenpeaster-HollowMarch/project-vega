extends Node

var held: Array = []

func _ready():
 await RenderingServer.frame_post_draw
 for name in ["raiders", "allies"]:
  var source: Texture2D = load("res://stage/"+name+".png")
  var image := source.get_image()
  var trim := 0 if name=="allies" else maxi(0,image.get_used_rect().position.y-16) & ~15
  if image.has_mipmaps() or image.generate_mipmaps()!=OK:
   print("BBFAIL baseline")
   return
  JavaScriptBridge.eval("window.beginLevels()")
  held.append(ImageTexture.create_from_image(image))
  await RenderingServer.frame_post_draw
  JavaScriptBridge.eval("window.nextLevels()")
  var candidate: Texture2D = load("res://baked/"+name+".png")
  held.append(candidate)
  await RenderingServer.frame_post_draw
  var result = JSON.parse_string(JavaScriptBridge.eval("window.endLevels()"))
  var base := candidate.get_image()
  var baked_trim := 0 if name=="allies" else maxi(0,base.get_used_rect().position.y-16) & ~15
  print("BBROW ",JSON.stringify([name,trim,baked_trim,image.get_mipmap_count()+1,result]))
 print("BBDONE")
