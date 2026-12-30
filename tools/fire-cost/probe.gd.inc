extends Node2D

const Battle=preload("res://src/battle.gd")
const Formation=preload("res://src/formation.gd")
const COUNT:=2048

func _ready():
 var stage=load("res://stage/bridge.gd").new()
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
 for i in COUNT: b.threats.append(695-i*.28)
 var formation=Formation.new()
 for i in 20: formation.follow(270,b.recruits)
 stage.get_ready(0)
 var current=stage.jet
 var legacy_root:=Node3D.new()
 stage.add_child(legacy_root)
 var Jet=preload("res://stage/jet.gd")
 Jet.one_piece=false
 var legacy=Jet.new(legacy_root)
 Jet.one_piece=true
 # A/B: current with zero/four blasts. C/D: rolling with zero/four.
 for order in ["ABDC","BCAD","CDBA","DACB"]:
  for mode in order:
   var single:bool=mode in ["A","B"]
   var count:int=4 if mode in ["B","D"] else 0
   legacy_root.visible=not single
   if not single:
    current.stream.hide()
    current.node.hide()
    current.lick_batch.visible_instance_count=0
   stage.jet=current if single else legacy
   b.foes.blasts.clear()
   for i in count: b.foes.burst(1,225+30*i,470+45*i,b.time-.18,false)
   for i in 6:
    stage.siege.probe_count=0
    stage.sync(b,270,formation)
   if stage.siege.probe_count!=count or b.alive()!=COUNT or not stage.jet.burning() or not stage.ranks.visible or current.stream.visible!=single:
    print("BBFAIL scene ",mode," ",stage.siege.probe_count)
    return
   for i in 4: await RenderingServer.frame_post_draw
   var last:=Time.get_ticks_usec()
   var samples:=[]
   for i in 8:
    stage.siege.probe_count=0
    var start:=Time.get_ticks_usec()
    stage.sync(b,270,formation)
    var cpu:=Time.get_ticks_usec()-start
    await RenderingServer.frame_post_draw
    var now:=Time.get_ticks_usec()
    if stage.siege.probe_count!=count or stage.swarm.visible_instance_count!=COUNT or stage.allies.visible_instance_count!=24:
     print("BBFAIL counts")
     return
    samples.append([cpu,now-last])
    last=now
   var calls:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
   var tris:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
   var pixels:=get_viewport().get_texture().get_image()
   print("BBROW ",JSON.stringify([mode,samples,calls,tris,hash(pixels.get_data()),stage.jet.batch.visible_instance_count,stage.jet.lick_batch.visible_instance_count]))
 print("BBDONE")
