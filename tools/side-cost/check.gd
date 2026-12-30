extends Node2D
@export var save_records:=false
const Bridge=preload("res://stage/bridge.gd")
const Battle=preload("res://src/battle.gd")
var s
var b=Battle.new(0,true)

func _ready():
 b.stage=1
 b.fierce=true
 b.belt=Battle.Conveyor.new()
 s=Bridge.new()
 add_child(s)
 for child in s.get_children():
  if child is Node3D and child!=s.cam and child!=s.supplies: child.hide()
 for child in s.supplies.get_children():
  if child is Node3D:
   child.visible=child is MultiMeshInstance3D and child.multimesh in [s.goods,s.beams]
 s.show_goods=true
 var stock=s.goods.mesh
 var shadow=layer(1.0)
 var body=layer(0.0)
 var alt=stock.duplicate()
 var paint=ShaderMaterial.new()
 paint.shader=preload("res://stage/bounded.gdshader")
 for key in ["sheet","turns"]: paint.set_shader_parameter(key,s.goods_paint.get_shader_parameter(key))
 alt.surface_set_material(0,paint)
 for i in 5: await RenderingServer.frame_post_draw
 for step in range(-6,24):
  var t:=30.0+step*.13
  var x:float=[270,90,450][(step+6)%3]
  s.follow(x,1)
  for lane in [0,2]:
   for i in 10:
    var item=b.belt.tracks[lane][i]
    item.effect=[1,5,8,10,24][i%5]
    item.gem=step%2==0
    item.hp=20
    item.maximum=20
    item.y=Battle.Conveyor.position_at(i,t)
  s.scroll_supplies(t,0,b.belt)
  paint.set_shader_parameter("clock",t)
  var count=s.beams.visible_instance_count
  var wares=s.goods.visible_instance_count
  for j in 6:
   var mode:=(j+step/3+12)%6
   s.goods.mesh=body if mode==2 else shadow if mode==3 else alt if mode==5 else stock
   s.goods.visible_instance_count=0 if mode in [0,1] else wares
   s.beams.visible_instance_count=count if mode in [1,4,5] else 0
   var start:=Time.get_ticks_usec()
   await RenderingServer.frame_post_draw
   var image:=get_viewport().get_texture().get_image()
   var us:=Time.get_ticks_usec()-start
   if step>=0:
    print("CPU side ",JSON.stringify([step,mode,x,wares,count,us,hash(image.get_data())]))
 print("CPU DONE")

func layer(shade:float):
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_material(s.goods_paint)
 for uv in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
  st.set_uv(uv)
  st.set_uv2(Vector2(shade,0))
  st.add_vertex(Vector3(uv.x-.5,1-uv.y,0))
 return st.commit()
