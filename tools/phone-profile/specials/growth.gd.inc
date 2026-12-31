extends Node2D

const Battle=preload("res://src/battle.gd")
const Formation=preload("res://src/formation.gd")

func _ready():
 var stage=load("res://stage/probe_bridge.gd").new()
 add_child(stage)
 var b=Battle.new(Battle.Hero.VEGA,true)
 b.drops=true
 b.fierce=true
 b.yard=true
 for i in 2: b.advance_stage()
 b.cleared_at=-60
 b.time=12
 b.stage_from=0
 b.recruits=256
 b.cores.arm=b.cores.FIRE
 b.cores.armed_at=b.time-1
 for i in 4: b.foes.burst(1,225+30*i,470+45*i,b.time-.18,false)
 var formation=Formation.new()
 for i in 20: formation.follow(270,b.recruits)
 stage.get_ready(0)
 var frame:=-1
 for count in [420,420,511,512,513,514,420,1024,1025,420]:
  b.threats.clear()
  for i in count: b.threats.append(695-i*.28)
  if frame<0:
   for i in 8:
    stage.sync(b,270,formation)
    await RenderingServer.frame_post_draw
  else:
   JavaScriptBridge.eval("window.startFrame()")
   stage.sync(b,270,formation)
   if b.alive()!=count or stage.ranks.multimesh!=stage.swarm or not stage.ranks.visible or not stage.jet.burning():
    print("BBFAIL growth ",frame)
    return
   await RenderingServer.frame_post_draw
   var data=[0,frame,b.alive(),stage.swarm.visible_instance_count,stage.allies.visible_instance_count]
   for packed in stage.buffers.slice(0,2): data.append(Marshalls.raw_to_base64(packed.to_byte_array()))
   JavaScriptBridge.eval("window.endGrowth(%s)"%JSON.stringify(data))
  frame+=1
 print("BBDONE")
