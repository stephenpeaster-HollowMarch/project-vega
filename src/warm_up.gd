extends RefCounted

# The first picture is the cabinet, and nothing of the bridge behind it can be
# seen. So the bridge does not make her wait: its parts join in one after the
# other while the cabinet stands there, one kind of paint for each picture.
# Every one is timed, see docs/optimization.md.
const AWAY:=1<<19 # a layer the camera does not look at for now
const AFTER:=20 # pictures of the cabinet first
var groups:=[] # [name, [[node, its layers]]]
var camera:Camera3D
var seen:=0
var at:=0
var last:=0
var costs:=[]
var busy:=false

static func paint_of(node:GeometryInstance3D)->String:
 if node.material_override: return str(node.material_override.shader.get_rid() if node.material_override is ShaderMaterial and node.material_override.shader else node.material_override.get_rid())
 var mesh:Mesh=null
 if node is MeshInstance3D: mesh=node.mesh
 elif node is MultiMeshInstance3D and node.multimesh: mesh=node.multimesh.mesh
 var out:=""
 if mesh:
  for i in mesh.get_surface_count():
   var ink:=mesh.surface_get_material(i)
   out+=str((ink.shader.get_rid() if ink is ShaderMaterial and ink.shader else ink.get_rid()) if ink else "none")
 return out+("m" if node is MultiMeshInstance3D else "")

func begin(stage:Node,through:Camera3D):
 if stage==null or through==null: return
 camera=through
 var found:={}
 for node in stage.find_children("*","GeometryInstance3D",true,false):
  var key:=paint_of(node)
  if not found.has(key):
   found[key]=[label(node),[]]
   groups.append(found[key])
  found[key][1].append([node,node.layers])
  node.layers=AWAY
 camera.cull_mask=0xFFFFF & ~AWAY
 busy=true

static func label(node:GeometryInstance3D)->String:
 var ink=node.material_override
 if ink==null:
  var mesh=node.mesh if node is MeshInstance3D else node.multimesh.mesh if node is MultiMeshInstance3D and node.multimesh else null
  if mesh and mesh.get_surface_count()>0: ink=mesh.surface_get_material(0)
 if ink is ShaderMaterial and ink.shader: return ink.shader.resource_path.get_file().get_basename()+":"+str(node.name).left(12)
 return str(node.name).left(24)

func bring(group:Array):
 for pair in group[1]:
  if is_instance_valid(pair[0]): pair[0].layers=pair[1]

# Once for every picture of the menu.
func step():
 if not busy: return
 var now:=Time.get_ticks_usec()
 seen+=1
 if seen>AFTER and at>0 and at<=groups.size(): costs.append([groups[at-1][0],roundi((now-last)/1000.0)])
 last=now
 if seen<=AFTER: return
 if at>=groups.size():
  finish()
  return
 bring(groups[at])
 at+=1

# She is on her way into the game: everything has to be there.
func finish():
 if not busy: return
 busy=false
 while at<groups.size():
  bring(groups[at])
  at+=1
 camera.cull_mask=0xFFFFF
