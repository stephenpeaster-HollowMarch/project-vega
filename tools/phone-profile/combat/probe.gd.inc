extends Node2D

const Battle=preload("res://src/battle.gd")
var formation=preload("res://src/formation.gd").new()
var stage

func _ready():
 seed(508)
 stage=load("res://stage/bridge.gd").new()
 add_child(stage)
 stage.get_ready(0)
 for i in 20: formation.follow(270,60)
 var b=Battle.new(Battle.Hero.VEGA,true)
 b.recruits=60
 b.time=20
 b.fierce=true
 b.hive=true
 b.yard=true
 for i in 6:
  stage.sync(b,270,formation)
  await RenderingServer.frame_post_draw
 JavaScriptBridge.eval("window.beginCombat()")
 for i in 1800:
  if JavaScriptBridge.eval("window.combatReady"): break
  await get_tree().process_frame
 for wave in 3:
  b.stage=wave
  b.boss_max=100000
  b.boss=b.boss_max
  b.boss_y=420
  b.boss_at=b.time
  for age in [.2,1.0,4.0]:
   b.time=b.boss_at+age
   JavaScriptBridge.eval("window.beforePose()")
   stage.sync(b,270,formation)
   await RenderingServer.frame_post_draw
   JavaScriptBridge.eval("window.afterPose()")
 print("BBDONE")
