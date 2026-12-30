extends SceneTree
const Arms=preload("res://src/arms.gd")

func _init():
 for texture in [Arms.SHEET,Arms.JET]:
  var image:Image=texture.get_image()
  if image==null or image.is_empty():
   push_error("Missing weapon sheet")
   quit(1)
   return
  print("SHEET ",texture.resource_path," ",image.get_size()," ",image.get_format(),
   " mips ",image.get_mipmap_count()," bytes ",image.get_data_size())
 quit()
