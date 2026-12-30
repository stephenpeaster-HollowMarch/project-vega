extends Node2D

const Battle=preload("res://src/battle.gd")
const DT=1.0/60
var formation=preload("res://src/formation.gd").new()
var well=preload("res://src/well.gd").new()

func _ready():
 var stage=load("res://stage/bridge.gd").new()
 add_child(stage)
 stage.get_ready(1)
 add_child(well)
 var arcade=preload("res://src/arcade.gd").new()
 well.bolts.soft=arcade.soft
 add_child(well.bolts)
 for i in 20: formation.follow(270,60)
 var b=setup(Battle)
 fill(b,420)
 for i in 6:
  stage.sync(b,270,formation)
  await RenderingServer.frame_post_draw
 var x=270.0
 for f in range(-60,472):
  if f==0:
   fill(b,420)
   b.recruits=60
   b.charge=1
  var count=b.alive()
  JavaScriptBridge.eval("window.startFrame()")
  var t=Time.get_ticks_usec()
  if f==0: b.activate()
  b.tick(DT)
  var u=Time.get_ticks_usec()
  formation.follow(x,b.recruits)
  stage.sync(b,x,formation)
  var v=Time.get_ticks_usec()
  well.show_for(b,stage,stage.on_glass(stage.muzzle_world(x,b.hero)),true,stage.goods_shapes(b) if b.well_open() else {},stage.marks_from() if b.well_open() else 2000.0,stage.on_glass(stage.actor_world(x,formation.row)+Vector3.UP*2.4))
  var w=Time.get_ticks_usec()
  await RenderingServer.frame_post_draw
  JavaScriptBridge.eval("window.finishFrame(%s)"%JSON.stringify([f,count,b.alive(),b.recruits,u-t,v-u,w-v,well.visible,b.blast_at==b.time]))
 arcade.free()
 print("BBDONE")
