extends SceneTree

func _initialize():
 var verify := OS.get_cmdline_user_args().has("verify")
 var source := "res://stage/turns.png"
 var whole: Image = load(source).get_image() if verify else Image.load_from_file(source)
 var size := Vector2i(2048,1920)
 if whole.get_size()!=size*2 or whole.has_mipmaps():
  quit(1)
  return
 # Godot normally repairs transparent borders on import. Do it once across seams.
 if not verify:
  whole.fix_alpha_edges()
 for i in 4:
  var part := whole.get_region(Rect2i(Vector2i(i%2,i>>1)*size,size))
  var path := "res://stage/q%d.png"%i
  if verify:
   var tile: Image = load(path).get_image()
   if tile.get_format()!=part.get_format() or tile.get_size()!=size or tile.get_data()!=part.get_data():
    push_error("Imported texel mismatch "+path)
    quit(1)
    return
  elif part.save_png(path)!=OK:
   quit(1)
   return
 print("Quarter check passed, imported=",verify)
 quit()
