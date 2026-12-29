extends RefCounted

# Draws the obstacle that is rolling down the road. The mesh is built once
# when one is announced and then only moves.
const Hazards=preload("res://src/hazards.gd")
const SIZE:=Vector2(1024,1208)
const PANEL:=Rect2(4,4,440,338)
const DOOR:=Rect2(460,4,440,338)
const PYLON:=Rect2(4,353,240,517)
const NOSE:=Rect2(260,353,340,325)
const ROOF:=Rect2(620,353,300,410)
const SIDE:=Rect2(4,882,1016,319)
const EDGE:=12.6
const WALL_TALL:=7.4
const TRAIN_WIDE:=9.4
const TRAIN_TALL:=8.6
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
 var plain:=Rect2(110,140,60,40) # flat navy, for the tops
 match h.kind:
  Hazards.Kind.WALL:
   for span in [[-EDGE,metres(h.open_x-h.DOOR)],[metres(h.open_x+h.DOOR),EDGE]]:
    var wide:float=span[1]-span[0]
    if wide<.4: continue
    var tiles:=maxi(1,roundi(wide/8.2))
    for k in tiles:
     var left:float=span[0]+wide*k/tiles
     var right:float=span[0]+wide*(k+1)/tiles
     upright(st,left,right,WALL_TALL,0,PANEL)
     face(st,Vector3(left,WALL_TALL,-1.6),Vector3(right,WALL_TALL,-1.6),Vector3(right,WALL_TALL,0),Vector3(left,WALL_TALL,0),plain,Color(1.5,1.55,1.7))
   # The opening is 187 of the frame's 440 pixels.
   var half:float=h.DOOR*across*440/187.0
   var middle:float=(h.open_x-270)*across
   upright(st,middle-half,middle+half,WALL_TALL+.9,.25,DOOR)
  Hazards.Kind.GATES:
   for part in h.parts():
    var left:=metres(part[2])
    var right:=metres(part[3])
    var z:float=-part[0]
    for x in [left,right]: upright(st,x-1.75,x+1.75,7.6,z+.1,PYLON)
    for k in 5:
     var y:=1.35+k*1.15
     face(beams,Vector3(left,y+.5,z),Vector3(right,y+.5,z),Vector3(right,y-.5,z),Vector3(left,y-.5,z),Rect2(Vector2.ZERO,SIZE))
  Hazards.Kind.TRAIN:
   var middle:=metres(262+100 if h.side>0 else 278-100)
   var left:=middle-TRAIN_WIDE*.5
   var right:=middle+TRAIN_WIDE*.5
   var back:float=-h.TRAIN_LONG
   var lean:=-2.6
   face(st,Vector3(left,TRAIN_TALL,lean),Vector3(right,TRAIN_TALL,lean),Vector3(right,0,0),Vector3(left,0,0),NOSE)
   var inset:=.95
   for k in 3:
    var z1:=lerpf(back,lean,(k+1)/3.0)
    var z0:=lerpf(back,lean,k/3.0)
    face(st,Vector3(left+inset,TRAIN_TALL-.1,z0),Vector3(right-inset,TRAIN_TALL-.1,z0),Vector3(right-inset,TRAIN_TALL-.1,z1),Vector3(left+inset,TRAIN_TALL-.1,z1),ROOF)
   # Only the flank that faces the free lane can be seen.
   var flank:=left+inset if h.side>0 else right-inset
   face(st,Vector3(flank,TRAIN_TALL,-.4),Vector3(flank,TRAIN_TALL,back),Vector3(flank,0,back),Vector3(flank,0,-.4),SIDE,Color(.86,.88,.95))
 body.mesh=st.commit()
 light.mesh=beams.commit() if h.kind==Hazards.Kind.GATES else null
 built=h.born

func sync(h:Hazards,now:float,here:float):
 root.visible=h!=null and h.active(now)
 if not root.visible: return
 if built!=h.born: build(h)
 var up:=smoothstep(0,.7,now-h.born)
 for part in [paint,laser]:
  part.set_shader_parameter("clock",now)
  part.set_shader_parameter("rise",up)
  # The train keeps its height: it passes beside her.
  part.set_shader_parameter("here",here if h.kind!=Hazards.Kind.TRAIN else 1000.0)
 root.position.z=h.front(now)
