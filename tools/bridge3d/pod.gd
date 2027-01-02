extends RefCounted

# The weapon canister that a big robot leaves. It is a thing on the road, not a
# picture over the game: whoever stands nearer to us covers it, she too
# (Stephen, December 30: never a power-up over her).
const WIDE:=1.86 # metres, the whole picture of the canister
const LEAP:=.18 # into her hands
const HIGH:=1.02
const SHEET:=preload("res://assets/arcade/cores.png")
# AMONG THE SOLDIERS, NOT OVER THEM (Stephen, 198, January 1: "I do not like how the power up appears over the troops. Maybe they could just be
# kind of see through. Also, it should have a directional shadow."). 0: as before. 1: it stands in their ranks, whoever stands behind it is
# hidden by it, whoever stands in front of it turns see-through (bridge.gd). 2: the canister itself is see-through. Both with a true shadow.
static var among:=0
const SUN:=Vector3(.42,0,.53) # a shadow reaches this far for every metre of height, as the soldiers' do
var parts:=[]
var solid:=ShaderMaterial.new()
var over:Material

func _init(parent:Node3D):
 for i in 4:
  var node:=MeshInstance3D.new()
  if i!=2:
   var card:=QuadMesh.new()
   card.size=Vector2.ONE
   node.mesh=card
  else:
   var sheet:=PlaneMesh.new()
   sheet.size=Vector2.ONE
   node.mesh=sheet
  var paint:=ShaderMaterial.new()
  paint.shader=preload("res://stage/pod.gdshader")
  paint.set_shader_parameter("part",i)
  if i==0 or i==3: paint.set_shader_parameter("sheet",SHEET)
  paint.render_priority=[5,4,1,1][i]
  node.material_override=paint
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.hide()
  parent.add_child(node)
  parts.append(node)
 over=parts[0].material_override
 solid.shader=preload("res://stage/pod_solid.gdshader")
 solid.set_shader_parameter("sheet",SHEET)
 solid.render_priority=1 # before the soldiers, and it leaves its depth behind: they stand before or behind it

var stands_at:=Vector3.INF # where it stands on the road, for the soldiers in front of it
func sync(b,stage,hand:Vector3):
 var c=b.cores
 var now:float=b.time
 var rest:float=now-c.dropped_at-c.FLY
 var lies:bool=c.lying and rest>=0
 var leap:float=(now-c.armed_at)/LEAP if c.armed_at>0 and c.arm>=0 else 9.0
 var gone:float=(now-c.lost_at)/.5
 var jumps:bool=not c.lying and leap<1
 var fades:bool=not c.lying and not jumps and gone>=0 and gone<1
 for node in parts: node.visible=b.drops and b.result=="" and (lies or jumps or fades)
 parts[3].visible=parts[3].visible and among>0
 parts[0].material_override=solid if among==1 and lies else over
 stands_at=Vector3.INF
 if not parts[0].visible: return
 var spot:Vector3=stage.actor_world(c.at.x,c.at.y)
 # It blinks before it goes.
 var shown:float=1.0 if not lies or c.fading(now)>=1 or c.blink(now)%2==0 else .16
 var size:=1.0
 var at:Vector3=spot+Vector3.UP*(HIGH+.09*sin(now*2.6))
 if jumps:
  at=at.lerp(hand,leap*leap)+Vector3.UP*1.3*sin(leap*PI)
  size=1-.4*leap
 elif fades:
  size=(1-gone)*(1-gone)
  shown=1-gone
 if lies: stands_at=spot
 for i in 4:
  var paint:ShaderMaterial=parts[i].material_override
  paint.set_shader_parameter("clock",now)
  paint.set_shader_parameter("kind",float(c.kind))
  paint.set_shader_parameter("tint",stage.lamps.CORES[c.kind])
  paint.set_shader_parameter("turn",now*(.42 if lies else 2.4))
  paint.set_shader_parameter("shown",shown*(1-leap if jumps and i>=2 else 1.0)*(.58 if among==2 and i==0 and lies else 1.0))
  paint.set_shader_parameter("blob",0.0 if among>0 else 1.0)
  paint.set_shader_parameter("land",maxf(0,1-rest/.3) if lies else 0.0)
 var lens:=Basis(Vector3.RIGHT,-.2443461)
 parts[0].transform=Transform3D(lens.scaled(Vector3.ONE*WIDE*size),at)
 parts[1].transform=Transform3D(lens.scaled(Vector3.ONE*WIDE*1.9*size),at-Vector3.BACK*.12)
 parts[2].transform=Transform3D(Basis.IDENTITY.scaled(Vector3(WIDE*2.1,1,WIDE*2.1)),spot+Vector3.UP*.045)
 # The sun lays its own drawing along the road, further away the higher it floats.
 parts[3].transform=Transform3D(Basis(Vector3.RIGHT*WIDE*size,SUN*WIDE*size,Vector3.UP),Vector3(at.x,spot.y+.035,at.z)+SUN*(at.y-spot.y))
