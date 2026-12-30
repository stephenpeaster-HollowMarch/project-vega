extends Node3D

func construct(key:String):
 var start:=Time.get_ticks_usec()
 var script=load("res://stage/"+key+".gd")
 var loaded:=Time.get_ticks_usec()
 var result=script.new(self)
 print("BBTIME ",key," ",loaded-start," ",Time.get_ticks_usec()-loaded)
 return result

# Only the optional breakdown trial loads texture dependencies explicitly.
func dependencies(key:String):
 var effects=load("res://stage/siege.gd").new(self)
 var begin:=Time.get_ticks_usec()
 var skin=load("res://stage/QUEEN_TEXTURE")
 var texture_done:=Time.get_ticks_usec()
 var queen=construct(key)
 var queen_done:=Time.get_ticks_usec()
 var sheet=load("res://stage/hive.png")
 var sheet_done:=Time.get_ticks_usec()
 var script=load("res://stage/hive.gd")
 var script_done:=Time.get_ticks_usec()
 var hive=script.new(self,effects,queen)
 var complete:=Time.get_ticks_usec()
 if queen.paint.get_shader_parameter("skin")!=skin or hive.node.material_override.get_shader_parameter("sheet")!=sheet:
  print("BBFAIL texture reuse")
 print("BBPART ",texture_done-begin," ",queen_done-texture_done," ",sheet_done-queen_done," ",script_done-sheet_done," ",complete-script_done)
 return queen

func _ready():
 var cached_first:bool=OS.has_feature("web") and JavaScriptBridge.eval("location.search==='?cache'")
 var key:="queen_cached" if cached_first else "queen"
 var a=dependencies(key) if OS.has_feature("web") and JavaScriptBridge.eval("window.breakdown === true") else construct(key)
 var b=construct("queen" if cached_first else "queen_cached")
 var original=b if cached_first else a
 var cached=a if cached_first else b
 var x:ArrayMesh=original.body.mesh
 var y:ArrayMesh=cached.body.mesh
 var ok:=x.get_surface_count()==1 and y.get_surface_count()==1 and x.get_aabb()==y.get_aabb()
 ok=ok and x.surface_get_format(0)==y.surface_get_format(0) and x.surface_get_primitive_type(0)==y.surface_get_primitive_type(0)
 var stock:=x.surface_get_arrays(0)
 var saved:=y.surface_get_arrays(0)
 for i in Mesh.ARRAY_MAX:
  if var_to_bytes(stock[i])!=var_to_bytes(saved[i]):
   print("BBFAIL array ",i)
   ok=false
 ok=ok and original.paint.shader==cached.paint.shader and cached.body.material_override==cached.paint
 ok=ok and original.paint.get_shader_parameter("skin")==cached.paint.get_shader_parameter("skin")
 ok=ok and original.paint.get_shader_parameter("unit")==cached.paint.get_shader_parameter("unit")
 ok=ok and original.body.extra_cull_margin==cached.body.extra_cull_margin and original.body.visible==cached.body.visible
 var second=construct("queen_cached")
 ok=ok and second.body.mesh==y and second.paint!=cached.paint
 print("BBCHECK ",ok," ",y.surface_get_array_len(0)," ",y.surface_get_array_index_len(0))
 if not OS.has_feature("web"): get_tree().quit(0 if ok else 1)
