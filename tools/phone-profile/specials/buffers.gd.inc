extends Node2D

const Battle=preload("res://src/battle.gd")
const DT=1.0/60
var dark=preload("res://src/dark_world.gd").new()
var well=preload("res://src/well.gd").new()

func _ready():
 var stage=load("res://stage/bridge.gd").new()
 add_child(stage)
 add_child(dark)
 add_child(well)
 var arcade=preload("res://src/arcade.gd").new()
 well.bolts.soft=arcade.soft
 add_child(well.bolts)
 var x=270.0
 for hero in [Battle.Hero.VEGA,Battle.Hero.NYX]:
  stage.get_ready(hero)
  var formation=preload("res://src/formation.gd").new()
  for i in 20: formation.follow(x,60)
  var b=setup(Battle)
  b.hero=hero
  fill(b,420)
  for i in 6:
   stage.sync(b,x,formation)
   await RenderingServer.frame_post_draw
  for f in range(-60,421 if hero==0 else 472):
   if f==0:
    fill(b,420)
    b.recruits=60
    b.charge=1
    b.activate()
   b.tick(DT)
   formation.follow(x,b.recruits)
   if f%6!=0 and f not in [1,159,160,161,299,300,301,350,351,352,471]: continue
   JavaScriptBridge.eval("window.startFrame()")
   stage.sync(b,x,formation)
   var on=hero==0 and b.boost>0
   var here=stage.on_glass(stage.actor_world(x,formation.row)+Vector3.UP*2.4)
   dark.show_at(Battle.OVERDRIVE_TIME-b.boost,b.boost if on else 0.0,here,stage.goods_shapes(b) if on else {},stage.marks_from() if on else 2000.0)
   well.show_for(b,stage,stage.on_glass(stage.muzzle_world(x,b.hero)),true,stage.goods_shapes(b) if b.well_open() else {},stage.marks_from() if b.well_open() else 2000.0,here)
   await RenderingServer.frame_post_draw
   var data=[hero,f,b.alive(),stage.swarm.visible_instance_count,stage.allies.visible_instance_count]
   for packed in stage.buffers.slice(0,2): data.append(Marshalls.raw_to_base64(packed.to_byte_array()))
   JavaScriptBridge.eval("window.endBuffers(%s)"%JSON.stringify(data))
 arcade.free()
 print("BBDONE")
