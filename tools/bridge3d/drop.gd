extends RefCounted

# Her weapon on the road before a run: it hovers, turns and glows until she
# runs onto it, then jumps into her hands.
const WIDE:=3.9
const TURN:=.42 # turns a second
const LEAP:=.26
const TINTS:=[Color("ffae3a"),Color("b06aff")]
var gun:=MeshInstance3D.new()
var paint:=ShaderMaterial.new()
var pool:=MeshInstance3D.new()
var pool_paint:=StandardMaterial3D.new()
var dark:=MeshInstance3D.new()
var loaded:=-1

func _init(parent:Node3D,soft:Texture2D):
 var card:=QuadMesh.new()
 card.size=Vector2.ONE
 gun.mesh=card
 paint.shader=preload("res://stage/drop.gdshader")
 paint.render_priority=5
 gun.material_override=paint
 for flat in [pool,dark]:
  var sheet:=PlaneMesh.new()
  sheet.size=Vector2.ONE
  flat.mesh=sheet
  parent.add_child(flat)
 pool_paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 pool_paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 pool_paint.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 pool_paint.albedo_texture=soft
 pool_paint.render_priority=1
 pool.material_override=pool_paint
 var ink:=StandardMaterial3D.new()
 ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 ink.albedo_texture=soft
 ink.albedo_color=Color(.04,.05,.12,.55)
 dark.material_override=ink
 for part in [gun,pool,dark]:
  part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  part.hide()
 parent.add_child(gun)

func sync(b,spot:Vector3,hand:Vector3):
 var gone:float=b.time-b.armed_at
 var here:bool=b.bare()
 var leaping:bool=b.opened_as==b.Opening.BARE and not here and gone>=0 and gone<.7
 for part in [gun,pool,dark]: part.visible=here or leaping
 if not here and not leaping:
  # Its pictures are only needed at the start.
  if loaded>=0 and gone>1:
   paint.set_shader_parameter("sheet",null)
   loaded=-1
  return
 if loaded!=b.hero:
  loaded=b.hero
  paint.set_shader_parameter("sheet",load("res://stage/%s_drop.png"%["vega","nyx"][b.hero]))
 var tint:Color=TINTS[b.hero]
 var beat:=.5+.5*sin(b.time*3.4)
 var leap:=clampf(gone/LEAP,0,1) if leaping else 0.0
 var float_at:=spot+Vector3.UP*(2.0+.22*sin(b.time*2.2))
 gun.position=float_at.lerp(hand,leap*leap)
 var size:=WIDE*(1-.45*leap)
 gun.scale=Vector3(size,size*(154.0/252 if b.hero==1 else 150.0/252),1)
 paint.set_shader_parameter("frame",b.time*TURN*64+leap*24)
 paint.set_shader_parameter("burn",leap*.45)
 paint.set_shader_parameter("shown",1-smoothstep(.55,1.0,leap))
 var ripple:=clampf(gone/.6,0,1) if leaping else 0.0
 pool.position=spot+Vector3.UP*.03
 pool.scale=Vector3.ONE*(7.2+.9*beat+13*ripple)
 pool_paint.albedo_color=Color(tint,(.62+.30*beat)*(1-ripple)*(1.0 if here else 1.6))
 dark.position=spot+Vector3.UP*.02
 dark.scale=Vector3(3.6,1,1.5)*(1-.1*sin(b.time*2.2))
 dark.visible=here
