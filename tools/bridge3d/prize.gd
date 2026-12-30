extends RefCounted

# Sometimes there is more than coins in the golden score: a special soldier
# drops out of it, lands in the gold on the road and runs to his place in the
# squad (docs/payout.md). The head count changes when he arrives.
const Heavies:=preload("res://stage/heavies.gd")
const DROP:=.62
const STAND:=.30
var body:=MeshInstance3D.new()
var paint:=ShaderMaterial.new()
var side:=1.0

func _init(parent:Node3D,quad:ArrayMesh):
 paint.shader=preload("res://stage/prize.gdshader")
 paint.set_shader_parameter("sheet",preload("res://stage/allies.png"))
 paint.render_priority=2
 quad.surface_set_material(0,paint)
 body.mesh=quad
 body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 body.custom_aabb=AABB(Vector3(-20,-20,-20),Vector3(40,40,40))
 body.hide()
 parent.add_child(body)

func sync(b,stage):
 var way:float=b.PRIZE_WAY
 var age:float=b.time-(b.prize_at-way)
 body.visible=b.showy and b.prize>=0 and b.stage>0 and age>=0 and age<way
 if not body.visible: return
 # Beside her, on the side where there is more road, never behind her.
 if age<.05: side=-1.0 if stage.hero.position.x>0 else 1.0
 var ground:Vector3=stage.actor_world(270+side*96,628)
 ground.y=0
 var home:Vector3=stage.ally_place(Heavies.PLACES[b.prize][mini(3,b.heavies.count[b.prize])])
 var size:float=stage.ALLY_CELL
 var at:=ground
 var lift:=0.0
 var col:=0
 var row:=2+2*int(b.prize)
 if age<DROP:
  var high:float=maxf(6,stage.coins.from.y-1.5)
  lift=high*(1-pow(age/DROP,2))
  size*=lerpf(.35,1,minf(1,age/.3))
 elif age>=DROP+STAND:
  var u:=(age-DROP-STAND)/(way-DROP-STAND)
  at=ground.lerp(home,smoothstep(0,1,u))
  row+=1
  col=int(fposmod(age*1.75,1.0)*8)
 at.y=lift
 # He gives a little in the knees when he lands.
 var bend:=.16*exp(-maxf(0,age-DROP)*11)*float(age>=DROP)
 body.transform=Transform3D(Basis(Vector3(size*stage.CELL_WIDTH*(1+bend*.6),0,0),Vector3(0,size*(1-bend),0),Vector3(0,0,size)),at)
 paint.set_shader_parameter("cell",Vector2(col,row))
 paint.set_shader_parameter("lift",lift)
 paint.set_shader_parameter("hot",1-smoothstep(.2,1.0,age))
