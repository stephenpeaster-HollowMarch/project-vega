extends SceneTree

const Sword=preload("res://stage/sword.gd")
const Battle=preload("res://src/battle.gd")

func _init():
 call_deferred("run")

func run():
 var parent:=Node3D.new()
 root.add_child(parent)
 var sword=Sword.new(parent)
 var b=Battle.new(0,true)
 b.second_wind=true
 b.go_down()
 for round_id in 2:
  for i in 5: sword.prepare(b)
  assert(sword.players.size()==5)
  b.time+=.05
  sword.show(b,Vector3.ZERO,10)
  assert(sword.quad.visible and sword.shown=="rise")
  var texture:WeakRef=weakref(sword.players.rise.get_video_texture())
  for key in ["film","plain"]:
   assert(sword.paint.get_shader_parameter(key)==texture.get_ref())
  sword.drop()
  sword.drop()
  await process_frame
  await process_frame
  assert(texture.get_ref()==null and not sword.quad.visible and sword.players.is_empty())
  print("Round ",round_id," retained=",texture.get_ref()!=null)
 parent.free()
 quit()
