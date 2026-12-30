extends Node2D

var sheets: Array[Texture2D] = []
var groups: Array[MultiMeshInstance3D] = []
var buffers: Array[PackedFloat32Array] = []

func memory():
 return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)

func _ready():
 var camera := Camera3D.new()
 camera.projection = Camera3D.PROJECTION_ORTHOGONAL
 camera.size = 15
 camera.position.z = 10
 add_child(camera)
 var image := preload("res://stage/allies.png").get_image()
 image.generate_mipmaps()
 for i in 8: await RenderingServer.frame_post_draw
 var base: int = memory()
 for i in 4:
  sheets.append(ImageTexture.create_from_image(image))
  for j in 3: await RenderingServer.frame_post_draw
  print("BBROW ",JSON.stringify(["memory",i+1,memory()-base]))
 var order = JSON.parse_string(JavaScriptBridge.eval("JSON.stringify(window.sheetOrder)"))
 for mode in order:
  await measure(int(mode))
 print("BBDONE")

func measure(mode:int):
 var n := absi(mode)
 var mesh := soldier_quad(1.0)
 for i in n:
  var group := MultiMeshInstance3D.new()
  var batch := MultiMesh.new()
  batch.transform_format = MultiMesh.TRANSFORM_3D
  batch.use_custom_data = true
  batch.mesh = mesh
  batch.instance_count = 60 if n==1 else (40 if i==0 else 20/(n-1)+int(i<=20%(n-1)))
  var mat := ShaderMaterial.new()
  mat.shader = preload("res://stage/crowd.gdshader")
  mat.set_shader_parameter("sheet",sheets[i if mode<0 else 0])
  mat.set_shader_parameter("party",preload("res://stage/allies_cheer.png"))
  mat.set_shader_parameter("friendly",true)
  mat.render_priority = 2
  group.material_override = mat
  group.multimesh = batch
  groups.append(group)
  buffers.append(batch.buffer)
  add_child(group)
 var previous := Time.get_ticks_usec()
 var samples := []
 for tick in 40:
  var start := Time.get_ticks_usec()
  var id := 0
  for i in n:
   var packed := buffers[i]
   for offset in range(0,packed.size(),16):
    packed[offset] = 0.95
    packed[offset+5] = 1.25
    packed[offset+10] = 1.25
    packed[offset+3] = (id%6-2.5)*1.15
    packed[offset+7] = 5.9-(id/6)*1.42
    packed[offset+12] = 1
    packed[offset+13] = fposmod(tick*.03+id*.37,1)
    packed[offset+14] = id
    packed[offset+15] = 1
    id+=1
   buffers[i] = packed
   groups[i].multimesh.buffer = packed
  var cpu := Time.get_ticks_usec()-start
  await RenderingServer.frame_post_draw
  var now := Time.get_ticks_usec()
  if tick>=10:
   samples.append([id,cpu,now-previous,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
  previous = now
 print("BBROW ",JSON.stringify(["frames",mode,samples]))
 for group in groups: group.queue_free()
 groups.clear()
 buffers.clear()
 await RenderingServer.frame_post_draw
