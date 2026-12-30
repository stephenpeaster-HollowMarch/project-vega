extends Node2D

const Battle=preload("res://src/battle.gd")
const Formation=preload("res://src/formation.gd")
const COUNT:=2048
const HALF:=1024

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
 for i in 4: b.foes.burst(1,225+30*i,470+45*i,b.time-.18,false)
 for i in COUNT: b.threats.append(695-i*.28)
 var formation=Formation.new()
 for i in 20: formation.follow(270,b.recruits)
 stage.get_ready(0)
 for i in 8: stage.sync(b,270,formation)
 var full:MultiMesh=stage.swarm
 if b.stage!=2 or b.alive()!=COUNT or full.visible_instance_count!=COUNT or not stage.ranks.visible or not stage.jet.burning() or stage.siege.blasting<=0:
  print("BBFAIL scene ",b.stage," ",b.alive()," ",full.visible_instance_count," ",stage.siege.blasting)
  return
 # Packed transforms are far to near. Preserve unit IDs used by the shader.
 var near:=MultiMesh.new()
 near.transform_format=MultiMesh.TRANSFORM_3D
 near.mesh=full.mesh
 near.instance_count=HALF
 near.buffer=stage.buffers[0].slice(HALF*12,COUNT*12)
 var newest:float=stage.march.get_shader_parameter("newest")
 for i in 8: await RenderingServer.frame_post_draw
 for order in ["fnx","nxf","xfn","xnf","nfx","fxn"]:
  for mode in order:
   stage.ranks.visible=mode!="x"
   stage.ranks.multimesh=near if mode=="n" else full
   stage.ranks_ink.set_shader_parameter("newest",newest-HALF if mode=="n" else newest)
   for i in 4: await RenderingServer.frame_post_draw
   var prev:=Time.get_ticks_usec()
   var gaps:=[]
   for i in 12:
    await RenderingServer.frame_post_draw
    var now:=Time.get_ticks_usec()
    gaps.append(now-prev)
    prev=now
   var calls:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
   var tris:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
   var pixels:=get_viewport().get_texture().get_image()
   print("BBROW ",JSON.stringify([mode,gaps,calls,tris,hash(pixels.get_data()),pixels.get_width(),pixels.get_height(),full.visible_instance_count]))
 print("BBDONE")
