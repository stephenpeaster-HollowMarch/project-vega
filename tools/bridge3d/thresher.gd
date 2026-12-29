extends "res://stage/puppet.gd"

# The third boss walks in behind a spiked drum as wide as the deck, winds it
# up, and sends it down the road. A new one rises while he recovers.
const Battle=preload("res://src/battle.gd")
const WALK:="walk"
const CYCLE:=1.5
const HALF_DECK:=13.0
const RADIUS:=1.75
const SLICE:=1.0
var root:=Node3D.new()
var model:Node3D
var ground:float
var height:float
var drum:=MultiMesh.new()
var drum_node:=MultiMeshInstance3D.new()
var died:=Transform3D.IDENTITY

func _init(parent:Node3D,size:float):
 height=size
 parent.add_child(root)
 model=preload("res://stage/thresher.glb").instantiate()
 root.add_child(model)
 attach(model,[WALK])
 var shape:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
 var box:=shape.mesh.get_aabb()
 model.scale=Vector3.ONE*size/box.size.y
 model.rotation.y=-PI/2
 ground=-box.position.y*size/box.size.y
 shape.extra_cull_margin=8
 var skin:BaseMaterial3D=shape.mesh.surface_get_material(0).duplicate()
 skin.metallic=.3
 skin.roughness=.5
 shape.material_override=skin
 build_drum()
 parent.add_child(drum_node)
 hide()

# One spiked ring. The deck is covered by rings, minus those over the gap.
func build_drum():
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var sides:=20
 for i in sides:
  var a:=i*TAU/sides
  var b:=(i+1)*TAU/sides
  var pa:=Vector3(0,cos(a),sin(a))*RADIUS
  var pb:=Vector3(0,cos(b),sin(b))*RADIUS
  var half:=Vector3.RIGHT*SLICE*.5
  st.set_color(Color("3a3f4c") if i%5 else Color("c9921a"))
  st.set_normal((pa+pb).normalized())
  for v in [pa-half,pa+half,pb-half,pb-half,pa+half,pb+half]: st.add_vertex(v)
  for side in [-1,1]:
   st.set_color(Color("23262f"))
   st.set_normal(Vector3.RIGHT*side)
   var rim:Array=[half*side,pa+half*side,pb+half*side]
   if side<0: rim=[rim[0],rim[2],rim[1]]
   for v in rim: st.add_vertex(v)
 for i in 7:
  for row in 2:
   var turn:=(i+row*.5)*TAU/7
   var out:=Vector3(0,cos(turn),sin(turn))
   var across:=out.cross(Vector3.RIGHT).normalized()
   var foot:=out*RADIUS*.97+Vector3.RIGHT*(row-.5)*.5
   var tip:=out*(RADIUS+.95)+Vector3.RIGHT*(row-.5)*.5
   var ring:=[foot+Vector3.RIGHT*.24,foot+across*.24,foot-Vector3.RIGHT*.24,foot-across*.24]
   st.set_color(Color("aeb6c6"))
   for k in 4:
    var p:Vector3=ring[k]
    var q:Vector3=ring[(k+1)%4]
    st.set_normal(((p+q)*.5-foot+out*.1).normalized())
    for v in [p,tip,q,p,q,tip]: st.add_vertex(v)
 st.index()
 var metal:=StandardMaterial3D.new()
 metal.vertex_color_use_as_albedo=true
 metal.vertex_color_is_srgb=true
 metal.metallic=.45
 metal.roughness=.4
 metal.cull_mode=BaseMaterial3D.CULL_DISABLED
 st.set_material(metal)
 drum.transform_format=MultiMesh.TRANSFORM_3D
 drum.mesh=st.commit()
 drum.instance_count=ceili(HALF_DECK*2/SLICE)
 drum_node.multimesh=drum

func hide():
 root.hide()
 drum_node.hide()

# place and size come from the stage's projection. drive is walk, wind, throw.
func pose(age:float,place:Vector3,size:float,rise:float,walk:float,wind:float,throw:float,stagger:float):
 root.show()
 skeleton.reset_bone_poses()
 root.position=place
 root.scale=Vector3.ONE*size
 root.rotation=Vector3(.10*wind-.12*throw,0,.02*sin(age*2.1))
 model.position=Vector3(0,ground,0)
 pose_clip(WALK,age/CYCLE*lengths[WALK],maxf(.06,walk))
 var side_axis:=(root.global_basis*Vector3.RIGHT).normalized()
 turn("Spine",side_axis,.22*wind-.30*throw-.32*stagger+.02*sin(age*2.6)*(1-walk))
 turn("Head",side_axis,.10*wind)
 for side in ["Left","Right"]:
  # Hands on the drum while it is his, thrown wide as it leaves.
  turn(side+"Arm",side_axis,-.85*maxf(walk,wind)+.5*throw)
  turn(side+"ForeArm",side_axis,-.5*maxf(walk,wind))
 var hips:=root.global_transform.affine_inverse()*place_of("Hips")
 model.position.x-=hips.x
 model.position.z-=hips.z
 var low:=(root.global_transform.affine_inverse()*Vector3(0,lowest(),0)).y
 model.position.y-=low-.05*height+height*1.1*(1-rise)
 died=root.transform

# The big moves bend the walking pose further. u runs from 0 to 1.
func act(kind:String,u:float,scraped:=0.0):
 if u<=0: return
 var side_axis:=(root.global_basis*Vector3.RIGHT).normalized()
 match kind:
  "spread","open":
   var wide:=kind=="spread"
   turn("Spine",side_axis,(-.06 if wide else -.24)*u)
   for side in [-1,1]:
    var n:="Left" if side>0 else "Right"
    var arm:=place_of(n+"ForeArm")-place_of(n+"Arm")
    swing(n+"Arm",arm,arm.normalized().lerp(Vector3(side,-.12 if wide else -.35,.30 if wide else -.25).normalized(),u))
    var fore:=place_of(n+"Hand")-place_of(n+"ForeArm")
    swing(n+"ForeArm",fore,fore.normalized().lerp(Vector3(side,.02,.35).normalized() if wide else Vector3(side*.35,.75,.55).normalized(),u))
  "lower","slam":
   var low:=kind=="slam"
   root.rotation.x+=(.34 if low else .20)*u
   turn("Spine",side_axis,(.62 if low else .52)*u)
   turn("Head",side_axis,-(.50 if low else .62)*u)
   for side in [-1,1]:
    var n:="Left" if side>0 else "Right"
    var arm:=place_of(n+"ForeArm")-place_of(n+"Arm")
    swing(n+"Arm",arm,arm.normalized().lerp(Vector3(side*.55,-.85,.75 if low else -.45).normalized(),u))
    var fore:=place_of(n+"Hand")-place_of(n+"ForeArm")
    swing(n+"ForeArm",fore,fore.normalized().lerp(Vector3(side*.10,-1,.45).normalized() if low else Vector3(side*.45,-.65,.55).normalized(),u))
   if scraped>0: turn("RightUpLeg",side_axis,.42*maxf(0,sin(scraped*6.3))*u)
 died=root.transform

# Where the drum has a slice, across the deck.
var slots:=PackedFloat32Array()
func roll(at:Vector3,turned:float,gap:float,half_gap:float,lift:float):
 drum_node.show()
 drum_node.scale=Vector3.ONE
 var used:=0
 slots.clear()
 for i in drum.instance_count:
  var x:=-HALF_DECK+(i+.5)*SLICE
  if absf(x-gap)<half_gap+SLICE*.35: continue
  drum.set_instance_transform(used,Transform3D(Basis(Vector3.RIGHT,turned+(i%2)*.22),Vector3(x,at.y+RADIUS+lift,at.z)))
  slots.append(x)
  used+=1
 drum.visible_instance_count=used

func focus()->Vector3: return place_of("Spine2")+root.global_basis*Vector3(0,0,.5)
func hand(side:int)->Vector3: return place_of(("Left" if side>0 else "Right")+"Hand")

func fall(time:float):
 root.visible=time>=0 and time<1.0
 drum_node.hide()
 if not root.visible: return
 # Sampled from the pose he died in, so any frame rate falls alike.
 var tip:=1.35*smoothstep(0,.75,time)
 root.transform=Transform3D(Basis(Vector3.RIGHT,-tip)*died.basis,died.origin+Vector3(0,-1.2*time*time*died.basis.get_scale().y,0))
