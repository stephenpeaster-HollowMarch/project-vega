extends RefCounted

# The hornet squadron (src/squadron.gd) on the bridge: the hornets of the second
# army, side by side over her troops, each with a bomb under it. They dart in
# from the sky over the gate, and whoever is left drops the bomb and climbs away.
const MOST:=5
const SIZE:=5.8 # metres: five of them side by side, wings apart
const ROW:=668.0 # over the first soldiers
const LANDS:=742.0
const NARROW:=[.70,.70,.70,.62,.52] # by how many there are: all of them stay in the picture
const HIGH:=.84 # how high they hover, in their own sizes
const BOMB:=.46
var hornets:=MultiMesh.new()
var shades:=MultiMesh.new()
var bombs:=MultiMesh.new()
var nodes:=[]
var seen:=-100.0 # when this flight began
var gone:=[] # what has been shown already: shot down, landed

func _init(parent:Node3D,quad:Mesh,charge:Mesh):
 for pair in [[hornets,0,quad],[shades,-1,quad],[bombs,0,charge]]:
  var many:MultiMesh=pair[0]
  many.transform_format=MultiMesh.TRANSFORM_3D
  many.use_colors=true
  many.use_custom_data=many!=bombs
  many.mesh=pair[2]
  many.instance_count=MOST
  many.visible_instance_count=0
  var unit:=MultiMeshInstance3D.new()
  unit.multimesh=many
  unit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  unit.custom_aabb=AABB(Vector3(-60,-5,-260),Vector3(120,80,300))
  if many!=bombs:
   var ink:=ShaderMaterial.new()
   ink.shader=preload("res://stage/troop.gdshader")
   ink.set_shader_parameter("sheet",preload("res://stage/troops.png"))
   ink.render_priority=pair[1]
   unit.material_override=ink
  unit.hide()
  parent.add_child(unit)
  nodes.append(unit)

func inks()->Array: return [nodes[0].material_override,nodes[1].material_override]

func across(s,i:int)->float: return 270+(s.column(i)-270)*NARROW[clampi(s.size()-1,0,4)]

# Across, up the road, height in sizes, how much of its size: at this moment.
func pose(s,i:int,now:float)->Vector4:
 var age:float=now-s.began-.10*absf(i-(s.size()-1)*.5)
 var come:float=1-pow(1-clampf(age/(s.COMES-.15),0,1),3)
 var out:=Vector4(lerpf(270,across(s,i),come),lerpf(150,ROW,come),lerpf(3.2,HIGH,come)+.05*sin(now*5+i*1.9),lerpf(.42,1,come))
 if s.bombs[i]>=0:
  # Lighter now: a jolt up, then off over her head.
  var t:float=now-s.bombs[i]
  out.z+=.10*sin(minf(t/.25,1)*PI)+maxf(0,t-.25)*maxf(0,t-.25)*2.6
 return out

func body(b,i:int)->Vector3:
 var p:=pose(b.squadron,i,b.time)
 return Vector3(p.x,p.y,(p.z+.42)*SIZE*p.w)

func sync(b,spot:Callable,siege):
 var s=b.squadron
 var on:bool=b.squadrons and s.size()>0 and b.time>=s.began and b.time<s.ends()+.4
 for node in nodes: node.visible=on
 if not on:
  seen=-100
  return
 if seen!=s.began:
  seen=s.began
  gone=[]
  for i in s.size()*2: gone.append(false)
 var used:=0
 var held:=0
 for i in s.size():
  var p:=pose(s,i,b.time)
  var at:Vector3=spot.call(p.x,p.y)
  if s.shot[i]>=0: continue # a round burst in the air, drawn by main.gd
  var size:=SIZE*p.w
  var left:float=s.left(i,b.time) if b.time>=s.opens(i) else 1.0
  var glow:=Color(1,.16,.10,.55*(1-smoothstep(.0,.30,left))*(.6+.4*sin(b.time*22))) if s.bombs[i]<0 else Color(0,0,0,0)
  if p.z<6:
   for dark in 2:
    var many:MultiMesh=shades if dark else hornets
    many.set_instance_transform(used,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),at))
    many.set_instance_color(used,glow)
    many.set_instance_custom_data(used,Color(8+int(b.time*22+i*3)%8,p.z,dark,0))
   used+=1
  # The bomb hangs between its arms until it lets go.
  var hang:=at+Vector3(0,(p.z+.02)*size,.4)
  var spin:=0.0
  if s.bombs[i]>=0:
   var f:=clampf((b.time-s.bombs[i])/s.FALL,0,1)
   if f>=1:
    if not gone[s.size()+i]:
     gone[s.size()+i]=true
     var down:Vector3=spot.call(s.column(i),LANDS)
     siege.burst(down,b.time,9.5)
     siege.scar(down,b.time,8.0)
    continue
   var from:Vector3=spot.call(across(s,i),ROW)+Vector3(0,(HIGH+.02)*SIZE,.4)
   hang=from.lerp(spot.call(s.column(i),LANDS),f)
   hang.y=from.y*(1-f*f)
   spin=f*2.4
  bombs.set_instance_transform(held,Transform3D(Basis(Vector3.RIGHT,spin).scaled(Vector3.ONE*BOMB*p.w),hang))
  bombs.set_instance_color(held,Color.WHITE.lerp(Color(2.4,1.3,1.1),glow.a))
  held+=1
 hornets.visible_instance_count=used
 shades.visible_instance_count=used
 bombs.visible_instance_count=held
