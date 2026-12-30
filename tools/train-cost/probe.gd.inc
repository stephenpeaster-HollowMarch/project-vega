extends Node2D

const Hazard = preload("res://src/hazards.gd")
var parent := Node3D.new()
var barrier
var mode:int
var h := Hazard.new()
var baseline:int

func memory():
 return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)

func _ready():
 mode = int(JavaScriptBridge.eval("window.sheetOrder[0]"))
 add_child(parent)
 var camera := Camera3D.new()
 parent.add_child(camera)
 camera.position = Vector3(0,13,23)
 camera.look_at(Vector3(0,3,-10))
 for i in 10: await RenderingServer.frame_post_draw
 baseline = memory()
 await sample("init")
 for wave in 2:
  h.begin(wave,10.0*wave,0)
  await sample("gate"+str(wave),h.warn+4.6)
 await sample("transition")
 for side in 2:
  h.begin(2,20.0+10*side,side)
  await sample("warning"+str(side),.6)
  await sample("approach"+str(side),h.warn+1.4)
  await sample("near"+str(side),h.warn+2.4)
  await sample("clear"+str(side),h.warn+5)
 print("BBDONE")

func sample(label:String,age:=0.0):
 var start := Time.get_ticks_usec()
 match label:
  "init":
   var path := "res://stage/deferred.gd" if mode else "res://stage/barrier.gd"
   barrier = load(path).new(parent,(7.35+1.86)/194.0)
  "transition":
   if mode: barrier.warm_train()
  _:
   barrier.sync(h,h.born+age,0.0)
 var cpu := Time.get_ticks_usec()-start
 await RenderingServer.frame_post_draw
 var first := Time.get_ticks_usec()-start
 for i in 4: await RenderingServer.frame_post_draw
 var cached := []
 for key in ["loco","wagon"]:
  cached.append(ResourceLoader.has_cached("res://stage/train_"+key+".glb"))
 var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
 var pixels := get_viewport().get_texture().get_image().get_data()
 var digest := HashingContext.new()
 digest.start(HashingContext.HASH_SHA256)
 digest.update(pixels)
 print("BBROW ",JSON.stringify([mode,label,cpu,first,memory()-baseline,cached,draws,digest.finish().hex_encode()]))
 for i in 3: await RenderingServer.frame_post_draw
