extends "res://stage/check.gd"

# One selection per trial. Keep the normal synchronous path for any page
# still missing when the player deploys.
var warming:=false
var pending:=[]
var hits:=0

func sample_opening():
 super.sample_opening()
 if not warming and phase=="select":
  warming=true
  warm_pages()
 if playing and not pending.is_empty():
  print("CPU pages ",hits)
  pending.clear()

func warm_pages():
 var bench=JavaScriptBridge.get_interface("heroBench")
 var who=["vega","nyx"][pilot]
 for page in ["play","scene","bare"]:
  var path="res://stage/%s_%s.png"%[who,page]
  if ResourceLoader.has_cached(path): continue
  var config:=ConfigFile.new()
  if config.load(path+".import")!=OK: return
  var file:=FileAccess.open(config.get_value("remap","path"),FileAccess.READ)
  if not file: return
  file.seek(40)
  var width:=file.get_16()
  var height:=file.get_16()
  file.seek(52)
  var size:=file.get_32()
  if size!=file.get_length()-56: return
  JavaScriptBridge.eval("window.heroBench.decode(FS,%d)"%size)
  while not bench.ready:
   await get_tree().process_frame
  var pixels:=JavaScriptBridge.js_buffer_to_packed_byte_array(bench.pixels)
  bench.pixels=null
  if playing or arcade.hero!=pilot or ResourceLoader.has_cached(path): return
  if pixels.size()!=width*height*4: return
  var image:=Image.create_from_data(width,height,false,Image.FORMAT_RGBA8,pixels)
  var texture:=ImageTexture.create_from_image(image)
  texture.take_over_path(path)
  pending.append(texture)
  hits+=1
