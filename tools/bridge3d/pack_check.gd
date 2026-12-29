# Run from an empty project so local files cannot hide missing pack entries.
extends SceneTree

func _init():
 var folder:=OS.get_cmdline_user_args()[0]
 for part in ["core","wave2","wave3"]:
  if not ProjectSettings.load_resource_pack(folder.path_join(part+".pck")):
   quit(1)
   return
  for model in ["dreadnought_parts","queen","walker","runner","thresher"]:
   var path:String="res://stage/"+model+".glb"
   var expected:bool=model in ["dreadnought_parts","walker","runner"] or part=="wave3" or (part=="wave2" and model!="thresher")
   if ResourceLoader.exists(path)!=expected:
    push_error("Unexpected availability of "+model+" after "+part)
    quit(1)
    return
   if expected:
    var resource:=load(path) as PackedScene
    if not resource or not resource.can_instantiate():
     quit(1)
     return
    var actor:=resource.instantiate()
    var shape:MeshInstance3D=actor.find_children("*","MeshInstance3D",true,false)[0]
    var skin:=shape.mesh.surface_get_material(0) as BaseMaterial3D
    actor.free()
    if not skin or not skin.albedo_texture or skin.albedo_texture.get_width()<1:
     push_error("Missing skin for "+model)
     quit(1)
     return
  print("Verified ",part)
 quit()
