extends Node2D

const Battle=preload("res://src/battle.gd")
const DT=1.0/60
var dark=preload("res://src/dark_world.gd").new()

func _ready():
 var stage=load("res://stage/probe_bridge.gd").new()
 add_child(stage)
 stage.get_ready(0)
 add_child(dark)
 for run in 2:
  var formation=preload("res://src/formation.gd").new()
  for i in 20: formation.follow(270,60)
  var b=setup(Battle)
  fill(b,420)
  for i in 6:
   stage.sync(b,270,formation)
   await RenderingServer.frame_post_draw
  for f in range(-60,421):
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
   formation.follow(270,b.recruits)
   stage.sync(b,270,formation)
   var v=Time.get_ticks_usec()
   var on=b.boost>0
   dark.show_at(Battle.OVERDRIVE_TIME-b.boost,b.boost,stage.on_glass(stage.actor_world(270,formation.row)+Vector3.UP*2.4),stage.goods_shapes(b) if on else {},stage.marks_from() if on else 2000.0)
   var w=Time.get_ticks_usec()
   await RenderingServer.frame_post_draw
   var parts=[run,stage.surge_us,stage.swarm_us,stage.allies_us,stage.power.before.visible_instance_count+stage.power.behind.visible_instance_count]
   JavaScriptBridge.eval("window.finishFrame(%s)"%JSON.stringify([f,count,b.alive(),b.recruits,u-t,v-u,w-v,dark.visible,false,parts]))
 print("BBDONE")
