extends "res://stage/render.gd"

var frames:=[]

func _ready():
 super._ready()
 if JavaScriptBridge.eval("window.pixelCheck===true"):
  arcade.set_process(false)
  RenderingServer.frame_post_draw.disconnect(sample_opening)
  RenderingServer.frame_post_draw.connect(compare)

func compare():
 var image:=get_viewport().get_texture().get_image()
 if image.is_empty():
  print("CPU FAIL readback")
  return
 frames.append(hash(image.get_data()))
 if frames.size()==6:
  print("CPU pixels ",JSON.stringify(frames))
  print("CPU DONE")
  RenderingServer.frame_post_draw.disconnect(compare)
 else: arcade._process(1.0/30)
