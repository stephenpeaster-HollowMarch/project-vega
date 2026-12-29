extends SceneTree
const Drop=preload("res://stage/drop.gd")
const Battle=preload("res://src/battle.gd")

func _init():
 var parent=Node3D.new()
 var spot:=Vector3(1,2,3)
 var hand:=Vector3(3,2,1)
 for hero in [Battle.Hero.VEGA,Battle.Hero.NYX]:
  var run=Battle.new(hero,true)
  run.open_run(true)
  var reference=Drop.new(parent,null)
  reference.sync(run,spot,hand)
  for stop in 5:
   var test=Drop.new(parent,null)
   var menu=Battle.new()
   for frame in stop+1:
    test.sync(menu,spot,hand)
    test.prewarm(3-frame,spot)
   assert(test.loaded==-1)
   if stop==4: assert(not (test.gun.visible or test.dark.visible or test.pool.visible))
   test.sync(run,spot,hand)
   for key in ["pool","dark","gun"]:
    assert(test[key].visible==reference[key].visible)
    assert(test[key].transform==reference[key].transform)
   assert(test.paint.get_shader_parameter("sheet")==reference.paint.get_shader_parameter("sheet"))
 parent.free()
 print("Passed both commanders at all five cabinet interruption points.")
 quit()
