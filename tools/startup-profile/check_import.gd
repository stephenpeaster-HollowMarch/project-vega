extends SceneTree

# Run in an otherwise unmodified disposable bridge prepared with BELLES_RIG_ONLY=1.
func _initialize(): run.call_deferred()

func run():
 var game=preload("res://src/main.gd").new()
 root.add_child(game)
 game.menu.deploy.emit()
 var scene=game.battlefield
 for who in 2:
  game.select(who)
  game.begin_run()
  var rig=scene.feet if who==0 else scene.nyx_feet
  var film=scene.film if who==0 else scene.nyx_film
  for t in [0.0,.45,1.1]:
   game.b.time=t
   scene.sync(game.b,270.0,game.formation)
   if rig.model.visible or not film.quad.is_visible_in_tree() or film.sheets.size()!=2:
    push_error("Unexpected commander display mode")
    quit(1)
    return
   for sheet in film.sheets:
    if not sheet or sheet.get_size().x<=0:
     push_error("Missing film sheet")
     quit(1)
     return
  for part in rig.model.find_children("*","MeshInstance3D",true,false):
   for surface in part.mesh.get_surface_count():
    var mat=part.mesh.surface_get_material(surface)
    if mat and (mat.albedo_texture or mat.normal_texture):
     push_error("Hidden model still holds textures")
     quit(1)
     return
 game.free()
 await create_timer(.6).timeout
 print("Both hidden rigs are texture-free and both commanders have their film sheets")
 quit()
