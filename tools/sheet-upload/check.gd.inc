extends Node2D

func _ready():
 for i in 8: await RenderingServer.frame_post_draw
 var paths:=["res://stage/ash.png","res://stage/flame.png","res://stage/tongues.png"]
 for path in paths:
  if ResourceLoader.has_cached(path):
   print("BBFAIL unexpected preload ",path)
   return
 JavaScriptBridge.eval("window.sheetBegin()")
 var bridge=load("res://stage/bridge.gd")
 if not bridge:
  print("BBFAIL bridge")
  return
 for path in paths:
  if not ResourceLoader.has_cached(path):
   print("BBFAIL missing preload ",path)
   return
 await RenderingServer.frame_post_draw
 print("BBROW ",JavaScriptBridge.eval("window.sheetEnd()"))
 print("BBDONE")
