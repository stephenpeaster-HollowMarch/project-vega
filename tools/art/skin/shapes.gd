extends RefCounted
# How the shapes of boss 1 are made ready (bake_mesh.gd): the axis and the end of his right arm as in body.gd.
const RIGHT_AXIS:=Vector3(.885,-.337,.322)
const RIGHT_END:=Vector3(.088,.545,.295)
# The same mesh, every point also carries the mean of all normals at its place (for the ink line).
# Whatever hangs on the bones in without (the lost cannon) is left away, his round collar stays whole.
# So is what stands off his right forearm (the red box beside the lost cannon).
static func with_round_normals(mesh:Mesh,without:Array=[],slim:Array=[])->ArrayMesh:
 var arrays:=mesh.surface_get_arrays(0)
 var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
 var sum:={}
 for i in points.size():
  var key:=Vector3i(points[i]*20000.0)
  var so_far:Vector3=sum.get(key,Vector3.ZERO)
  sum[key]=so_far+normals[i]
 var tangents:=PackedFloat32Array()
 tangents.resize(points.size()*4)
 for i in points.size():
  var all:Vector3=sum[Vector3i(points[i]*20000.0)]
  var n:Vector3=all.normalized() if all.length()>.01 else normals[i]
  tangents[i*4]=n.x; tangents[i*4+1]=n.y; tangents[i*4+2]=n.z; tangents[i*4+3]=1.0
 arrays[Mesh.ARRAY_TANGENT]=tangents
 if not without.is_empty():
  var who:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
  var much:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
  var each:=who.size()/points.size()
  var lost:=PackedByteArray()
  lost.resize(points.size())
  var boxes:=[]
  var bare:=[]
  for i in points.size():
   var sum_of:=0.0
   for k in each:
    if who[i*each+k] in without: sum_of+=much[i*each+k]
   var arm:=sum_of
   for k in each:
    if who[i*each+k] in slim: arm+=much[i*each+k]
   var off:=points[i]-RIGHT_END
   var along:=off.dot(RIGHT_AXIS)
   off-=RIGHT_AXIS*off.dot(RIGHT_AXIS)
   lost[i]=1 if sum_of>.86 else 0
   if sum_of<=.86 and arm>.5:
    if off.length()>.100 or off.length()>.077 and along>-.145 or off.length()>.042 and (along<-.120 or along>-.050): # inside the hinge behind the ring, inside the sleeve before it
     boxes.append(i)
     points[i]-=off*(1.0-(.040 if along<-.120 or along>-.050 else .072 if along>-.145 else .082)/off.length())
     normals[i]=off.normalized()
    else: bare.append(i)
  var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
  for i in boxes:
   var near:=-1
   var best:=9.0
   for k in bare:
    var d:=points[i].distance_squared_to(points[k])
    if d<best:
     best=d
     near=k
   if near>=0: uvs[i]=uvs[near]
  arrays[Mesh.ARRAY_TEX_UV]=uvs
  arrays[Mesh.ARRAY_VERTEX]=points
  arrays[Mesh.ARRAY_NORMAL]=normals
  var order:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
  var kept:=PackedInt32Array()
  for i in range(0,order.size(),3):
   if lost[order[i]]+lost[order[i+1]]+lost[order[i+2]]<1: kept.append_array([order[i],order[i+1],order[i+2]])
  arrays[Mesh.ARRAY_INDEX]=kept
 var out:=ArrayMesh.new()
 out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 return out
