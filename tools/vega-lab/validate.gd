extends SceneTree

func _init():
 for file in OS.get_cmdline_user_args():
  var doc = GLTFDocument.new()
  var state = GLTFState.new()
  if doc.append_from_file(file,state) != OK or state.get_meshes().is_empty():
   quit(1)
   return
  var instance = doc.generate_scene(state)
  print(file, " imported ", state.get_meshes().size(), " meshes, ",state.get_nodes().size()," nodes")
  instance.free()
 quit()
