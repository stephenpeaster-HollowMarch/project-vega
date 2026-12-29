extends "res://stage/render.gd"

# Disposable test only. Exercise one existing material per hidden cabinet
# frame, with the same tiny placement as the bridge's existing prewarm.
var passes:=0

func _draw():
 super._draw()
 if passes>=6 or playing or not cabinet_menu or not menu.visible: return
 passes+=1
 if passes==1: return
 var stage=battlefield
 var point:Vector3=stage.world(270,600)
 if passes<=4:
  var part=[stage.drop.pool,stage.drop.dark,stage.drop.gun][passes-2]
  part.position=point
  part.scale=Vector3.ONE*.00001
  part.show()
 else:
  var batch=stage.goods if passes==5 else stage.beams
  batch.set_instance_transform(0,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.00001),point))
  batch.visible_instance_count=1

func _process(dt):
 super._process(dt)
 if passes<=6 and not playing and menu.visible:
  queue_redraw()
  if passes==6: passes+=1
