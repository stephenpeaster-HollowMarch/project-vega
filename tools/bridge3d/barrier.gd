extends RefCounted

# Draws the laser gates and the war train that roll down the road. The mesh is built once
# when one is announced and then only moves.
const Hazards=preload("res://src/hazards.gd")
const SIZE:=Vector2(1024,852)
const NOSE:=Rect2(248,0,340,325)
const ROOF:=Rect2(596,0,300,410)
const SIDE:=Rect2(4,526,1016,319)
const TRAIN_WIDE:=9.4
const TRAIN_TALL:=8.6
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

# Four corners from the top left, clockwise, with a piece of the sheet.
func face(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,cut:Rect2,tint:=Color.WHITE):
 var from:=cut.position/SIZE
 var to:=cut.end/SIZE
 st.set_color(tint)
 for corner in [[a,from],[b,Vector2(to.x,from.y)],[c,to],[a,from],[c,to],[d,Vector2(from.x,to.y)]]:
  st.set_uv(corner[1])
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
   for x in [left,right]:
    # Its shadow lies in front of the pylon.
    face(beams,Vector3(x-1.5,.03,z),Vector3(x+1.5,.03,z),Vector3(x+3.6,.03,z+3.4),Vector3(x+.6,.03,z+3.4),Rect2(Vector2.ZERO,SIZE),Color(0,0,0,.5))
    upright(st,x-1.75,x+1.75,7.6,z+.1,PYLON)
   # Red light spills onto the road under the beams.
   face(beams,Vector3(left,.04,z-1.8),Vector3(right,.04,z-1.8),Vector3(right,.04,z+2.2),Vector3(left,.04,z+2.2),Rect2(Vector2.ZERO,SIZE),Color(1,0,0,.5))
   for k in 5:
    var y:=1.35+k*1.15
    face(beams,Vector3(left,y+.5,z),Vector3(right,y+.5,z),Vector3(right,y-.5,z),Vector3(left,y-.5,z),Rect2(Vector2.ZERO,SIZE))
 body.mesh=st.commit()
 light.mesh=beams.commit()
 built=h.born

func rolling_stock(h:Hazards,st:SurfaceTool,beams:SurfaceTool):
 var middle:=metres(362 if h.side>0 else 178)
 var left:=middle-TRAIN_WIDE*.5
 var right:=middle+TRAIN_WIDE*.5
 var back:float=-h.TRAIN_LONG
 var lean:=-2.6
 var inset:=.95
 face(beams,Vector3(left+inset,.03,back),Vector3(right+2.6,.03,back),Vector3(right+3.4,.03,3.6),Vector3(left+.8,.03,3.6),Rect2(Vector2.ZERO,SIZE),Color(0,0,.3,.5))
 face(st,Vector3(left,TRAIN_TALL,lean),Vector3(right,TRAIN_TALL,lean),Vector3(right,0,0),Vector3(left,0,0),NOSE)
 for k in 3:
  var z1:=lerpf(back,lean,(k+1)/3.0)
  var z0:=lerpf(back,lean,k/3.0)
  face(st,Vector3(left+inset,TRAIN_TALL-.1,z0),Vector3(right-inset,TRAIN_TALL-.1,z0),Vector3(right-inset,TRAIN_TALL-.1,z1),Vector3(left+inset,TRAIN_TALL-.1,z1),ROOF)
 # Only the flank that faces the free lane can be seen.
 var flank:=left+inset if h.side>0 else right-inset
 face(st,Vector3(flank,TRAIN_TALL,-.4),Vector3(flank,TRAIN_TALL,back),Vector3(flank,0,back),Vector3(flank,0,-.4),SIDE,Color(.86,.88,.95))

func sync(h:Hazards,now:float,here:float):
 root.visible=h!=null and h.active(now)
 if not root.visible: return
 if built!=h.born: build(h)
 var up:=smoothstep(0,.7,now-h.born)
 for part in [paint,laser]:
  part.set_shader_parameter("clock",now)
  part.set_shader_parameter("rise",up)
  part.set_shader_parameter("here",1000.0 if h.train else here)
 root.position.z=h.front(now)
