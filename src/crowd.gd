extends RefCounted

# One textured quad per body. Upload transforms together once per rendered frame.
var mesh := MultiMesh.new()
var texture: ImageTexture
var buffer := PackedFloat32Array()

func _init(radius: float, tint: Color, capacity: int):
 var quad := QuadMesh.new()
 quad.size = Vector2(16,16)
 mesh.mesh = quad
 mesh.transform_format = MultiMesh.TRANSFORM_2D
 reserve(capacity)
 var image := Image.create(48,48,false,Image.FORMAT_RGBA8)
 for i in 48:
  for j in 48:
   var v := Vector2(i+0.5,j+0.5)/3.0-Vector2(8,6)
   var c := Color.TRANSPARENT
   if (v-Vector2(0,3)).length() <= radius+1: c = Color("101c2d")
   if v.length() <= radius: c = tint
   if (v+Vector2(0.25,0.35)*radius).length() <= radius*0.45: c = tint.lightened(0.35)
   image.set_pixel(i,j,c)
 image.flip_y()
 texture = ImageTexture.create_from_image(image)

func reserve(count: int):
 if count <= mesh.instance_count: return
 mesh.instance_count = maxi(count,mesh.instance_count*2)
 buffer.resize(mesh.instance_count*8)
 for i in mesh.instance_count:
  buffer[i*8]=1
  buffer[i*8+5]=1

func enemies(canvas, battle):
 var n:int=battle.threats.size()-battle.head
 if not n: return
 reserve(n)
 for j in n:
  var i := n-1-j
  if battle.gone.has(battle.first_id+i):
   buffer[j*8+3]=-900
   continue
  buffer[j*8+3] = battle.enemy_x(i+battle.first_id,false)
  buffer[j*8+7] = battle.enemy_y(i)+2
 mesh.buffer=buffer
 mesh.visible_instance_count=n
 canvas.draw_multimesh(mesh,texture)

var last_formation
var last_revision:=-1

func allies(canvas, count:int, formation):
 if not count: return
 if last_formation!=formation or last_revision!=formation.revision:
  reserve(formation.points.size())
  for i in formation.points.size():
   buffer[i*8+3]=formation.points[i].x
   buffer[i*8+7]=formation.points[i].y
  mesh.buffer=buffer
  last_formation=formation
  last_revision=formation.revision
 mesh.visible_instance_count=count
 canvas.draw_multimesh(mesh,texture)
