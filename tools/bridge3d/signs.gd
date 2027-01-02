extends RefCounted

# The health bars of the pickups. They belong to the world: whoever is nearer to
# the lens covers them. (The numbers float too high for anyone to stand before.)
const UP:=Vector3(0,.9702957,-.2419219)
const NEAR:=Vector3(0,.2419219,.9702957)
const MOST:=24
var bars:=MultiMesh.new()

func _init(parent:Node3D):
 var quad:=QuadMesh.new()
 quad.size=Vector2.ONE
 var paint:=ShaderMaterial.new()
 paint.shader=preload("res://stage/signs.gdshader")
 paint.render_priority=4 if preload("res://stage/jet.gd").flows else 2 # the fire strikes the thing above its bar, and the bar stays readable
 quad.material=paint
 bars.transform_format=MultiMesh.TRANSFORM_3D
 bars.use_colors=true
 bars.use_custom_data=true
 bars.mesh=quad
 bars.instance_count=MOST
 bars.visible_instance_count=0
 var node:=MultiMeshInstance3D.new()
 node.multimesh=bars
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.custom_aabb=AABB(Vector3(-60,-10,-300),Vector3(120,60,400))
 parent.add_child(node)

func clear(): bars.visible_instance_count=0

# at: the foot of the pickup. unit: pixels to a metre there. down: metres below its foot.
func bar(at:Vector3,unit:float,down:float,size:Vector2,left:float,struck:float,tint:Color):
 var n:=bars.visible_instance_count
 if n>=MOST: return
 var rim:=2.0/unit
 var full:=size+Vector2(rim,rim)*2
 var basis:=Basis(Vector3.RIGHT*full.x,UP*full.y,NEAR)
 bars.set_instance_transform(n,Transform3D(basis,at-UP*(down+size.y*.5)+NEAR*.5))
 bars.set_instance_color(n,tint)
 bars.set_instance_custom_data(n,Color(left,struck,rim/full.x,rim/full.y))
 bars.visible_instance_count=n+1
