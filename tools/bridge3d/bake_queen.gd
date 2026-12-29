extends SceneTree
# Run only in the disposable stage, after texture import.
func _init():
 var parent:=Node3D.new()
 var actor=preload("res://stage/queen.gd").new(parent)
 var error:=ResourceSaver.save(actor.body.mesh,actor.BAKED,ResourceSaver.FLAG_COMPRESS)
 parent.free()
 quit(error)
