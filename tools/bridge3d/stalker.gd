extends "res://stage/puppet.gd"

# One squad killer on the deck: a mortar walker or a bomb runner. Posed from
# its clip on battle time, with the hips pinned and the lowest boot grounded.
var root:=Node3D.new()
var model:Node3D
var clip:String
var height:float
var ground:float
var skin:BaseMaterial3D

func _init(parent:Node3D,source:PackedScene,key:String,size:float):
 clip=key
 height=size
 parent.add_child(root)
 model=source.instantiate()
 root.add_child(model)
 attach(model,[key])
 var shape:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
 var box:=shape.mesh.get_aabb()
 model.scale=Vector3.ONE*size/box.size.y
 model.rotation.y=-PI/2
 ground=-box.position.y*size/box.size.y
 shape.extra_cull_margin=6
 skin=shape.mesh.surface_get_material(0).duplicate()
 skin.metallic=.25
 skin.roughness=.55
 skin.emission_enabled=true
 shape.material_override=skin
 root.hide()

func pose(cycles:float,moving:float,flash:float,glow:Color,kick:float):
 skeleton.reset_bone_poses()
 model.position=Vector3(0,ground,0)
 if moving>0: pose_clip(clip,cycles*lengths[clip],moving)
 var side:=(root.global_basis*Vector3.RIGHT).normalized()
 if kick>0: turn("Spine",side,-.28*kick)
 var hips:=root.global_transform.affine_inverse()*place_of("Hips")
 model.position.x-=hips.x
 model.position.z-=hips.z
 var low:=(root.global_transform.affine_inverse()*Vector3(0,lowest(),0)).y
 model.position.y-=low-.05*height
 skin.emission=Color.WHITE.lerp(glow,1-flash)*(.75*flash+glow.a*(1-flash))
