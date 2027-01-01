extends SceneTree
# Writes the shapes of boss 1 the way the game needs them (body.gd): body_mesh.res without the right cannon and with the
# (needs the parts of art/bosses/dreadnought/skin/parts as stage/body_<name>.glb and shapes.gd as tests/shapes.gd)
# mean of all normals in TANGENT for the ink line, and his four parts. OUT = folder. Run again when a shape changes.
const Body=preload("res://tests/shapes.gd")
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
 var whole:=ArrayMesh.new()
 whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,with_spikes(shape.mesh.surface_get_arrays(0)))
 save(Body.with_round_normals(whole,hand,fore),out+"/body_mesh.res")
 for name in ["sleeve","clamp","collar","elbow"]:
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
# The closed bodies of his golden shoulder spikes (spikes.py), hanging on the same bones as the gold beside them.
func with_spikes(arrays:Array)->Array:
 var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var each:int=arrays[Mesh.ARRAY_BONES].size()/points.size()
 var count:=points.size()
 var file:=FileAccess.open("res://tests/spikes.json",FileAccess.READ)
 for one in JSON.parse_string(file.get_as_text()):
  var corner:=[]
  for p in one.at: corner.append(Vector3(p[0],p[1],p[2]))
  var out_of:Vector3=(corner[2]-corner[0]).cross(corner[1]-corner[0]).normalized()
  for k in [0,2,1]: # Godot turns the other way round than the file
   var near:=0
   var best:=9.0
   for i in count:
    var d:=points[i].distance_squared_to(corner[k])
    if d<best:
     best=d
     near=i
   arrays[Mesh.ARRAY_INDEX].append(arrays[Mesh.ARRAY_VERTEX].size())
   arrays[Mesh.ARRAY_VERTEX].append(corner[k])
   arrays[Mesh.ARRAY_NORMAL].append(-out_of)
   arrays[Mesh.ARRAY_TEX_UV].append(Vector2(one.uv[k][0],one.uv[k][1]))
   for n in each:
    arrays[Mesh.ARRAY_BONES].append(arrays[Mesh.ARRAY_BONES][near*each+n])
    arrays[Mesh.ARRAY_WEIGHTS].append(arrays[Mesh.ARRAY_WEIGHTS][near*each+n])
 arrays[Mesh.ARRAY_TANGENT]=null
 return arrays
