extends Node2D

const Game=preload("res://src/main.gd")
const ATLAS="res://stage/turns.png"
@export var save_records:=true
var atlas:ImageTexture

func now()->int:
 return int(JavaScriptBridge.eval("performance.now()"))

func _ready():
 var entry:=now()
 var bench=JavaScriptBridge.get_interface("turnBench")
 var frames:=0
 if bench.mode=="control":
  for i in int(bench.frames):
   await get_tree().process_frame
   frames+=1
 elif bench.mode!="baseline":
  while not bench.ready and now()-entry<5000:
   await get_tree().process_frame
   frames+=1
  if not bench.ready or bench.failed:
   print("CPU FAIL decoder")
   return
  var received:=now()
  var pixels:=JavaScriptBridge.js_buffer_to_packed_byte_array(bench.pixels)
  bench.pixels=null
  var copied:=now()
  if bench.mode=="validate":
   print("CPU DONE exact RGBA" if matches_reference(pixels) else "CPU FAIL bytes")
   return
  atlas=ImageTexture.create_from_image(Image.create_from_data(4096,3840,false,Image.FORMAT_RGBA8,pixels))
  atlas.take_over_path(ATLAS)
  pixels.clear()
  print("CPU worker callback=",bench.callback," wait=",received-entry," copy=",copied-received," texture=",now()-copied)
 var construct:=now()
 var game=Game.new()
 game.save_records=save_records
 add_child(game)
 var loaded:=now()
 if not game.battlefield or game.battlefield.goods_paint.get_shader_parameter("turns")!=load(ATLAS) or (atlas and atlas!=load(ATLAS)):
  print("CPU FAIL binding")
  return
 await RenderingServer.frame_post_draw
 print("CPU DONE ",bench.mode," pack=",bench.start," entry=",entry," frames=",frames," construct=",construct," loaded=",loaded," draw=",now())

func matches_reference(pixels:PackedByteArray)->bool:
 var config:=ConfigFile.new()
 if config.load(ATLAS+".import")!=OK: return false
 var file:=FileAccess.open(config.get_value("remap","path"),FileAccess.READ)
 if not file: return false
 file.seek(56)
 var ref:=Image.new()
 return ref.load_webp_from_buffer(file.get_buffer(file.get_length()-56))==OK and ref.get_size()==Vector2i(4096,3840) and ref.get_format()==Image.FORMAT_RGBA8 and pixels==ref.get_data()
