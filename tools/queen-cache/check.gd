extends Node3D

func construct(key:String):
 var start:=Time.get_ticks_usec()
 var script=load("res://stage/"+key+".gd")
 var loaded:=Time.get_ticks_usec()
 var result=script.new(self)
 print("BBTIME ",key," ",loaded-start," ",Time.get_ticks_usec()-loaded)
 return result

func _ready():
 var cached_first:bool=OS.has_feature("web") and JavaScriptBridge.eval("location.search==='?cache'")
 var a=construct("queen_cached" if cached_first else "queen")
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
