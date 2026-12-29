extends SceneTree
const Queen=preload("res://stage/queen.gd")
const Battle=preload("res://src/battle.gd")

func _init():
 var stage:=Node3D.new()
 var queen:=Queen.new(stage)
 var b:=Battle.new(Battle.Hero.NYX,true)
 b.advance_stage()
 b.boss=b.boss_max
 b.time=b.boss_at+15
 queen.pose(b,Vector3(4,0,5),1.7,8,3.4)
 var live:=queen.body.transform
 queen.fall(0)
 assert(queen.body.transform.is_equal_approx(live))
 queen.fall(.8)
 var target:=queen.body.transform
 assert(target.origin.y<live.origin.y and target.basis.get_scale().y<live.basis.get_scale().y)
 for fps in [15,30,60,120]:
  for frame in range(roundi(.8*fps)+1): queen.fall(float(frame)/fps)
  assert(queen.body.transform.is_equal_approx(target))
  queen.fall(.8)
  assert(queen.body.transform.is_equal_approx(target))
 queen.fall(.95)
 assert(not queen.body.visible)
 stage.free()
 print("Queen defeat pose matched at 15, 30, 60 and 120 draws per second and frozen redraw.")
 quit()
