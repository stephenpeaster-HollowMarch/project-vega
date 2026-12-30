extends Node2D
@export var save_records:=false
const Bridge=preload("res://stage/bridge.gd")
const shaders=[
 [preload("res://src/old_dark_world.gdshader"),preload("res://src/dark_world.gdshader")],
 [preload("res://src/old_well.gdshader"),preload("res://src/well.gdshader")]]
var rect:=ColorRect.new()

func inputs(step:int,count:int)->Dictionary:
 var what:=PackedVector4Array()
 var turn:=PackedVector4Array()
 var origins:=PackedVector4Array()
 var boxes:=[Rect2(0,0,-1,-1),Rect2(0,0,-1,-1)]
 for i in count:
  var side:=i%2 if step%4!=3 else 0
  var row:=i/2
  var corner:=Vector2(36+side*372+sin(step*.7+row)*25,120+row*74-step*2)
  var across:=Vector2(65+row*3,cos(step+i)*13)
  var down:=Vector2(12*sin(step+i),75+row*4)
  boxes[side]=Bridge.belt_box(boxes[side],corner,across,down)
  what.append(Vector4([0,2,5,9,12,15][(step+i)%6],i*.08,.8,side))
  turn.append(Vector4(down.y,-down.x,-across.y,across.x)/across.cross(down))
  origins.append(Vector4(corner.x,corner.y,.6 if i%3==0 else 1.,0))
 what.resize(20)
 turn.resize(20)
 origins.resize(20)
 return {goods_what=what,goods_turn=turn,goods_from=origins,goods_count=count,
  goods_west=Bridge.belt_limits(boxes[0]),goods_east=Bridge.belt_limits(boxes[1]),
  goods_clock=step*.12,goods_sheet=preload("res://stage/goods.png"),goods_turns=preload("res://stage/turns.png")}

func _ready():
 var backdrop:=ColorRect.new()
 backdrop.color=Color(.39,.47,.58)
 backdrop.size=Vector2(700,1960)
 add_child(backdrop)
 rect.position=Vector2(-80,-500)
 rect.size=backdrop.size
 add_child(rect)
 for effect in 2:
  var mats:=[]
  for shader in shaders[effect]:
   var mat:=ShaderMaterial.new()
   mat.shader=shader
   for pair in [["power",.97],["reach",2000.],["radius",88.],["open",1.],["beat",.4]]:
    mat.set_shader_parameter(pair[0],pair[1])
   mats.append(mat)
  for step in range(-2,16):
   var count:int=[20,8,20,20][step%4]
   var data:=inputs(step,count)
   for mat in mats:
    for key in data: mat.set_shader_parameter(key,data[key])
   for j in 3:
    var mode:=(j+step+3)%3
    var mat:ShaderMaterial=mats[1 if mode==2 else 0]
    mat.set_shader_parameter("goods_count",0 if mode==0 else count)
    rect.material=mat
    var start:=Time.get_ticks_usec()
    await RenderingServer.frame_post_draw
    var image:=get_viewport().get_texture().get_image()
    var cost:=Time.get_ticks_usec()-start
    if step>=0: print("CPU mask ",JSON.stringify([effect,step,count,mode,cost,hash(image.get_data())]))
 print("CPU DONE")
