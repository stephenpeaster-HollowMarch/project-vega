extends "res://stage/puppet.gd"

# The third boss walks in behind a furnace roller as wide as the deck, winds it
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
var skin:BaseMaterial3D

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
 skin=shape.mesh.surface_get_material(0).duplicate()
 skin.metallic=.3
 skin.roughness=.5
 shape.material_override=skin
 build_drum()
 parent.add_child(drum_node)
 hide()

# One ring of the furnace roller: a painted skin on real iron, with raised bands
# and bolts. The deck is covered by rings, minus those over the gap, and a round
# plate closes every open side.
const ROUND:=44
const BAND:=.13 # how far the bands stand out
const BOLTS:=18
var paint:=ShaderMaterial.new()
var caps:=MultiMesh.new()
var caps_node:=MultiMeshInstance3D.new()
var under:=MultiMesh.new()
var under_node:=MultiMeshInstance3D.new()
func ring(st:SurfaceTool,profile:Array,across_uv:bool):
 # profile: [x, radius, u or -1]. Turned around the axle.
 for k in profile.size()-1:
  var p:Array=profile[k]
  var q:Array=profile[k+1]
  var slope:=Vector2(p[1]-q[1],q[0]-p[0]).normalized()
  for i in ROUND:
   var corners:=[]
   for step in [[p,i],[q,i],[q,i+1],[p,i+1]]:
    var turn:float=step[1]*TAU/ROUND
    var out:=Vector3(0,cos(turn),sin(turn))
    var uv:=Vector2(step[0][2],step[1]*3.0/ROUND) if across_uv else Vector2(.5+.5*sin(turn)*step[0][2],.5-.5*cos(turn)*step[0][2])
    corners.append([out*step[0][1]+Vector3.RIGHT*step[0][0],(out*slope.y+Vector3.RIGHT*slope.x).normalized(),uv])
   for n in [0,1,2,0,2,3]:
    st.set_normal(corners[n][1])
    st.set_uv(corners[n][2])
    st.add_vertex(corners[n][0])

func build_drum():
 paint.shader=preload("res://stage/drum.gdshader")
 paint.set_shader_parameter("skin",preload("res://stage/drum_skin.jpg"))
 paint.set_shader_parameter("cap",preload("res://stage/drum_cap.jpg"))
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_color(Color.BLACK)
 var rim:=RADIUS+BAND
 ring(st,[[-.5,rim,0.0],[-.474,rim,.026],[-.462,RADIUS,.038],[.462,RADIUS,.962],[.474,rim,.974],[.5,rim,1.0]],true)
 for i in BOLTS:
  var turn:=(i+.5)*TAU/BOLTS
  var out:=Vector3(0,cos(turn),sin(turn))
  var along:=Vector3(0,-sin(turn),cos(turn))
  var foot:=[]
  var head:=[]
  for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
   foot.append(out*(RADIUS-.02)+Vector3.RIGHT*(.30*signf(i%2-.5)+corner.x*.11)+along*corner.y*.11)
   head.append(out*(RADIUS+.15)+Vector3.RIGHT*(.30*signf(i%2-.5)+corner.x*.065)+along*corner.y*.065)
  var faces:=[[head[0],head[1],head[2],head[3],out]]
  for n in 4: faces.append([foot[n],foot[(n+1)%4],head[(n+1)%4],head[n],((foot[n]+foot[(n+1)%4])*.5-out*(RADIUS-.02)-Vector3.RIGHT*.30*signf(i%2-.5)).normalized()])
  for f in faces:
   var order:Array=[0,1,2,0,2,3]
   if (f[1]-f[0]).cross(f[2]-f[0]).dot(f[4])>0: order=[0,2,1,0,3,2]
   for n in order:
    st.set_normal((f[4]+out*.35).normalized())
    st.set_uv(Vector2(.5+[-.02,.02,.02,-.02][n]*.4+.36,.262+[-.02,-.02,.02,.02][n]*.3))
    st.add_vertex(f[n])
 st.index()
 st.set_material(paint)
 drum.transform_format=MultiMesh.TRANSFORM_3D
 drum.use_custom_data=true
 drum.mesh=st.commit()
 drum.instance_count=ceili(HALF_DECK*2/SLICE)
 drum_node.multimesh=drum
 # The round plate with its hub, looking along the axle.
 var end:=SurfaceTool.new()
 end.begin(Mesh.PRIMITIVE_TRIANGLES)
 end.set_color(Color.RED)
 ring(end,[[-.02,rim,1.0],[.07,rim,1.0],[.07,RADIUS*.85,.80],[.0,RADIUS*.80,.74],[.0,RADIUS*.48,.43],[.20,RADIUS*.44,.40],[.20,RADIUS*.24,.20],[.34,RADIUS*.20,.17],[.34,.0,.0]],false)
 end.index()
 end.set_material(paint)
 caps.transform_format=MultiMesh.TRANSFORM_3D
 caps.use_custom_data=true
 caps.mesh=end.commit()
 caps.instance_count=4
 caps_node.multimesh=caps
 drum_node.add_child(caps_node)
 var flat:=PlaneMesh.new()
 flat.size=Vector2(SLICE*1.01,6.4)
 var dark:=ShaderMaterial.new()
 dark.shader=preload("res://stage/under.gdshader")
 flat.material=dark
 under.transform_format=MultiMesh.TRANSFORM_3D
 under.mesh=flat
 under.instance_count=drum.instance_count
 under_node.multimesh=under
 drum_node.add_child(under_node)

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

# He stoops under the lintel and comes out of the dark of the tunnel.
func emerge(stoop:float,light:float):
 skin.albedo_color=Color(1,1,1).lerp(Color(.10,.035,.035),1-light)
 if stoop<=0: return
 var side_axis:=(root.global_basis*Vector3.RIGHT).normalized()
 turn("Spine",side_axis,.62*stoop)
 turn("Head",side_axis,-.42*stoop)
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
var rolled:=Vector3.ZERO # where its axle is
func roll(at:Vector3,turned:float,gap:float,half_gap:float,lift:float,view:Camera3D=null):
 drum_node.show()
 drum_node.scale=Vector3.ONE
 rolled=Vector3(at.x,at.y+RADIUS+lift,at.z)
 # Only compact the painted sections. The gap, lights, caps and shadow
 # use the complete row, including its offscreen ends.
 var center:=0.0
 var reach:=INF
 if view and view.keep_aspect==Camera3D.KEEP_WIDTH and view.projection==Camera3D.PROJECTION_PERSPECTIVE and drum_node.global_transform==Transform3D.IDENTITY:
  var lens:=view.get_camera_transform()
  if lens.basis.x==Vector3.RIGHT:
   center=lens.origin.x
   var depth:=lens.basis.z.dot(lens.origin-rolled)
   # Enclose both rim and bolt heads at every spin, with one spare section per edge.
   reach=maxf(0,depth+RADIUS+.75)*tan(deg_to_rad(view.fov)*.5)+SLICE*1.5+.08
 var spin_x:=Basis(Vector3.RIGHT,turned)
 var drawn:=0
 var used:=0
 slots.clear()
 for i in drum.instance_count:
  var x:=-HALF_DECK+(i+.5)*SLICE
  if absf(x-gap)<half_gap+SLICE*.35: continue
  if absf(x-center)<=reach:
   drum.set_instance_transform(drawn,Transform3D(spin_x,Vector3(x,rolled.y,rolled.z)))
   drum.set_instance_custom_data(drawn,Color(i%4,0,0,0))
   drawn+=1
  under.set_instance_transform(used,Transform3D(Basis.IDENTITY,Vector3(x+.7,at.y+.035,at.z+1.5)))
  slots.append(x)
  used+=1
 drum.visible_instance_count=drawn
 under.visible_instance_count=used if lift>-1 else 0
 # Every open side gets its plate.
 var ends:=0
 for n in used:
  for way in [-1,1]:
   var beside:int=n+way
   if beside>=0 and beside<used and absf(slots[beside]-slots[n])<SLICE*1.5 or ends==4: continue
   var spin:=spin_x*Basis(Vector3.UP,0.0 if way>0 else PI)
   caps.set_instance_transform(ends,Transform3D(spin,Vector3(slots[n]+way*SLICE*.5,rolled.y,rolled.z)))
   ends+=1
 caps.visible_instance_count=ends

# Its fire lights the road, the squad and her, on both sides of the gap.
func burn(siege,now:float):
 paint.set_shader_parameter("clock",now)
 if not drum_node.visible or slots.is_empty() or drum_node.scale.x<.5 or rolled.y<.4: return
 var from:=slots[0]
 for n in slots.size():
  if n+1<slots.size() and slots[n+1]-slots[n]<SLICE*1.5: continue
  siege.shine(Vector3(from,rolled.y,rolled.z+1.4),Vector3(slots[n],rolled.y,rolled.z+1.4),5.0,.95+.12*sin(now*21+n),Color(1,.45,.12,1))
  for part in 3: siege.shed(Vector3(lerpf(from,slots[n],(part+.5)/3.0),0,rolled.z+3.2),7.5,Color(1,.48,.14,.42))
  if n+1<slots.size(): from=slots[n+1]

func focus()->Vector3: return place_of("Spine2")+root.global_basis*Vector3(0,0,.5)
func hand(side:int)->Vector3: return place_of(("Left" if side>0 else "Right")+"Hand")

func fall(time:float):
 root.visible=time>=0 and time<1.0
 drum_node.hide()
 if not root.visible: return
 # Sampled from the pose he died in, so any frame rate falls alike.
 var tip:=1.35*smoothstep(0,.75,time)
 root.transform=Transform3D(Basis(Vector3.RIGHT,-tip)*died.basis,died.origin+Vector3(0,-1.2*time*time*died.basis.get_scale().y,0))
