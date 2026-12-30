extends SceneTree

func _init():
 var host:=Node3D.new()
 var queen=load("res://stage/queen.gd").new(host)
 var mesh:ArrayMesh=queen.body.mesh
 var unit:float=queen.paint.get_shader_parameter("unit")
 var skin:Texture2D=queen.paint.get_shader_parameter("skin")
 if mesh.get_surface_count()!=1 or mesh.surface_get_array_len(0)<=0 or not skin or unit<=0:
  quit(1)
  return
 print("BBAUDIT ",mesh.surface_get_array_len(0)," ",mesh.surface_get_array_index_len(0)," ",unit," ",skin.resource_path)
 mesh.surface_set_material(0,null)
 mesh.set_meta("unit",unit)
 mesh.set_meta("skin",skin)
 var result:=ResourceSaver.save(mesh,"res://stage/queen_cache.res")
 host.free()
 quit(result)
