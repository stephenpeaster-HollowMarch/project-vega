extends Node2D
const Battle=preload("res://src/battle.gd")
const Bridge=preload("res://stage/bridge.gd")
@export var save_records:=false
var b=Battle.new(0,true)
var scene=Bridge.new()
var squad=preload("res://src/formation.gd").new()

func now()->float:
 return JavaScriptBridge.eval("performance.now()")

func memory(label:String):
 print("CPU MEM ",label," textures=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED))

func block(label:String,count:int):
 var gaps:=[]
 var syncs:=[]
 var previous:=now()
 for i in count:
  b.time+=.05
  var start:=now()
  scene.sync(b,270,squad)
  syncs.append(snappedf(now()-start,.1))
  await RenderingServer.frame_post_draw
  var end:=now()
  gaps.append(snappedf(end-previous,.1))
  previous=end
 print("CPU DATA ",JSON.stringify([label,syncs,gaps,scene.sword.shown]))

func start_boss(route:=false):
 b=Battle.new(0,true)
 if route:
  b.set_level(0)
  b.second_wind=true
 squad=preload("res://src/formation.gd").new()
 b.opening=Battle.Opening.NONE
 b.time=b.boss_at-.05
 b.belt.advance(b.time,120)
 b.recruits=120
 for i in 90:
  if b.boss<=0: b.tick(1.0/60)
 if b.boss<=0:
  print("CPU FAIL boss")
  return
 squad.follow(270,120)
 scene.follow(270,1)

# The existing shader collapses both triangles and their shadow to points
# when box.zw is zero. Submit no fragments and never start the movie here.
func prime(sword):
 var texture=sword.players.rise.get_video_texture()
 sword.paint.set_shader_parameter("film",texture)
 sword.paint.set_shader_parameter("plain",texture)
 sword.paint.set_shader_parameter("box",Vector4.ZERO)
 sword.quad.position=scene.world(270,600)
 sword.quad.show()

# Run every simulation tick, sampling the bridge every 24 ticks. Keep the
# last attack and take the normal go_down path instead of forcing the bout.
func artillery(trace,prime_sword:bool):
 trace.take()
 var previous:=now()
 var tick:=0
 for i in 100:
  var began:=now()
  scene.sync(b,270,squad)
  if i==10 and prime_sword: prime(scene.sword)
  await RenderingServer.frame_post_draw
  var end:=now()
  var move:String=b.special.kind if b.special_on and b.special else ""
  print("CPU GUN ",JSON.stringify([i,tick,move,scene.siege.used,scene.siege.ringed,b.recruits,end-previous,end-began])," ",trace.take())
  previous=end
  for step in 24:
   b.tick(1.0/60)
   tick+=1
   if b.is_down(): return
   if b.result!="":
    print("CPU FAIL defeat")
    return
 print("CPU FAIL timeout")

func measure_warmup(trace,mode:String):
 var sword=scene.sword
 trace.take()
 var previous:=now()
 for i in 6:
  b.time+=.05
  scene.sync(b,270,squad)
  if mode=="sword" and i==0:
   prime(sword)
  await RenderingServer.frame_post_draw
  var end:=now()
  print("CPU PREP ",JSON.stringify([mode,i,end-previous])," ",trace.take())
  previous=end
 if sword.quad.visible or sword.players.rise.is_playing():
  print("CPU FAIL warm state")

func compare_rises(trace):
 var mode:String=JavaScriptBridge.eval("window.warmMode || ''")
 for attempt in (1 if mode!="" else 2):
  var route:=mode.begins_with("route-")
  start_boss(route)
  b.second_wind=true
  if route:
   await artillery(trace,mode=="route-sword")
   if not b.is_down(): return
  else:
   await block("guns"+str(attempt),14)
  var sword=scene.sword
  if sword.players.size()!=5 or sword.shown!="":
   print("CPU FAIL initial players")
   return
  if not route:
   if mode!="": await measure_warmup(trace,mode)
   b.go_down()
  trace.take()
  var previous:=now()
  for i in 8:
   b.time+=.05
   var start:=now()
   scene.sync(b,270,squad)
   var synced:=now()
   await RenderingServer.frame_pre_draw
   var drawing:=now()
   await RenderingServer.frame_post_draw
   var end:=now()
   if sword.shown!="rise" or not sword.quad.visible:
    print("CPU FAIL missing rise")
    return
   print("CPU RISE ",JSON.stringify([attempt,i,start-previous,synced-start,drawing-synced,end-drawing])," ",trace.take())
   previous=end
  sword.drop()
  for i in 8: await RenderingServer.frame_post_draw
 print("CPU DONE")

func _ready():
 add_child(scene)
 if JavaScriptBridge.eval("typeof window.riseTrace === 'object'"):
  await compare_rises(JavaScriptBridge.get_interface("riseTrace"))
  return
 start_boss()
 await block("warm",8)
 await block("guns",10)
 memory("before")
 b.second_wind=true
 await block("load",5)
 var sword=scene.sword
 print("CPU order ",sword.players.keys())
 if sword.players.size()!=5:
  print("CPU FAIL preload")
  return
 memory("loaded")
 await block("ready",8)
 b.go_down()
 await block("rise",12)
 if sword.shown!="rise":
  print("CPU FAIL rise")
  return
 memory("rise")
 b.rise_again()
 b.time=b.down_at+sword.length("rise")
 b.boss_y=Battle.LINE
 b.special=b.melee
 for clip in ["wait","chop","sweep","charge"]:
  b.special_on=clip!="wait"
  if b.special_on:
   b.special.kind=clip
   b.special.phase=b.special.Phase.WARNING
   b.special.warned=120
   b.special.ticks_left=50 if clip=="charge" else 104
  await block(clip,12)
  if sword.shown!=clip or not sword.quad.visible:
   print("CPU FAIL ",clip)
   return
 memory("last")
 var reference:WeakRef=weakref(sword.players[sword.shown].get_video_texture())
 sword.drop()
 for i in 12: await RenderingServer.frame_post_draw
 memory("released")
 print("CPU retained ",reference.get_ref()!=null)
 print("CPU DONE")
