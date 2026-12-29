@tool
extends EditorScenePostImport

# Only used by the film-backed bridge stage. Keep Godot's bone hierarchy,
# rest transforms and animations. The hidden meshes have no draw calls.
func _post_import(scene:Node) -> Object:
 var meshes:=scene.find_children("*","MeshInstance3D",true,false)
 if meshes.is_empty() or scene.find_children("*","Skeleton3D",true,false).size()!=1:
  push_error("Unexpected commander skeleton")
  return null
 for part in meshes:
  if part.get_child_count()!=0:
   push_error("Cannot strip a non-leaf mesh")
   return null
 for part in meshes:
  part.free()
 scene.set_meta("film_rig_only",true)
 return scene
