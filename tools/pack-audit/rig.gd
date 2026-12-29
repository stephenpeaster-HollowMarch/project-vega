extends SceneTree

# Run on both disposable stages. Compare the complete trace byte for byte.
const Game=preload("res://src/main.gd")
const Battle=preload("res://src/battle.gd")

func _init():
 call_deferred("run")

func run():
 var game=Game.new()
 root.add_child(game)
 var scene=game.battlefield
 var file=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
 for pilot in 2:
  var runner=Game.Formation.new()
  var battle=Battle.new(pilot)
  var rig=scene.feet if pilot==0 else scene.nyx_feet
  var film=scene.film if pilot==0 else scene.nyx_film
  if "--film-rigs" in OS.get_cmdline_user_args():
   assert(rig.model.has_meta("film_rig_only"))
   assert(rig.model.find_children("*","MeshInstance3D",true,false).is_empty())
   assert(rig.paint.shader==null)
  var x:=270.0
  scene.sync(battle,x,runner)
  for goal in [76,464,270,76,460]:
   runner.goal=goal
   for frame in 60:
    battle.time+=1.0/60
    x=runner.run(x,1.0/60)
    scene.follow(x,1.0/60)
    scene.sync(battle,x,runner)
    assert(not rig.gun.visible)
    assert(not rig.model.visible)
    file.store_var([rig.gun.global_transform,scene.muzzle(x,pilot),film.quad.global_transform,
     film.tip,film.state,rig.spine.global_transform,rig.legs[0].foot.global_transform,
     rig.legs[1].foot.global_transform])
 file.close()
 print("600 rig samples")
 game.free()
 await create_timer(0.6).timeout
 quit()
