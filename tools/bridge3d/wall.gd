extends RefCounted

# The barricade, chosen by Stephen on December 29: heavy pylons with a glowing
# core, panes of light between them, a power box with cables at their feet.
# Its light tells how much is left: full, then thin, and at the end it blinks
# in a yellowish light. Never red, red is for things that hurt her.
const PYLON:=preload("res://stage/wall_pylon.glb")
const BOX:=preload("res://stage/wall_box.glb")
const TALL:=4.0
const MANY:=5
const WARN:=.24 # share of its strength when it starts to blink
const BLUE:=Color(.36,.80,1.0)
const AMBER:=Color(1.0,.78,.26)
const FALLS:=.75
# Its halves come in from both sides of the bridge along the rail on the road and lock in
# the middle (Stephen, December 31: nothing shoots up out of a smooth road). Broken, they
# are drawn back the same way.
const SLIDES:=.36 # seconds
const RAILING:=13.2 # nothing of it is seen beyond, in metres
var parts:=[] # [node, where it stands, which half it belongs to]
func slide(out:float,knock:float):
 for part in parts:
  var x:float=part[1]+part[2]*(1-out)*(RAILING if part[2]<0 else RAILING-first_right)
  part[0].position.x=x+part[2]*knock
  part[0].visible=absf(x)<RAILING
var first_right:=0.0 # the innermost post of the right half
var root:=Node3D.new()
var iron:=ShaderMaterial.new()
var iron_box:=ShaderMaterial.new()
var light:=ShaderMaterial.new()
var up_at:=-100.0
var down_at:=-100.0
var stood:=false
var strength:=0.0
var ground:=Node3D.new()
var strip:MeshInstance3D # the shadow of the whole rail
var shade:=StandardMaterial3D.new()
var glow:=0.0
var tint:=BLUE

func piece(scene:PackedScene,ink:ShaderMaterial,size:float,at:Vector3,turn:=0.0):
 var holder:=scene.instantiate()
 var part:MeshInstance3D=holder.find_children("*","MeshInstance3D",true,false)[0]
 part.get_parent().remove_child(part)
 holder.queue_free()
 part.owner=null
 ink.shader=preload("res://stage/wall_iron.gdshader")
 ink.set_shader_parameter("skin",(part.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture)
 part.material_override=ink
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 part.transform=Transform3D(Basis(Vector3.UP,turn).scaled(Vector3.ONE*size),at)
 root.add_child(part)
 parts.append([part,at.x,-1.0 if at.x<.1 else 1.0])

func _init(parent:Node3D,half:float):
 var first:=-half+.75
 var step:=(half-.75)*2/(MANY-1)
 first_right=first+step*(MANY/2+1)
 light.shader=preload("res://stage/wall_light.gdshader")
 light.render_priority=1
 for i in MANY:
  var x:=first+step*i
  # The front with its cylinder looks at us.
  piece(PYLON,iron,TALL,Vector3(x,TALL*.5,0),PI*.5)
  if i==MANY-1: break
  piece(BOX,iron_box,step*.80,Vector3(x+step*.5,step*.80*.096,.10),PI*.5)
  var quad:=QuadMesh.new()
  quad.size=Vector2(step-.55,TALL*.70)
  var pane:=MeshInstance3D.new()
  pane.mesh=quad
  pane.material_override=light
  pane.position=Vector3(x+step*.5,.62+TALL*.35,0)
  pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  root.add_child(pane)
 # It stands in the sun like everything else: its shadow falls to the right.
 var soft:=GradientTexture2D.new()
 soft.fill=GradientTexture2D.FILL_RADIAL
 soft.fill_from=Vector2(.5,.5)
 soft.fill_to=Vector2(1,.5)
 soft.gradient=Gradient.new()
 soft.gradient.set_color(0,Color(.03,.03,.09,.62))
 soft.gradient.set_color(1,Color(.03,.03,.09,0))
 shade.albedo_texture=soft
 shade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 for i in MANY+1:
  var dark:=MeshInstance3D.new()
  var plane:=PlaneMesh.new()
  plane.size=Vector2(3.6,2.3) if i<MANY else Vector2(half*2+1.6,1.9)
  dark.mesh=plane
  dark.material_override=shade
  dark.position=Vector3(first+step*i+.75,.03,.55) if i<MANY else Vector3(.3,.025,.35)
  dark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  ground.add_child(dark)
  if i<MANY: parts.append([dark,dark.position.x,-1.0 if i<=MANY/2 else 1.0])
  else: strip=dark
 parent.add_child(ground)
 ground.hide()
 parent.add_child(root)
 root.hide()

# hits: where raiders push against it, across the road in metres.
func sync(at:Vector3,left:float,hits:PackedVector4Array,now:float):
 if now<up_at-.1 or now<down_at-.1:
  up_at=-100
  down_at=-100
  stood=false
 if left>0 and not stood: up_at=now
 if left<=0 and stood: down_at=now
 stood=left>0
 strength=left
 var gone:=clampf((now-down_at)/FALLS,0,1)
 root.visible=stood or gone<1
 ground.visible=root.visible
 if not root.visible:
  glow=0
  return
 # The halves lock with a hard stop and a shudder, then the light runs up.
 var out:=1.0
 if stood:
  out=pow(clampf((now-up_at)/SLIDES,0,1),1.35)
 else: out=1-pow(clampf((gone-.25)/.75,0,1),1.6)
 var rang:=now-up_at-SLIDES
 slide(out,.10*sin(rang*70)*exp(-rang*16) if stood and rang>=0 and rang<.4 else 0.0)
 var lit:=smoothstep(.34,.66,now-up_at) if stood else 1-smoothstep(0,.28,gone)
 var worn:=0.0
 var share:=.55+.45*smoothstep(0,.8,left)
 if stood and left<WARN:
  # Yellowish and faster and faster.
  var t:=1-left/WARN
  worn=smoothstep(0,.18,t)
  share=.72+.28*signf(sin(now*(9+16*t)))*(.4+.6*t)
 tint=BLUE.lerp(AMBER,worn) if stood else AMBER
 glow=lit*share
 root.position=at
 strip.visible=out>=1
 ground.position=at
 for ink in [iron,iron_box]:
  ink.set_shader_parameter("glow",glow)
  ink.set_shader_parameter("tint",tint)
 light.set_shader_parameter("glow",glow)
 light.set_shader_parameter("tint",tint)
 light.set_shader_parameter("rise",lit)
 light.set_shader_parameter("clock",now)
 light.set_shader_parameter("weak",1-left)
 var four:=hits.duplicate()
 four.resize(6)
 light.set_shader_parameter("hits",four)
 light.set_shader_parameter("hit_count",mini(hits.size(),6))
