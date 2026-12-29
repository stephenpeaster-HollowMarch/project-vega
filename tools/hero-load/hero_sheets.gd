extends SceneTree

# Run with -s tests/hero_sheets.gd in the staged 3D project.
const Game=preload("res://src/main.gd")

func _init(): call_deferred("run")

func run():
 var game=Game.new()
 root.add_child(game)
 game.set_physics_process(false)
 game.set_process(false)
 var stage=game.battlefield
 stage.sync(game.b,game.x,game.formation)
 assert(stage.film.sheets.size()==1 and stage.nyx_film.sheets.is_empty())
 assert(not ResourceLoader.has_cached("res://stage/vega_scene.png"))
 var first:={}
 for pilot in [1,0,1,0]:
  game.arcade.hero=pilot
  game.play_again()
  stage.sync(game.b,game.x,game.formation)
  var film=stage.film if pilot==0 else stage.nyx_film
  assert(film.sheets.size()==2 and film.bare_sheet!=null)
  assert(film.paint.get_shader_parameter("sheet")==film.bare_sheet)
  if first.is_empty(): assert(not ResourceLoader.has_cached("res://stage/vega_scene.png"))
  if first.has(pilot): assert(first[pilot]==film.sheets[1].get_instance_id())
  first[pilot]=film.sheets[1].get_instance_id()
  film.bare=false
  film.pose(.1,0,0,0,-1,-1,.1)
  assert(film.bare_sheet==null)
  for clip in film.clips:
   film.show_frame(clip,0)
   var page:int=film.clips[clip].page
   var suffix=["play","scene","bare"][page]
   var sheet=film.paint.get_shader_parameter("sheet")
   assert(sheet.resource_path=="res://stage/%s_%s.png"%[film.who,suffix])
  game.go_to_menu()
  stage.sync(game.b,game.x,game.formation)
 game.free()
 await create_timer(.6).timeout
 print("Passed cabinet, Nyx-first deployment, damage, all clips and repeat swaps.")
 quit()
