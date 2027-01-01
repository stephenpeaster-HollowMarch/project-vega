extends RefCounted

# The treasure chest a fallen boss leaves (docs/payout.md). It drops out of the
# sky onto the bridge, a tap opens it, it jolts, bursts open, and light and coins
# pour out for as long as its tune plays. All of it follows the battle clock.
const Tall:=preload("res://src/tall.gd")
const Jackpot:=preload("res://src/jackpot.gd")
const MODEL:=preload("res://stage/chest.glb")
const UP:=Vector3(0,.9703,-.2419)
const LENS:=Vector3(0,.2419,.9703)
const WIDE:=216.0 # on the picture, in layout pixels
const FOOT:=462.0 # where it stands on the picture
const BLUE:=Color("3f8dff")
const VIOLET:=Color("a45cff")
const GOLD:=Color("ffc21f")
const SEA:=Color("27d8d2")
# The darker rim that belongs to each of them, so gold never turns green.
const RIMS:={GOLD:Color("ff8a00"),VIOLET:Color("6a25e8"),SEA:Color("0b8fd0"),BLUE:Color("1a48e0")}
# Colours of the beams for S, A, B and C: the middle one, the two beside it, the two that fold in.
const TINTS:=[[GOLD,SEA,VIOLET],[GOLD,VIOLET,BLUE],[VIOLET,BLUE,BLUE],[BLUE,BLUE,BLUE]]
const MAIN:=[GOLD,GOLD,VIOLET,BLUE] # her rank, from the first glow of the strips
const BEATS:=130.0/60.0
var root:=Node3D.new()
var body:=MeshInstance3D.new()
var lid:=MeshInstance3D.new()
var ink:=ShaderMaterial.new()
var beams:Array[MeshInstance3D]=[]
var ribbons:Array[MeshInstance3D]=[]
var shots:Array[MeshInstance3D]=[]
var star:MeshInstance3D
var rockets:RefCounted
var sky:MeshInstance3D
var dusk:MeshInstance3D # the night over everything else
var fan:MeshInstance3D # fills the open chest with light
var shadow:=MeshInstance3D.new()
var shade:=StandardMaterial3D.new()
var hinge:=Vector3.ZERO
var metre:=0.0 # layout pixels to a metre where it stands
var place:=Vector3.ZERO
var size:=1.0
var mouth:=Vector3.ZERO # where light and coins come from
var showing:=false
var fan_rank:=-1
var beam_hues:Array[Color]=[]

func board(shader:Shader,order:int,parent:Node3D)->MeshInstance3D:
 var quad:=QuadMesh.new()
 quad.size=Vector2.ONE
 var paint:=ShaderMaterial.new()
 paint.shader=shader
 paint.render_priority=order
 var node:=MeshInstance3D.new()
 node.mesh=quad
 node.material_override=paint
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.custom_aabb=AABB(Vector3(-80,-80,-80),Vector3(160,160,160))
 node.hide()
 parent.add_child(node)
 return node

func _init(parent:Node3D):
 var model:=MODEL.instantiate()
 for part in model.find_children("*","MeshInstance3D",true,false):
  if String(part.name).begins_with("lid"):
   lid.mesh=part.mesh
   hinge=part.position
  else: body.mesh=part.mesh
 var skin:Texture2D=body.mesh.surface_get_material(0).albedo_texture
 model.free()
 ink.shader=preload("res://stage/chest.gdshader")
 ink.set_shader_parameter("skin",skin)
 ink.render_priority=7
 for piece in [body,lid]:
  piece.material_override=ink
  piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  root.add_child(piece)
 parent.add_child(root)
 root.hide()
 shade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 shade.albedo_texture=blot()
 shade.render_priority=6
 var flat:=PlaneMesh.new()
 flat.size=Vector2.ONE
 shadow.mesh=flat
 shadow.material_override=shade
 shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(shadow)
 shadow.hide()
 sky=board(preload("res://stage/chest_sky.gdshader"),6,parent)
 dusk=board(preload("res://stage/chest_night.gdshader"),5,parent) # over the world and the squad, under all that belongs to the chest
 fan=board(preload("res://stage/chest_fan.gdshader"),8,parent)
 fan.mesh=fan_mesh()
 fan.material_override.set_shader_parameter("strip",preload("res://stage/chest_beam.png"))
 for i in 5:
  var beam:=board(preload("res://stage/chest_beam.gdshader"),9,parent)
  beam.material_override.set_shader_parameter("strip",preload("res://stage/chest_beam.png"))
  beams.append(beam)
  beam_hues.append(Color.TRANSPARENT)
 var strip:=ribbon_mesh()
 for i in 2:
  var ribbon:=board(preload("res://stage/chest_ribbon.gdshader"),10,parent)
  ribbon.mesh=strip
  ribbon.material_override.set_shader_parameter("side",1.0-2*i)
  ribbons.append(ribbon)
 for i in 7:
  var shot:=board(preload("res://stage/firework.gdshader"),10,parent)
  shot.material_override.set_shader_parameter("art",preload("res://stage/firework.png"))
  shot.material_override.set_shader_parameter("shift",float(i%3))
  shots.append(shot)
 rockets=preload("res://stage/sparks.gd").new(parent)
 star=board(preload("res://stage/firework.gdshader"),10,parent)
 star.material_override.set_shader_parameter("art",preload("res://stage/firework.png"))
 star.material_override.set_shader_parameter("still",1.0)

# Its shadow: dark in the middle, one step lighter at the rim.
func blot()->ImageTexture:
 var image:=Image.create_empty(64,64,false,Image.FORMAT_RGBA8)
 for y in 64:
  for x in 64:
   var d:=Vector2(x-31.5,y-31.5).length()/31.5
   image.set_pixel(x,y,Color(.05,.05,.12,.55*(1-smoothstep(.66,.72,d))+.22*(smoothstep(.66,.72,d)-smoothstep(.93,.99,d))))
 return ImageTexture.create_from_image(image)

func ribbon_mesh()->ArrayMesh:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
 for i in 73:
  for x in 2:
   st.set_uv(Vector2(x,i/72.0))
   st.add_vertex(Vector3(x,i,0))
 return st.commit()

# As wide as the mouth below, spread to both sides above. Many columns, so the
# streaks stay straight.
func fan_mesh()->ArrayMesh:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var at:=func(i:int,j:int):
  var u:=i/33.0
  var v:=j/6.0
  st.set_uv(Vector2(u,1-v))
  st.add_vertex(Vector3((u-.5)*lerpf(1.0,2.7,v),v,0))
 for i in 33:
  for j in 6:
   for c in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]: at.call(i+c[0],j+c[1])
 return st.commit()

func inks()->Array: return [ink]

func hang(stage):
 place=stage.actor_world(270,420)
 var y:=420.0
 while y<760 and stage.on_glass(place).y<FOOT:
  y+=2
  place=stage.actor_world(270,y)
 place.y=0
 metre=stage.on_glass(place+Vector3.RIGHT).x-stage.on_glass(place).x
 size=WIDE/metre

# How high over its foot a height on the picture is.
var risen:={}
func reach_up(stage,y:float)->float:
 var key:=roundi(y)
 if not risen.has(key):
  var up:=0.0
  while up<60 and stage.on_glass(place+Vector3.UP*up).y>y: up+=.1
  risen[key]=up
 return risen[key]

func put(node:MeshInstance3D,at:Vector3,wide:float,tall:float,angle:float,foot:bool):
 var right:=Vector3.RIGHT*cos(angle)-UP*sin(angle)
 var up:=UP*cos(angle)+Vector3.RIGHT*sin(angle)
 node.transform=Transform3D(Basis(right*wide,up*tall,LENS),at+(up*tall*.5 if foot else Vector3.ZERO))
 node.show()

static func beat(t:float)->float: return exp(-fposmod(t*BEATS,1.0)*4.2)

func sync(b,stage):
 var age:float=b.chest_age()
 var last:float=b.CHEST_POPS+b.CHEST_PAYS[b.ranks[-1]]+b.CHEST_REST if age>=0 else 0.0
 var active:bool=age>=b.CHEST_LANDS-.42 and age<last
 if not active and not showing: return
 showing=active
 root.visible=showing
 shadow.visible=showing
 for node in beams+ribbons+shots+[star,sky,dusk,fan,rockets.node]: node.hide()
 if not showing: return
 if age<b.CHEST_LANDS or metre<=0:
  risen.clear()
  hang(stage)
 var rank:int=b.ranks[-1]
 var tint:Color=MAIN[rank]
 var open_at:float=Jackpot.lid_at(b)
 var stop:float=b.CHEST_POPS+b.CHEST_PAYS[rank]
 var pays:bool=age>=open_at and age<stop
 var run:=clampf((age-open_at)/(stop-open_at),0,1)
 var since:float=age-b.CHEST_LANDS
 var knock:float=beat(age-b.CHEST_POPS) if age>=b.CHEST_POPS and age<stop else 0.0
 # --- the way it stands: falls, lands hard, breathes, jolts, dances, leaps away
 var lift:=0.0
 var squash:=0.0
 var lean:=0.0
 if since<0:
  lift=26.0*pow(-since/.42,1.0)*(1+.6*(-since/.42))
  squash=-.16
 else:
  squash=.30*exp(-since*8.5)*cos(since*24.0)
  if since<.5: lift=.9*absf(sin(PI*clampf((since-.10)/.30,0,1)))*(1-since)*float(since>.10)
 var lifted:=0.0 # the lid, in radians
 var glow:=0.0
 var power:=.42+.30*sin((age+b.chest_held)*5.2)
 if b.chest_held>.5 and age<b.CHEST_OPENS:
  # It waits for his tap, and it cannot wait: it breathes, and every few seconds something inside kicks against the lid.
  var kick:float=fposmod(b.chest_held-.5,2.7)
  squash+=.018*sin(b.chest_held*3.1)
  if kick<.8:
   lift=.55*sin(PI*minf(1,kick/.36))*float(kick<.36)
   lean=.055*sin(kick*31.0)*exp(-kick*3.0)
   lifted=.13*maxf(0,sin(PI*minf(1,kick/.55)))
   squash+=-.05*sin(PI*minf(1,kick/.36))+.07*exp(-maxf(0,kick-.36)*12)*float(kick>.36)
   glow=.45*sin(PI*kick/.8)
 if age>=b.CHEST_OPENS and age<b.CHEST_POPS:
  var u:float=(age-b.CHEST_OPENS)/(b.CHEST_POPS-b.CHEST_OPENS)
  # Three jolts, each stronger than the last one.
  for j in 3:
   var t:=u*3.17-j*.95
   if t<0 or t>=.95: continue
   var hard:float=[.45,.70,1.0][j]
   lift=1.15*hard*sin(PI*minf(1,t/.55))*float(t<.55)
   lean=.11*hard*sin(t*31.0)*exp(-t*2.4)
   lifted=.20*hard*maxf(0,sin(PI*minf(1,t/.7)))
   squash=-.10*hard*sin(PI*minf(1,t/.55))+.12*hard*exp(-maxf(0,t-.55)*12)*float(t>.55)
  glow=.35+.65*u
  power=.7+.6*u
 elif age>=b.CHEST_POPS:
  power=1.25
  glow=1.0
  if age<open_at:
   # Top rank: it dances under the fireworks before the lid gives way.
   lift=1.0*absf(sin(PI*(age-b.CHEST_POPS)*BEATS))
   lean=.16*sin(PI*(age-b.CHEST_POPS)*BEATS)
   lifted=.24*absf(sin(PI*(age-b.CHEST_POPS)*BEATS))
  else:
   var t:=age-open_at
   lifted=1.92*(1-exp(-t*13)*cos(t*17))
   squash=.24*exp(-t*9)*cos(t*22)+.055*knock
   if pays:
    lift=.38*absf(sin(PI*t*BEATS))
    lean=.035*sin(PI*t*BEATS)
   glow=1.15 if pays else 1.0
 if age>last-.62:
  # The lid slams, and off it goes, back where it came from.
  var t:=age-(last-.62)
  lifted*=1-smoothstep(0,.12,t)
  squash=.30*sin(PI*clampf((t-.10)/.18,0,1))-.20*smoothstep(.28,.36,t)
  lift=30.0*pow(clampf((t-.28)/.34,0,1),2)
  glow*=1-smoothstep(0,.12,t)
 var wide:=size*(1+squash*.55)
 var tall:=size*(1-squash)
 root.transform=Transform3D(Basis(Vector3.BACK,lean)*Basis.from_scale(Vector3(wide,tall,wide)),place+Vector3.UP*lift)
 lid.transform=Transform3D(Basis(Vector3.RIGHT,-lifted),hinge)
 mouth=place+Vector3.UP*(lift+hinge.y*size*.86)
 shadow.transform=Transform3D(Basis.from_scale(Vector3(size*1.34,1,size*1.05)*(1+lift*.02)),place+Vector3(size*.07,.05,size*.02))
 shade.albedo_color=Color(1,1,1,clampf(1-lift/28.0,0,1))
 ink.set_shader_parameter("tint",tint)
 ink.set_shader_parameter("power",power)
 ink.set_shader_parameter("inside",glow)
 ink.set_shader_parameter("clock",age+b.chest_held)
 ink.set_shader_parameter("flash",maxf(.75*exp(-maxf(0,since)*14)*float(since>=0),.8*exp(-(age-open_at)*9)*float(age>=open_at)))
 behind(b,stage,age,rank,tint,open_at,stop,last,run)
 if age>=open_at and age<last-.62: light(b,age,rank,open_at,stop,run,knock)
 if b.straight: rockets.sync(b,stage,age,place,metre)
 elif rank==0: fireworks(age-b.CHEST_POPS,open_at-b.CHEST_POPS)
 dust(stage,since,age,b)
 # What burns here lights the whole bridge.
 var shine:=.35*smoothstep(0,.6,since)*(.8+.2*sin(age*5.2))
 if age>=b.CHEST_OPENS: shine=.7+.5*glow*lifted
 if pays: shine=1.5+1.1*run+.45*knock
 elif age>=stop: shine=1.1*(1-smoothstep(last-1.0,last-.5,age))
 stage.lamps.extra.append([mouth+Vector3.UP*2+LENS*2,13.0+13.0*float(pays)*(.5+.5*run),shine,tint,1.0])

# The night falls, rays turn, and the light rises until the last chord.
func behind(b,stage,age:float,rank:int,tint:Color,open_at:float,stop:float,last:float,run:float):
 var ink_sky:ShaderMaterial=sky.material_override
 var back:=place-Vector3(0,0,size*1.55) # behind the open lid
 var span:=Vector2(2600.0/metre,2200.0/metre)
 sky.transform=Transform3D(Basis(Vector3.RIGHT*span.x,Vector3.UP*span.y,Vector3.BACK),back+Vector3.UP*size*.4)
 sky.show()
 var strong:float=[1.0,.80,.62,.46][rank]
 var night:float=smoothstep(-.3,.5,age-b.CHEST_LANDS)*(1-smoothstep(last-1.1,last-.4,age))
 var glass:=Vector2(540,960+2*Tall.spare)
 var foot:Vector2=stage.on_glass(place)+Vector2(0,Tall.spare)
 var ink_dusk:ShaderMaterial=dusk.material_override
 ink_dusk.set_shader_parameter("tint",tint)
 ink_dusk.set_shader_parameter("night",night)
 ink_dusk.set_shader_parameter("lit",smoothstep(0,.25,age-open_at)*(1-smoothstep(stop,stop+.8,age)*.6))
 ink_dusk.set_shader_parameter("spot",foot/glass)
 ink_dusk.set_shader_parameter("shape",glass/WIDE)
 dusk.show()
 ink_sky.set_shader_parameter("tint",tint)
 ink_sky.set_shader_parameter("rim",RIMS[tint])
 ink_sky.set_shader_parameter("size",span)
 ink_sky.set_shader_parameter("foot",size*.4)
 ink_sky.set_shader_parameter("clock",age)
 ink_sky.set_shader_parameter("night",night)
 ink_sky.set_shader_parameter("rays",night*smoothstep(0,.25,age-open_at))
 ink_sky.set_shader_parameter("day",strong*pow(run,1.3) if age<stop else strong*exp(-(age-stop)*9)*.6)

func light(b,age:float,rank:int,open_at:float,stop:float,run:float,knock:float):
 var t:=age-open_at
 var fade:float=1-smoothstep(b.CHEST_REST-1.3,b.CHEST_REST-.75,age-stop)
 var ink_fan:ShaderMaterial=fan.material_override
 if rank!=fan_rank:
  fan_rank=rank
  ink_fan.set_shader_parameter("one",TINTS[rank][0])
  ink_fan.set_shader_parameter("two",TINTS[rank][2] if rank<3 else SEA)
  ink_fan.set_shader_parameter("rim_one",RIMS[TINTS[rank][0]])
  ink_fan.set_shader_parameter("rim_two",RIMS[TINTS[rank][2] if rank<3 else SEA])
 ink_fan.set_shader_parameter("clock",age)
 ink_fan.set_shader_parameter("grown",clampf(t/.18,0,1)*(1+.05*knock))
 ink_fan.set_shader_parameter("solid",1.0) # until the lid slams: its inside is never seen empty
 var deep:=size*.34 # its foot is down in the box, behind the front wall
 fan.transform=Transform3D(Basis(Vector3.RIGHT*size*.80,UP*size*1.95,LENS),mouth-UP*deep)
 fan.show()
 var half:=open_at+(stop-open_at)*.48
 var long:=1150.0/metre
 var many:int=[5,5,3,1][rank]
 for i in many:
  var pair:=0 if i==0 else 1 if i<3 else 2
  var side:=0.0 if i==0 else 1.0 if i%2==1 else -1.0
  var born:=t-.05*pair if pair<2 else age-half
  if born<0: continue
  var angle:float=side*[0.0,.36,.80][pair]
  # The last two fold up from below: it is a bigger one than you thought.
  if pair==2: angle=side*lerpf(2.1,.80,1-exp(-born*9)*cos(born*14))
  angle+=side*.012*sin(age*3.1+i)
  var paint:ShaderMaterial=beams[i].material_override
  var hue:Color=TINTS[rank][pair]
  if rank==0 and age<stop: hue=TINTS[0][(pair+int((age-open_at)*BEATS/2))%3] if t>2.2 else hue
  var wide:float=size*[.50,.36,.34][pair]*(1+.10*knock+.55*exp(-born*8))
  # The S-rank palette rotates during payout, independently for each beam.
  if beam_hues[i]!=hue:
   beam_hues[i]=hue
   paint.set_shader_parameter("tint",hue)
   paint.set_shader_parameter("rim",RIMS[hue])
  paint.set_shader_parameter("clock",age+i*.37)
  paint.set_shader_parameter("grown",clampf(born/.20,0,1.06))
  paint.set_shader_parameter("solid",fade*(1.0 if pair==0 else .92))
  paint.set_shader_parameter("repeats",long/(wide*3.4))
  put(beams[i],mouth-LENS*.02*i,wide,long,angle,true)
 if age>=stop: return
 for i in 2:
  var paint:ShaderMaterial=ribbons[i].material_override
  paint.set_shader_parameter("clock",t)
  paint.set_shader_parameter("wide",size)
  paint.set_shader_parameter("tall",400.0/metre)
  paint.set_shader_parameter("tint",TINTS[rank][1])
  paint.set_shader_parameter("solid",smoothstep(0,.2,t)*(1-smoothstep(-.12,0,age-stop)))
  ribbons[i].transform=Transform3D(Basis.IDENTITY,mouth+LENS*.8)
  ribbons[i].show()

const SKY_SHOTS:=[[0.0,-128,-250,300],[.42,120,-300,260],[.80,-60,-345,330],[1.15,150,-215,230],[1.40,-165,-330,270],[1.62,40,-250,360],[1.75,-20,-380,240]]
func fireworks(t:float,until:float):
 if t<0 or t>until+1.6: return
 for i in shots.size():
  var one:Array=SKY_SHOTS[i]
  var gone:float=(t-one[0])/1.15
  if gone<0 or gone>=1: continue
  shots[i].material_override.set_shader_parameter("age",gone)
  put(shots[i],place+Vector3.RIGHT*one[1]/metre-UP*one[2]/metre+LENS*(.4+.05*i),one[3]/metre,one[3]/metre,.3*i,false)

# Her rank stands in the light, a star turns behind it.
func hold_star(at:Vector3,age:float,grown:float,solid:float):
 if solid<=.02 or not showing: return
 star.material_override.set_shader_parameter("still",solid)
 put(star,at-LENS*.6,300.0/metre*grown,300.0/metre*grown,age*.55,false)

func dust(stage,since:float,age:float,b):
 if since>=0 and since<1.3:
  for front in [false,true]: stage.siege.dust(place,size*1.15,since,3.7,front,true)
 var away:float=age-(b.CHEST_POPS+b.CHEST_PAYS[b.ranks[-1]]+b.CHEST_REST-.34)
 if away>=0: for front in [false,true]: stage.siege.dust(place,size*.9,away,5.1,front,true)
