extends Node3D
var support:ShaderMaterial
var march:ShaderMaterial
const N:=256

func _ready():
 var camera:=Camera3D.new()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=29
 camera.rotation.x=deg_to_rad(-14)
 camera.position=camera.basis.z*75+Vector3.UP*.7
 add_child(camera)
 var batch:=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_custom_data=true
 batch.mesh=soldier(true)
 batch.instance_count=N
 var node:=MultiMeshInstance3D.new()
 node.multimesh=batch
 add_child(node)
 for i in N:
  var pos:=Vector3(i%16-7.5,0,(i/16-7.5)*7.2)
  batch.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(1,1.6,1.6)),pos))
 support.set_shader_parameter("glee_end",5.4)
 var atlas:Image=support.get_shader_parameter("party").get_image()
 print("CPU atlas ",atlas," instances ",batch.instance_count)
 var seen:=[{},{}]
 for pair in range(-8,64):
  var t:=1.0+pair/30.0
  # Identical uploads, placement, phase and clock in both trials.
  var elapsed:=[0,0]
  var pixels:=[0,0]
  for step in 2:
   var mode:=posmod(pair+step,2)
   var start:=Time.get_ticks_usec()
   for i in N:
    batch.set_instance_custom_data(i,Color(0,fposmod(i*.61+t*1.25,1),i,1))
   support.set_shader_parameter("clock",t)
   support.set_shader_parameter("glee",t if mode==1 else -1.0)
   await RenderingServer.frame_post_draw
   var image:=get_viewport().get_texture().get_image()
   elapsed[mode]=Time.get_ticks_usec()-start
   if image.is_empty():
    print("CPU FAIL readback")
    return
   pixels[mode]=hash(image.get_data())
   seen[mode][pixels[mode]]=true
  if pair>=0:
   if pixels[0]==pixels[1]:
    print("CPU FAIL identical states")
    return
   print("CPU pair ",JSON.stringify([pair,elapsed[0],elapsed[1]]))
 if mini(seen[0].size(),seen[1].size())<8:
  print("CPU FAIL static animation")
  return
 print("CPU DONE")
