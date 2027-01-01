extends SceneTree
# Writes the shapes of boss 1 the way the game needs them (body.gd): body_mesh.res without the right cannon and with the
# (needs the parts of art/bosses/dreadnought/skin/parts as stage/body_<name>.glb and an older body.gd as tests/body_maker.gd)
# mean of all normals in TANGENT for the ink line, and his three parts. OUT = folder. Run again when a shape changes.
const Body=preload("res://tests/body_maker.gd")
func _init(): go()
func go():
 var out:=OS.get_environment("OUT")
 var model:Node3D=load("res://stage/dreadnought.glb").instantiate()
 root.add_child(model)
 var skeleton:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
 var shape:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
 var hand:=[]
 var fore:=[]
 for i in shape.skin.get_bind_count():
  var who:String=shape.skin.get_bind_name(i)
  if who=="" and shape.skin.get_bind_bone(i)>=0: who=skeleton.get_bone_name(shape.skin.get_bind_bone(i))
  if "RightHand" in who: hand.append(i)
  if who.ends_with("RightForeArm"): fore.append(i)
 print("hand ",hand.size()," fore ",fore.size())
 save(Body.with_round_normals(shape.mesh,hand,fore),out+"/body_mesh.res")
 for name in ["sleeve","clamp","collar"]:
  var thing:Node3D=load("res://stage/body_%s.glb"%name).instantiate()
  var from:MeshInstance3D=thing.find_children("*","MeshInstance3D",true,false)[0]
  save(Body.with_round_normals(from.mesh),out+"/body_%s.res"%name)
  thing.free()
 quit()
func save(mesh:ArrayMesh,path:String):
 # The same corner only once: a third of the size.
 var tool:=SurfaceTool.new()
 var arrays:=mesh.surface_get_arrays(0)
 arrays[Mesh.ARRAY_COLOR]=null
 var plain:=ArrayMesh.new()
 plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 if arrays[Mesh.ARRAY_BONES]==null:
  tool.create_from(plain,0)
  tool.index()
  plain=tool.commit()
 print(path.get_file()," ",ResourceSaver.save(plain,path,ResourceSaver.FLAG_COMPRESS)," ",plain.surface_get_array_len(0)," corners ",plain.surface_get_array_index_len(0)/3," triangles")
