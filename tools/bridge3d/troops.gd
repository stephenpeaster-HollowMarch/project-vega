extends RefCounted

# The later armies bring their own tank and their own sprinter. The rules are
# those of the walker and the runner, only the actors change. Wave 2: a spiked
# crawler and a wasp that flies in. Wave 3: a furnace brute and a drill racer.
const Foes:=preload("res://src/foes.gd")
const MOST:=8
# row in the sheet, size in metres, height it flies at (in sizes), frames a
# second, middle and top of the body (in sizes)
const CAST:={
 "1:0":[0,15.0,0.0,9.0,.30,.74],"1:1":[1,8.4,.34,22.0,.84,1.32],
 "2:0":[2,15.5,0.0,8.0,.46,1.0],"2:1":[3,7.8,0.0,20.0,.46,.86]}
const MARCHES:=[null,preload("res://stage/march2.png"),preload("res://stage/march3.png")]
var inks:=[]
var batch:=MultiMesh.new()
var node:=MultiMeshInstance3D.new()
# Their shadows lie under the crowd, not across its heads.
var shades:=MultiMesh.new()
var floor_node:=MultiMeshInstance3D.new()
var dressed:=-1

func _init(parent:Node3D,quad:Mesh):
 for pair in [[batch,node,0],[shades,floor_node,-1]]:
  var ink:=ShaderMaterial.new()
  ink.shader=preload("res://stage/troop.gdshader")
  ink.set_shader_parameter("sheet",preload("res://stage/troops.png"))
  ink.render_priority=pair[2]
  inks.append(ink)
  var many:MultiMesh=pair[0]
  many.transform_format=MultiMesh.TRANSFORM_3D
  many.use_colors=true
  many.use_custom_data=true
  many.mesh=quad
  many.instance_count=MOST
  many.visible_instance_count=0
  var unit:MultiMeshInstance3D=pair[1]
  unit.multimesh=many
  unit.material_override=ink
  unit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  unit.custom_aabb=AABB(Vector3(-60,-5,-260),Vector3(120,60,300))
  parent.add_child(unit)

# The crowd itself wears the colours of its boss. first: the sheet of wave one.
func dress(stage:int,march:ShaderMaterial,wrecks:ShaderMaterial,first:Texture2D):
 if stage==dressed: return
 dressed=stage
 var sheet:Texture2D=MARCHES[stage] if MARCHES[stage] else first
 march.set_shader_parameter("sheet",sheet)
 wrecks.set_shader_parameter("sheet",sheet)

# They come out of the gate small and grow as they walk up.
static func grown(foe)->float:
 return lerpf(.40,1,smoothstep(115,Foes.HOLD_Y,foe.y)) if foe.kind==Foes.Kind.WALKER else lerpf(.52,1,smoothstep(150,470,foe.y))

static func plays(stage:int)->bool: return stage>0

# spot turns a foe's place into metres. shine: the glow of a marked one.
# While the battle waits after CONTINUE (bridge.gd): how far behind their places they still are, and for how long it has waited.
var held_back:=0.0
var waited:=0.0
func sync(b,spot:Callable,shine:Callable):
 var used:=0
 if plays(b.stage):
  var line:Array=b.foes.active.duplicate()
  line.sort_custom(func(p,q): return p.y<q.y)
  for foe in line:
   if used>=MOST: break
   if foe.y-held_back<115: continue
   var part:Array=CAST["%d:%d"%[b.stage,foe.kind]]
   var age:float=b.time-foe.born
   var come:=smoothstep(0,.7,age)
   var size:float=part[1]*(.4+.6*come)*grown(foe)
   var flies:float=part[2]*come
   var walks:=1.0
   var beat:=0.0
   var glow:Color=shine.call(foe)
   if foe.kind==Foes.Kind.WALKER:
    walks=1-smoothstep(Foes.HOLD_Y-14,Foes.HOLD_Y,foe.y-held_back)
    # It rears up as it lobs a shell.
    var since:float=b.time-(foe.fire_at-Foes.RELOAD*b.tune.pace)
    if since>=0 and since<.45 and foe.fire_at-foe.born>4: beat=sin(PI*since/.45)
   else:
    if flies>0: flies+=.05*sin(age*5+foe.id)
    # It blinks faster as it nears the squad, in the colour of its army.
    var blink:=pow(.5+.5*sin(age*(9+foe.y*.03)),3)
    if glow.a<=0: glow=Color(.72,1,.55,.34*blink) if b.stage==1 else Color(1,.42,.10,.40*blink)
   # Standing still it only breathes.
   var frame:int=int((age+waited)*part[3])%8 if walks>.05 else [0,0,1,1][int((age+waited)*2.4)%4]
   var at:Vector3=spot.call(foe.x,foe.y)
   var hit:=clampf(1-(b.time-foe.hit_at)/.1,0,1)
   var wide:=size*(1+.07*beat)
   var tall:=size*(1-.10*beat)
   var stand:=Transform3D(Basis(Vector3(wide,0,0),Vector3(0,tall,0),Vector3(0,0,tall)),at)
   for dark in 2:
    var many:MultiMesh=shades if dark else batch
    many.set_instance_transform(used,stand)
    many.set_instance_color(used,glow)
    many.set_instance_custom_data(used,Color(part[0]*8+frame,flies,dark,hit))
   used+=1
 batch.visible_instance_count=used
 shades.visible_instance_count=used
 node.visible=used>0
 floor_node.visible=used>0

# The big ones who stand on the road, for the crowd that runs around them:
# across, along, how much room each takes, and how early they part.
static func bulks(b,spot:Callable,wide:float)->PackedVector4Array:
 var out:=PackedVector4Array()
 for foe in b.foes.active:
  if foe.kind!=Foes.Kind.WALKER or out.size()==4: continue
  var at:Vector3=spot.call(foe.x,foe.y)
  var big:float=(CAST["%d:0"%b.stage][1]*.25*grown(foe) if plays(b.stage) else wide)*smoothstep(0,.7,b.time-foe.born)
  out.append(Vector4(at.x,at.z,big+1.1,26))
 return out

func height(foe,head:bool)->float:
 var part:Array=CAST["%d:%d"%[dressed,foe.kind]]
 return part[1]*part[5 if head else 4]*grown(foe)
