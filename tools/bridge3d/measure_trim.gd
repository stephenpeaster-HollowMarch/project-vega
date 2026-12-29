extends SceneTree

# Measure the alpha bounds at staging time so Web never reads an atlas back
# from the GPU. Preserve the same gutter and alignment as the runtime path.
func _init():
 var image:=Image.load_from_file(OS.get_cmdline_user_args()[0])
 if not image or image.is_empty():
  quit(1)
  return
 print("raider_trim=",maxi(0,image.get_used_rect().position.y-16) & ~15)
 quit()
