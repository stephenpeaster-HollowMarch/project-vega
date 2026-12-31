extends RefCounted

# Draws the laser gates and the war train that roll down the road. The mesh is built once
# when one is announced and then only moves.
const Hazards=preload("res://src/hazards.gd")
const SIZE:=Vector2(1024,852)
const TRAIN_WIDE:=9.4
const PYLON:=Rect2(0,0,240,516)
const EDGE:=13.3 # out to the railing, so no gap looks like a way through
var root:=Node3D.new()
var body:=MeshInstance3D.new()
var light:=MeshInstance3D.new()
var paint:=ShaderMaterial.new()
var laser:=ShaderMaterial.new()
var built:=-INF
var across:=1.0

func _init(parent:Node3D,strafe:float):
 across=strafe
 paint.shader=preload("res://stage/barrier.gdshader")
 paint.set_shader_parameter("sheet",preload("res://stage/barriers.png"))
 laser.shader=preload("res://stage/laser.gdshader")
 laser.render_priority=2
 body.material_override=paint
 light.material_override=laser
 for part in [body,light]:
  part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  root.add_child(part)
 parent.add_child(root)
 root.hide()

func metres(x:float)->float: return clampf((x-270)*across,-EDGE,EDGE)

# Which post each corner belongs to: where it stands on the road, and where it stands
# folded together in the tunnel. Corners left of `split` go with the first.
const FOLDED:=1.7
var posts:=[Vector2.ZERO,Vector2.ZERO]
var split:=0.0
# Four corners from the top left, clockwise, with a piece of the sheet.
func face(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,cut:Rect2,tint:=Color.WHITE):
 var from:=cut.position/SIZE
 var to:=cut.end/SIZE
 st.set_color(tint)
 for corner in [[a,from],[b,Vector2(to.x,from.y)],[c,to],[a,from],[c,to],[d,Vector2(from.x,to.y)]]:
  st.set_uv(corner[1])
  st.set_uv2(posts[0] if corner[0].x<=split else posts[1])
  st.add_vertex(corner[0])

func upright(st:SurfaceTool,left:float,right:float,tall:float,z:float,cut:Rect2,tint:=Color.WHITE):
 face(st,Vector3(left,tall,z),Vector3(right,tall,z),Vector3(right,0,z),Vector3(left,0,z),cut,tint)

func build(h:Hazards):
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var beams:=SurfaceTool.new()
 beams.begin(Mesh.PRIMITIVE_TRIANGLES)
 if h.train: rolling_stock(h,st,beams)
 else:
  for gate in h.count:
   var reach:=h.span(gate)
   var left:=metres(reach.x)
   var right:=metres(reach.y)
   var z:float=-h.gap*gate
   var both:=[Vector2(left,-FOLDED),Vector2(right,FOLDED)]
   split=(left+right)*.5
   for x in [left,right]:
    posts=[both[0],both[0]] if x==left else [both[1],both[1]]
    # Its shadow lies in front of the pylon.
    face(beams,Vector3(x-1.5,.03,z),Vector3(x+1.5,.03,z),Vector3(x+3.6,.03,z+3.4),Vector3(x+.6,.03,z+3.4),Rect2(Vector2.ZERO,SIZE),Color(0,0,0,.5))
    upright(st,x-1.75,x+1.75,7.6,z+.1,PYLON)
   # Red light spills onto the road under the beams.
   posts=both
   face(beams,Vector3(left,.04,z-1.8),Vector3(right,.04,z-1.8),Vector3(right,.04,z+2.2),Vector3(left,.04,z+2.2),Rect2(Vector2.ZERO,SIZE),Color(1,0,0,.5))
   for k in 5:
    var y:=1.35+k*1.15
    face(beams,Vector3(left,y+.5,z),Vector3(right,y+.5,z),Vector3(right,y-.5,z),Vector3(left,y-.5,z),Rect2(Vector2.ZERO,SIZE))
 body.mesh=null if h.train else st.commit()
 light.mesh=beams.commit()
 for part in [paint,laser]: part.set_shader_parameter("gap",h.gap)
 for part in [body,light]: part.custom_aabb=AABB(Vector3(-20,-2,-240),Vector3(40,24,300))
 laser.set_shader_parameter("train",h.train)
 built=h.born

# The furnace locomotive and its wagon, whole models (art/models/README.md).
# Along the road they are pressed together a little, so the train is as long as
# its rules say and shows everything that hits.
const LOCO:=preload("res://stage/train_loco.glb")
const WAGON:=preload("res://stage/train_wagon.glb")
const LOCO_SIZE:=Vector3(14.2,18.0,17.4) # length, height, width
const WAGON_SIZE:=Vector3(12.6,19.6,20.5)
var train:Node3D
var steel:=[]
func part_of(scene:PackedScene,size:Vector3,at:Vector3)->MeshInstance3D:
 var holder:=scene.instantiate()
 var piece:MeshInstance3D=holder.find_children("*","MeshInstance3D",true,false)[0]
 piece.get_parent().remove_child(piece)
 holder.queue_free()
 piece.owner=null
 var ink:=ShaderMaterial.new()
 ink.shader=preload("res://stage/train.gdshader")
 ink.set_shader_parameter("skin",(piece.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture)
 steel.append(ink)
 piece.material_override=ink
 piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 # The models look along x. Here the nose points down the road, at her.
 piece.transform=Transform3D(Basis(Vector3(0,0,size.x),Vector3(0,size.y,0),Vector3(-size.z,0,0)),at)
 train.add_child(piece)
 return piece

func assemble():
 train=Node3D.new()
 root.add_child(train)
 part_of(LOCO,LOCO_SIZE,Vector3(0,.268*LOCO_SIZE.y,-LOCO_SIZE.x*.5))
 part_of(WAGON,WAGON_SIZE,Vector3(0,.2066*WAGON_SIZE.y,-LOCO_SIZE.x-WAGON_SIZE.x*.5+.2))

# Under steam in the tunnel: smoke rolls out under the lintel and up along the wall.
func smoulder(siege,nose:Vector3,age:float,now:float):
 for k in 7:
  var beat:=floorf(now*5)-k
  var old:=(now*5-beat)/7.0
  if old>1 or age<old*1.4: continue
  siege.puff(nose+Vector3((fposmod(beat*.618,1)-.5)*1.4*old+.9*old,6.6+6.4*old,1.0+2.0*old),1.5+3.6*old,old,fposmod(beat*.37,1),Color(.30,.28,.33,1).lerp(Color(1,.55,.25),.6*(1-smoothstep(0,.3,old))))
 siege.batch.visible_instance_count=siege.used
 siege.node.visible=siege.used>0

# Smoke, fire and headlights, painted into the shared light of the scene.
func burn(siege,now:float):
 if not root.visible or train==null or not train.visible: return
 var h:=riding
 var big:=ahead.y
 var nose:Vector3=root.position+Vector3(train.position.x*big,0,0)
 var out:=ahead.w
 if out<=0:
  smoulder(siege,nose,now-h.born,now)
  return
 # The furnace throws its glow ahead of it, over the road and the squad.
 var breath:=.85+.15*sin(now*23)
 siege.burn(nose+Vector3(0,3.6,2.4),7.5,1.35*breath*out,Color(1,.46,.12,1))
 siege.shed(nose+Vector3(0,0,4.6),11.0,Color(1,.50,.15,.62*breath*out))
 # Two lamps sweep the road in front.
 for side in [-1,1]: siege.shine(nose+Vector3(side*2.1,1.0,3),nose+Vector3(side*3.0,.3,22),3.2,.62*out,Color(1,.90,.62,1))
 for side in [-1,1]: siege.shed(nose+Vector3(side*2.6,0,14),6.0,Color(1,.88,.60,.34*out))
 # Thick puffs out of the chimney stay behind in the air.
 var pace:float=h.pace()
 for k in 9:
  var beat:=floorf(now*9)-k
  var age:=(now*9-beat)/9.0
  if age>1: continue
  var was:=nose.z-pace*age-2.6
  if was<line_of(MOUTH_ROW): continue
  var drift:=Vector3((fposmod(beat*.618,1)-.5)*1.6+1.3*age,9.2+5.2*age-1.2*age*age,was)
  siege.puff(Vector3(nose.x,0,0)+drift,3.4+3.2*age,age,fposmod(beat*.37,1),Color(.34,.32,.36,1).lerp(Color(1,.62,.32),.55*(1-smoothstep(0,.14,age))))
 # Steam from both cylinders, down at the wheels.
 for k in 6:
  var beat:=floorf(now*12)-k
  var age:=(now*12-beat)/6.0
  if age>1: continue
  var side:=-1.0 if posmod(int(beat),2)==0 else 1.0
  var was:=nose.z-pace*age*.5-3.0
  if was<line_of(MOUTH_ROW): continue
  siege.puff(Vector3(nose.x+side*(3.4+2.6*age),.9+1.5*age,was),1.5+2.0*age,age,fposmod(beat*.71,1),Color(.95,.97,1,1))
 siege.batch.visible_instance_count=siege.used
 siege.node.visible=siege.used>0

# While the lane is marked the train stands deep in the tunnel of the fortress: only its
# fire and its smoke are seen. Then it bursts out, and long before it can touch anybody
# it is exactly where its rules say (Stephen, December 31: it has to make sense).
# Rows are lines on the screen, as in bridge.gd.
const DEEP_ROW:=219.0 # where it waits, on the painted floor of the tunnel
const MOUTH_ROW:=226.0
const VANISH_ROW:=204.0 # where the lines of the painted tunnel meet
const SETS_OUT:=.55 # this long before the rules let it go
const ON_TIME:=1.4 # and this long after that it has caught up with them
const FITS:=.74 # so high it goes through the opening
var ahead:=Vector4(-88,1,0,1) # where its nose is, how large, how high the floor, how lit
var aside:=0.0 # how much closer to the middle its lane runs in there
func row_of(z:float)->float: return 480+z*6.09616/(1-z*.019548)
func line_of(y:float)->float: return (y-480)/(10.886*(.56+(y-480)*.0017957))
func set_out(h:Hazards,now:float):
 var at:float=h.front(now)
 var since:float=now-h.born-h.warn
 if since>=ON_TIME:
  ahead=Vector4(at,1,0,1)
  aside=0
  return
 var span:=SETS_OUT+ON_TIME
 var u:=clampf((since+SETS_OUT)/span,0,1)
 # A smooth start from standing, and at the end the very speed of the rules.
 var there:float=h.FAR+h.pace()*ON_TIME
 var end:=row_of(there)
 var speed:float=(end-row_of(there-h.pace()*.01))/.01*span
 var row:=DEEP_ROW*(2*u*u*u-3*u*u+1)+end*(3*u*u-2*u*u*u)+speed*(u*u*u-u*u)
 var sunk:=maxf(0,MOUTH_ROW-row)
 aside=sunk/(MOUTH_ROW-VANISH_ROW)
 ahead=Vector4(line_of(row+sunk),lerpf(FITS,1,smoothstep(MOUTH_ROW,end,row)),sunk/(45*(.56+(row+sunk-480)*.0017957)),smoothstep(MOUTH_ROW-4,MOUTH_ROW+22,row))

# The laser gates roll out of the tunnel one behind the other, folded together and dark.
# On the road the posts drive apart, then the lasers come on (Stephen, December 31).
const FOLLOWS:=.38 # one gate after the other
const SETTLES:=.7 # so long after the warning the first is where the rules have it
var spots:=PackedVector4Array([Vector4.ZERO,Vector4.ZERO,Vector4.ZERO,Vector4.ZERO])
var states:=PackedVector4Array([Vector4.ZERO,Vector4.ZERO,Vector4.ZERO,Vector4.ZERO])
var inside:=0.0 # 1 while one is still in the tunnel
func line_up(h:Hazards,now:float,here:float):
 inside=0
 for gate in h.count:
  var starts:=FOLLOWS*gate
  var ends:float=h.warn+SETTLES+FOLLOWS*gate
  var age:float=now-h.born
  var at:float=h.front(now)-h.gap*gate
  if age>=ends:
   spots[gate]=Vector4(at,1,0,1)
   # Behind her they sink away, so no post stands before the camera (his word).
   states[gate]=Vector4(1,1,1-smoothstep(here+.6,here+4,at),0)
   continue
  var span:=ends-starts
  var u:=clampf((age-starts)/span,0,1)
  var there:float=h.front(h.born+ends)-h.gap*gate
  var end:=row_of(there)
  var speed:float=(end-row_of(there-h.pace()*.01))/.01*span
  var row:=DEEP_ROW*(2*u*u*u-3*u*u+1)+(end-DEEP_ROW)*1.5*(u*u*u-2*u*u+u)+end*(3*u*u-2*u*u*u)+speed*(u*u*u-u*u)
  var sunk:=maxf(0,MOUTH_ROW-row)
  var day:=smoothstep(MOUTH_ROW-3,MOUTH_ROW+10,row)
  inside=maxf(inside,1-day)
  spots[gate]=Vector4(line_of(row+sunk),lerpf(.70,1,smoothstep(MOUTH_ROW,end,row)),sunk/(45*(.56+(row+sunk-480)*.0017957)),smoothstep(.30,.68,u))
  # They flicker twice before they hold.
  var on:=smoothstep(.72,.90,u)
  states[gate]=Vector4(on*(1.0 if u>.90 else .35+.65*float(fmod(u*31,1.0)>.45)),day,1,0)

# For the painting of the fortress: where across the road its fire burns, and how bright.
func fire(h:Hazards,now:float)->Vector2:
 if h==null or not h.train or not h.active(now) or train==null: return Vector2.ZERO
 return Vector2(train.position.x*ahead.y+root.position.x,(1-ahead.w)*smoothstep(0,.5,now-h.born))

var riding:Hazards
func rolling_stock(h:Hazards,_st:SurfaceTool,beams:SurfaceTool):
 riding=h
 if train==null: assemble()
 var middle:=metres(362 if h.side>0 else 178)
 train.position.x=middle
 var left:=middle-TRAIN_WIDE*.5
 var right:=middle+TRAIN_WIDE*.5
 var back:float=-h.TRAIN_LONG
 var inset:=1.6
 face(beams,Vector3(left+inset,.03,back),Vector3(right+2.4,.03,back),Vector3(right+2.8,.03,3.4),Vector3(left+inset-.2,.03,3.4),Rect2(Vector2.ZERO,SIZE),Color(0,0,.3,.5))

func sync(h:Hazards,now:float,here:float):
 root.visible=h!=null and h.active(now)
 if not root.visible: return
 if built!=h.born: build(h)
 if not h.train: line_up(h,now,here)
 for part in [paint,laser]:
  part.set_shader_parameter("clock",now)
  part.set_shader_parameter("spots",spots)
  part.set_shader_parameter("states",states)
 root.position=Vector3.ZERO
 root.scale=Vector3.ONE
 if h.train:
  set_out(h,now)
  # What is still inside the tunnel is pressed flat behind the opening.
  var mouth:=line_of(MOUTH_ROW)-3
  root.position=Vector3(-metres(362 if h.side>0 else 178)*ahead.y*aside,ahead.z,ahead.x)
  root.scale=Vector3(ahead.y,ahead.y,ahead.y*clampf((ahead.x-mouth)/(h.TRAIN_LONG*ahead.y),.04,1))
 if train:
  train.visible=h.train
  if h.train:
   var out:=ahead.w
   # The engine shakes the whole train, the wagon sways behind it.
   train.position.y=.05*absf(sin(now*41))
   for k in steel.size():
    steel[k].set_shader_parameter("clock",now)
    steel[k].set_shader_parameter("shown",out)
