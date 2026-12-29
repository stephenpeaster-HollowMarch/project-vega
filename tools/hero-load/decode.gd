extends Node2D

# Disposable Web microbenchmark. No artwork is written or transmitted.
@export var save_records:=false

func _ready():
 await get_tree().process_frame
 var bench=JavaScriptBridge.get_interface("heroBench")
 for hero in ["vega","nyx"]:
  for page in ["play","scene","bare"]:
   var path="res://stage/%s_%s.png"%[hero,page]
   if not await check(path,bench):
    print("CPU FAIL ",path)
    return
 print("CPU DONE")

func check(path:String,bench)->bool:
 var config:=ConfigFile.new()
 if config.load(path+".import")!=OK: return false
 var start:=Time.get_ticks_usec()
 var texture=load(path)
 var loaded:=Time.get_ticks_usec()
 if not texture: return false
 var upload=bench.take()
 var t:=Time.get_ticks_usec()
 var file:=FileAccess.open(config.get_value("remap","path"),FileAccess.READ)
 if not file or file.get_buffer(4).get_string_from_ascii()!="GST2": return false
 file.seek(52)
 var size:=file.get_32()
 if size!=file.get_length()-56: return false
 var data:=file.get_buffer(size)
 if data.slice(8,16).get_string_from_ascii()!="WEBPVP8L": return false
 var read:=Time.get_ticks_usec()
 var reference:=Image.new()
 if reference.load_webp_from_buffer(data)!=OK: return false
 var decoded:=Time.get_ticks_usec()
 if reference.get_format()!=Image.FORMAT_RGBA8: return false
 var sent:=Time.get_ticks_usec()
 JavaScriptBridge.eval("window.heroBench.decode(FS,%d)"%size)
 var submitted:=Time.get_ticks_usec()
 var frames:=0
 while not bench.ready:
  await get_tree().process_frame
  frames+=1
  if Time.get_ticks_usec()-sent>10000000: return false
 if not bench.pixels: return false
 var received:=Time.get_ticks_usec()
 var pixels:=JavaScriptBridge.js_buffer_to_packed_byte_array(bench.pixels)
 var image:=Image.create_from_data(texture.get_width(),texture.get_height(),false,Image.FORMAT_RGBA8,pixels)
 var copied:=Time.get_ticks_usec()
 if not image or pixels!=reference.get_data():
  print("CPU mismatch ",pixels.size()," ",reference.get_data().size()," ",hash(pixels)," ",hash(reference.get_data()))
  return false
 var before:=Time.get_ticks_usec()
 var candidate:=ImageTexture.create_from_image(image)
 var after:=Time.get_ticks_usec()
 if not candidate: return false
 print("CPU sample ",JSON.stringify([path,loaded-start,upload,read-t,decoded-read,submitted-sent,bench.elapsed,frames,copied-received,after-before,bench.take()]))
 bench.pixels=null
 return true
