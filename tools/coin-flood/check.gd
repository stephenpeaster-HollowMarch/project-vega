extends Node3D
const Coins=preload("res://stage/coins.gd")
var b:={"banked":123456,"cleared_at":0.0,"ranks":[0],"time":0.0}
func actor_world(_x,_y): return Vector3.ZERO

func _ready():
 var camera:=Camera3D.new()
 camera.position=Vector3(0,9,19)
 add_child(camera)
 camera.look_at(Vector3(0,3,0))
 camera.fov=56
 var coins=Coins.new(self)
 coins.from=Vector3(0,8,-3)
 coins.write(b.banked,112,Vector2(270,318),0,5.9,0)
 for digit in coins.digits: digit.hide()
 coins.fill(b,self)
 b.merge({"shop":true,"fierce":true,"stage":1,"result":""})
 var geometry=coins.mesh.mesh
 print("CPU mesh ",coins.mesh.visible_instance_count," ",geometry.surface_get_array_len(0)," ",geometry.surface_get_array_index_len(0))
 for node in coins.nodes:
  node.material_override.set_shader_parameter("her",Vector3(0,3,6))
  node.show()
 for i in 8: await RenderingServer.frame_post_draw
 for i in 32:
  var t:float=[.55,1.35,1.7,2.35,2.999,3.01,3.5,3.98][i%8]
  for node in coins.nodes: node.material_override.set_shader_parameter("clock",t)
  for j in 4:
   var mask:=(j+i/8)%4
   if mask==3 and t>=1.35:
    b.time=5.9+t
    coins.sync(b,self,Vector3(0,3,6))
    print("CPU shown ",i," ",coins.nodes[0].visible," ",coins.nodes[1].visible)
   else:
    coins.nodes[0].visible=bool(mask&1)
    coins.nodes[1].visible=bool(mask&2)
   var start:=Time.get_ticks_usec()
   await RenderingServer.frame_post_draw
   var image:=get_viewport().get_texture().get_image()
   var cost:=Time.get_ticks_usec()-start
   print("CPU cost ",JSON.stringify([i,t,mask,cost,hash(image.get_data())]))
 print("CPU DONE")
