extends SceneTree
const Bridge=preload("res://stage/bridge.gd")

func _init():
 var rng:=RandomNumberGenerator.new()
 rng.seed=375
 var empty:=Rect2(0,0,-1,-1)
 var none:=Bridge.belt_limits(empty)
 assert(none.x>none.z and none.y>none.w)
 for trial in 500:
  var box:=empty
  var points:Array[Vector2]=[]
  for i in 20:
   var corner:=Vector2(rng.randf_range(-500,1100),rng.randf_range(-700,1800))
   var across:=Vector2(rng.randf_range(-250,250),rng.randf_range(-250,250))
   var down:=Vector2(rng.randf_range(-250,250),rng.randf_range(-250,250))
   box=Bridge.belt_box(box,corner,across,down)
   points.append_array([corner,corner+across,corner+down,corner+across+down])
  var limits:=Bridge.belt_limits(box)
  for point in points:
   assert(point.x>=limits.x and point.y>=limits.y and point.x<=limits.z and point.y<=limits.w)
 print("CPU 40000 corners passed")
 quit()
