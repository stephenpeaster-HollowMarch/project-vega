extends Node2D
@export var save_records:=false
const FILES:=["march2","march3","troops"]
var held:Array[Texture2D]=[]

func memory()->Array:
 return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
  OS.get_static_memory_usage(),OS.get_static_memory_peak_usage()]

func _ready():
 var split:bool=JavaScriptBridge.get_interface("window").splitLoads
 if JavaScriptBridge.get_interface("window").measureRSS:
  print("CPU monitor")
  for i in 30: await RenderingServer.frame_post_draw
 for i in 15: await RenderingServer.frame_post_draw
 var baseline:=[]
 for i in 12:
  var t:=Time.get_ticks_usec()
  await RenderingServer.frame_post_draw
  baseline.append(Time.get_ticks_usec()-t)
 var before:=memory()
 var loads:=[]
 var frames:=[]
 var samples:=[]
 var started:=Time.get_ticks_usec()
 for name in FILES:
  var path:String="res://stage/"+name+".png"
  if ResourceLoader.has_cached(path):
   print("CPU FAIL cached ",name)
   return
  var begin:=Time.get_ticks_usec()
  var sheet:Texture2D=load(path)
  loads.append(Time.get_ticks_usec()-begin)
  if not sheet or sheet.get_size()!=(Vector2(2048,1024) if name=="troops" else Vector2(1536,256)):
   print("CPU FAIL sheet ",name)
   return
  held.append(sheet)
  if split or name==FILES.back():
   await RenderingServer.frame_post_draw
   frames.append(Time.get_ticks_usec()-started)
   for i in 5: await RenderingServer.frame_post_draw
   samples.append(memory())
   started=Time.get_ticks_usec()
 var troop_script=load("res://stage/troops.gd")
 if troop_script.MARCHES[1]!=held[0] or troop_script.MARCHES[2]!=held[1]:
  print("CPU FAIL resource identity")
  return
 var parent:=Node3D.new()
 add_child(parent)
 var troops=troop_script.new(parent,QuadMesh.new())
 for ink in troops.inks:
  if ink.get_shader_parameter("sheet")!=held[2]:
   print("CPU FAIL troop binding")
   return
 print("CPU result ",JSON.stringify([split,baseline,loads,frames,before,samples]))
 print("CPU DONE")
