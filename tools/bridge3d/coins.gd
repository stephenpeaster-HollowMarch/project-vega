extends RefCounted

# What a fallen boss pays, solid and in the world: the score in golden digits,
# her rank, and the flood of struck coins they crumble into. The coins land on
# the road, pile up, throw shadows, pass behind and in front of the soldiers and
# fly into her. All of it follows the battle clock (src/jackpot.gd).
const Jackpot:=preload("res://src/jackpot.gd")
const MODELS:=preload("res://stage/gold.glb")
const MANY:=[820,480,260,120] # for S, A, B and C
const FLY:=.55
const CRUMBLE:=1.05 # seconds from the foot of the digits to their head
const COIN:=.46 # metres across, about as wide as her hand
const METALS:=[Vector3(1.0,.68,.24),Vector3(.86,.90,.98),Vector3(.95,.50,.26),Vector3(.50,.54,.62)] # gold, silver, bronze, steel
const UP:=Vector3(0,.9703,-.2419)
const LENS:=Vector3(0,.2419,.9703)
var shapes:={}
var mesh:=MultiMesh.new()
var nodes:Array[MultiMeshInstance3D]=[]
var digits:Array[MeshInstance3D]=[]
var paint:=ShaderMaterial.new()
var letter:=MeshInstance3D.new()
var letter_paint:=ShaderMaterial.new()
var from:=Vector3.ZERO
var metre:=20.0 # layout pixels to a metre, where the score hangs
var filled:=-1.0
var written:=""
var changed:=PackedFloat64Array()
var front:={} # triangles of the front of each digit, to let coins break out of

func _init(parent:Node3D):
 var models:=MODELS.instantiate()
 for part in models.find_children("*","MeshInstance3D",true,false): shapes[String(part.name)]=part.mesh
 models.free()
 var sky:=preload("res://stage/gold_sky.png")
 for ink in [paint,letter_paint]:
  ink.shader=preload("res://stage/digit.gdshader")
  ink.set_shader_parameter("mirror",sky)
 for n in 11:
  var piece:=MeshInstance3D.new()
  piece.material_override=paint
  digits.append(piece)
 letter.material_override=letter_paint
 for piece in digits+[letter]:
  piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  piece.hide()
  parent.add_child(piece)
 changed.resize(11)
 mesh.transform_format=MultiMesh.TRANSFORM_3D
 mesh.mesh=shapes["coin"]
 mesh.instance_count=MANY[0]
 mesh.visible_instance_count=0
 for shade in [true,false]:
  var ink:=ShaderMaterial.new()
  ink.shader=preload("res://stage/coin_shade.gdshader") if shade else preload("res://stage/coins.gdshader")
  if not shade:
   ink.set_shader_parameter("mirror",sky)
   ink.set_shader_parameter("relief",preload("res://stage/coin_relief.png"))
  ink.set_shader_parameter("fly",FLY)
  ink.render_priority=-1 if shade else 0
  var node:=MultiMeshInstance3D.new()
  node.multimesh=mesh
  node.material_override=ink
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.custom_aabb=AABB(Vector3(-60,-5,-160),Vector3(120,60,190))
  node.hide()
  parent.add_child(node)
  nodes.append(node)

func inks()->Array: return [paint,letter_paint,nodes[1].material_override]

static func rnd(i:int,salt:float)->float: return fposmod(sin(i*12.9898+salt*78.233)*43758.5453,1.0)

# Where the score hangs, in the world, found from its place on the screen.
func hang(stage):
 from=stage.actor_world(270,470)
 for step in 60:
  if stage.on_glass(from).y<=Jackpot.SCORE_AT.y: break
  from.y+=.25
 metre=stage.on_glass(from+Vector3.RIGHT).x-stage.on_glass(from).x

# A place on the picture, as metres from the middle of the score, facing the lens.
func at_glass(p:Vector2)->Vector3: return from+(Vector3.RIGHT*(p.x-Jackpot.SCORE_AT.x)+UP*(Jackpot.SCORE_AT.y-p.y))/metre

# There is a shape for every digit and the comma. Anything else becomes a comma: a missing shape brought the whole game down on his phone
# when the chest opened (Stephen, 195, January 1: a score below zero, its minus had no shape).
func shape_of(sign:String)->Mesh: return shapes.get(sign,shapes["comma"])

# Sets the digits side by side, `tall` layout pixels high, and never wider than the screen.
func write(value:int,tall:float,middle:Vector2,tilt:float,age:float,wild:float):
 var text:=Jackpot.spread(value)
 var wide:=0.0
 for sign in text: wide+=shape_of(sign).get_aabb().size.x+.05
 var size:=minf(tall,492/wide)
 var pen:=-wide*.5
 if text.length()!=written.length(): changed.fill(-1)
 for n in digits.size():
  var piece:=digits[n]
  piece.visible=n<text.length()
  if not piece.visible: continue
  var sign:=text[n]
  var body:=shape_of(sign)
  if n>=written.length() or written[n]!=sign: changed[n]=age
  piece.mesh=body
  var broad:float=body.get_aabb().size.x+.05
  var across:=(pen+broad*.5)*size
  pen+=broad
  # A digit that changes rolls over like the wheel of a counter.
  # The fastest ones only tremble, or they would never stand up.
  var roll:=(-.95 if n<text.length()-2 else -.30)*pow(1-clampf((age-changed[n])/.085,0,1),2)
  var spot:=middle+Vector2(across*cos(tilt),across*sin(tilt)+sin(age*57+n*2.1)*wild)
  var facing:=Basis(Vector3.RIGHT,UP,LENS)*Basis(Vector3.BACK,-tilt)*Basis(Vector3.UP,.16*sin(age*1.9)+across*-.0009)*Basis(Vector3.RIGHT,roll)
  piece.transform=Transform3D(facing.scaled_local(Vector3.ONE*size/metre),at_glass(spot))
 written=text

func triangles(sign:String)->Array:
 if front.has(sign): return front[sign]
 var data:=shape_of(sign).surface_get_arrays(0)
 var spots:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
 var ways:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
 var order:PackedInt32Array=data[Mesh.ARRAY_INDEX]
 var found:=[]
 var sum:=0.0
 for i in range(0,order.size(),3):
  if ways[order[i]].z<.98 or ways[order[i+1]].z<.98 or ways[order[i+2]].z<.98: continue
  var a:=spots[order[i]]
  var b:=spots[order[i+1]]
  var c:=spots[order[i+2]]
  sum+=(b-a).cross(c-a).length()
  found.append([a,b,c,sum])
 front[sign]=found
 return found

# A spot on the front of a digit, evenly spread.
func spot_on(sign:String,i:int)->Vector3:
 var all:=triangles(sign)
 var want:float=rnd(i,1)*all[-1][3]
 for t in all:
  if t[3]<want: continue
  var u:=sqrt(rnd(i,2))
  var v:=rnd(i,3)
  return t[0]*(1-u)+t[1]*u*(1-v)+t[2]*u*v
 return Vector3.ZERO

func fill(b,stage):
 filled=b.cleared_at
 var many:int=MANY[b.ranks[-1]]
 mesh.visible_instance_count=many
 var text:=Jackpot.spread(b.banked)
 var heart:Vector3=stage.actor_world(270,590)
 var grown:=sqrt(many/float(MANY[0]))
 var reach:=5.2*grown
 for i in many:
  var n:=i%text.length()
  if text[n]==",": n=(n+1)%text.length()
  var spot:=spot_on(text[n],i)
  var start:=digits[n].transform*(spot-Vector3(0,0,rnd(i,4)*.28))
  # The lump it sits in goes when the line has reached it (digit.gdshader).
  var born:float=(spot.y+.5+.065+.07)/1.25*CRUMBLE+.05*rnd(i,5)
  var angle:=TAU*rnd(i,6)
  var out:=reach*pow(rnd(i,7),.72)
  var rest:=heart+Vector3(cos(angle)*out*1.25,0,sin(angle)*out*.62)
  # The pile: highest in the middle. What falls last lies on top.
  var hill:=1.15*grown*exp(-pow(out/(reach*.42),2))
  var layer:=clampf(born/CRUMBLE*.75+.25*rnd(i,8),0,1)
  rest.y=.05+hill*layer
  var deep:=(1-layer)*clampf(hill/.35,0,1)
  var flight:=sqrt(2*maxf(.4,start.y-rest.y)/25.0)*lerpf(1.0,1.18,rnd(i,9))
  # The top of the pile leaves first.
  var latest:float=Jackpot.HOP-Jackpot.BURST-FLY
  var leave:=maxf(lerpf(Jackpot.CALL-Jackpot.BURST,latest,clampf((1-layer)*.7+.3*rnd(i,10),0,1)),born+flight+.12)
  mesh.set_instance_transform(i,Transform3D(Basis(start,Vector3(born,flight,minf(leave,latest)),Vector3(COIN*lerpf(.92,1.08,rnd(i,11)),rnd(i,12),deep)),rest))

# Keep the whole random burst. Later births have a nonnegative jitter,
# so the earliest possible birth bounds the prefix needed by both passes.
const BURST_SHARE:=.16
# Straight to the chest: a few when the lid flies up, some all the while, and most of
# them with her rank.
const FIRST_SHARE:=.08
const WHILE_SHARE:=.34
const POUR_FROM:=.22
const POUR:=1.55
static func pour_prefix(many:int,elapsed:float,lasts:float)->int:
 if elapsed<lasts+POUR_FROM: return mini(ceili(many*WHILE_SHARE),ceili(many*(FIRST_SHARE+(WHILE_SHARE-FIRST_SHARE)*clampf(elapsed/(lasts*.96),0,1)))+1)
 return mini(many,ceili(many*(WHILE_SHARE+(1-WHILE_SHARE)*(elapsed-lasts-POUR_FROM)/POUR))+1)
static func pour_birth(i:int,many:int,lasts:float)->float:
 var share:=float(i)/many
 if share<FIRST_SHARE: return .30*rnd(i,5)
 if share<WHILE_SHARE: return lasts*.96*(share-FIRST_SHARE)/(WHILE_SHARE-FIRST_SHARE)+.04*rnd(i,5)
 return lasts+POUR_FROM+POUR*(share-WHILE_SHARE)/(1-WHILE_SHARE)+.04*rnd(i,5)
const STREAM_SHARE:=.97
static func chest_prefix(many:int,elapsed:float,duration:float)->int:
 var fraction:=maxf(BURST_SHARE,(elapsed+.001)/(duration*STREAM_SHARE))
 return mini(many,ceili(many*fraction))

# Out of the chest: up and over the rim, to both sides, as long as it pays. They
# pile up left and right of it, and in the end they all fly to her.
var prepared:=0
var chest_size:=0.0
var chest_place:=Vector3.ZERO
var chest_mouth:=Vector3.ZERO

func fill_chest(b,box,count:int):
 # Freeze the opening pose. The lid keeps moving while the stream builds.
 if filled!=b.cleared_at:
  filled=b.cleared_at
  prepared=0
  chest_size=box.size
  chest_place=box.place
  chest_mouth=box.mouth
 var many:int=MANY[b.ranks[-1]]
 # Prepare a short block when visibility grows. Always cover jumps in time.
 var limit:=mini(many,maxi(count,prepared+32))
 var first:float=Jackpot.lid_at(b)
 var lasts:float=Jackpot.stop_at(b)-first
 var leave:float=Jackpot.call_at(b)-first
 var latest:float=Jackpot.hop(b)-first-FLY
 for i in range(prepared,limit):
  # A burst when the lid flies up, then an even stream to the last beat.
  var born:float=pour_birth(i,many,lasts) if b.straight else .30*rnd(i,5) if i<many*BURST_SHARE else lasts*(float(i)/many*STREAM_SHARE+.03*rnd(i,5))
  var side:=1.0 if rnd(i,6)>.5 else -1.0
  var out:float=chest_size*(.62+1.15*pow(rnd(i,7),.8))
  var hill:float=chest_size*.30*exp(-pow((out-chest_size*1.0)/(chest_size*.42),2))*float(i)/many
  var rest:Vector3=chest_place+Vector3(side*out,.05+hill*(.4+.6*rnd(i,8)),chest_size*(rnd(i,9)-.35)*.95)
  if rnd(i,13)<.22: rest=chest_place+Vector3((rnd(i,14)-.5)*chest_size*1.5,.05,chest_size*(.55+.65*rnd(i,15)))
  var start:Vector3=chest_mouth+Vector3((rnd(i,16)-.5)*chest_size*.5,0,chest_size*.05)
  var flight:=lerpf(.95,1.45,rnd(i,10))
  var goes:=maxf(lerpf(leave,latest,clampf((1-float(i)/many)*.7+.3*rnd(i,11),0,1)),born+flight+.10)
  mesh.set_instance_transform(i,Transform3D(Basis(start,Vector3(born,flight,minf(goes,latest)),Vector3(COIN*lerpf(1.45,1.75,rnd(i,17)),rnd(i,12),(1-float(i)/many)*.6)),rest))
 prepared=limit

func with_chest(b,stage,her:Vector3,box):
 var age:float=b.chest_age()
 var on:bool=age>=minf(Jackpot.run_at(b),Jackpot.lid_at(b)) and age<Jackpot.hop(b)+.4
 # The score crumbles when the chord falls, her rank when the coins are gone.
 var gone:float=(age-Jackpot.stop_at(b)-.18)/CRUMBLE*1.7-.07
 var fading:float=(age-Jackpot.call_at(b)-.30)/CRUMBLE*1.25-.07
 if b.straight: gone=(age-Jackpot.call_at(b)+.50)/CRUMBLE*1.7-.07 # it stands beside her rank until the coins leave
 var whole:=on and age>=Jackpot.run_at(b) and gone<1.15
 letter.hide()
 for piece in digits: if not whole: piece.hide()
 if whole:
  if age<Jackpot.HANG_UP and not b.straight or box.metre<=0: hang(stage)
  else:
   # From here it hangs right over the chest, in front of the night behind it.
   from=box.place
   from.y+=box.reach_up(stage,Jackpot.SCORE_AT.y)
   metre=stage.on_glass(from+Vector3.RIGHT).x-stage.on_glass(from).x
  var u:=clampf((age-Jackpot.RUN)/(Jackpot.HIT-Jackpot.RUN),0,1)
  var come:=1-pow(1-clampf((age-Jackpot.RUN)/.35,0,1),3)
  # It races up as always, then it moves up and makes room.
  var up:=smoothstep(0,.32,age-Jackpot.HANG_UP)
  var tall:=lerpf(lerpf(20,lerpf(78,112,u*u),come)*(1+.30*exp(-maxf(0,age-Jackpot.HIT)*9)*float(age>=Jackpot.HIT)),54.0,up)
  var wild:=1.4*u if age<Jackpot.HIT else 0.0
  if b.straight:
   # It runs while the chest pays, and changes its metal with a blow.
   var run:=clampf((age-Jackpot.run_at(b))/(Jackpot.full_at(b)-Jackpot.run_at(b)),0,1)
   var blow:=Jackpot.turned(b,age)
   var last:=exp(-maxf(0,age-Jackpot.full_at(b))*7)*float(age>=Jackpot.full_at(b))
   come=1-pow(1-clampf((age-Jackpot.run_at(b))/.35,0,1),3)
   tall=lerpf(16,lerpf(60,76,run),come)*(1+.38*blow+.30*last)
   up=1.03
   wild=1.2*float(run<1)
   var metal:=Jackpot.metal(b,age)
   paint.set_shader_parameter("metal",Jackpot.METALS[metal]*(1+.55*blow))
  write(Jackpot.counted(b,age),tall,Jackpot.SCORE_AT+Vector2(0,-196*up),0,age,wild)
  for ink in [paint,letter_paint]:
   ink.set_shader_parameter("clock",age)
   ink.set_shader_parameter("heat",0.0)
   if ink==paint: ink.set_shader_parameter("line",gone if gone>-.07 else -1.0)
 var chord:float=age-Jackpot.stop_at(b)-.18
 if on and chord>=0:
  # The last chord: her rank springs out of the light and stands there.
  var rank:int=b.ranks[-1]
  var grown:=1-exp(-chord*11)*cos(chord*17)
  letter.mesh=shape_of(b.GRADES[rank])
  letter_paint.set_shader_parameter("metal",[METALS[0],METALS[0],Vector3(.70,.52,1.0),Vector3(.45,.66,1.0)][rank])
  if b.straight: letter_paint.set_shader_parameter("metal",Jackpot.METALS[3-rank])
  letter_paint.set_shader_parameter("line",fading if fading>-.07 else -1.0)
  var spot:Vector3=box.place+UP*((212.0 if b.straight else 236.0)/box.metre)+LENS*1.2
  letter.transform=Transform3D((Basis(Vector3.RIGHT,UP,LENS)*Basis(Vector3.UP,.35*sin(age*2.1)+3.0*exp(-chord*6))).scaled_local(Vector3.ONE*132.0/box.metre*maxf(.01,grown)),spot)
  letter.visible=fading<1.1
  if not b.straight: box.hold_star(spot,age,grown,1-smoothstep(0,.5,fading))
 var first:float=Jackpot.lid_at(b)
 var since:float=age-first
 if on and since>=0:
  var count:=pour_prefix(MANY[b.ranks[-1]],since,Jackpot.stop_at(b)-first) if b.straight else chest_prefix(MANY[b.ranks[-1]],since,Jackpot.stop_at(b)-first)
  if filled!=b.cleared_at or count>prepared: fill_chest(b,box,count)
  if mesh.visible_instance_count!=count: mesh.visible_instance_count=count
 for node in nodes:
  node.visible=on and since>=0 and age<Jackpot.hop(b)+.001
  if not node.visible: continue
  node.material_override.set_shader_parameter("clock",since)
  node.material_override.set_shader_parameter("her",her)

var box:RefCounted
func sync(b,stage,chest:Vector3):
 if b.showy:
  if not box:
   box=preload("res://stage/chest.gd").new(stage)
   # Over the night that falls round the chest, so all that pays stays bright.
   nodes[0].material_override.render_priority=6
   nodes[1].material_override.render_priority=11
   paint.render_priority=12
   letter_paint.render_priority=12
  box.sync(b,stage)
  with_chest(b,stage,chest,box)
  return
 var age:float=Jackpot.shown(b)
 var on:bool=b.shop and b.fierce and b.stage>0 and b.result=="" and not b.ranks.is_empty() and age>=Jackpot.RUN and age<Jackpot.HOP+1.0
 var since:=age-Jackpot.BURST
 var gone:=since/CRUMBLE*1.25-.07
 var whole:=on and gone<1.15
 letter.visible=whole and age>=Jackpot.HIT+.12
 if not whole:
  for piece in digits: piece.hide()
 else:
  if filled!=b.cleared_at or since<0: hang(stage)
  var force:float=Jackpot.power(b)
  var u:=clampf((age-Jackpot.RUN)/(Jackpot.HIT-Jackpot.RUN),0,1)
  var strain:=clampf((age-Jackpot.HIT)/(Jackpot.BURST-Jackpot.HIT),0,1)
  # It flies in from far away, grows while it races, stops with a blow, and
  # then it can hardly hold together.
  var come:=1-pow(1-clampf((age-Jackpot.RUN)/.35,0,1),3)
  var tall:=lerpf(20,lerpf(78,112,u*u),come)*(1+.30*exp(-maxf(0,age-Jackpot.HIT)*9)*float(age>=Jackpot.HIT))
  var shake:=Vector2(sin(age*83),cos(age*97))*(pow(strain,1.4)*(4+8*force)+(1.6*u if age<Jackpot.HIT else 0.0))*(1-smoothstep(0,.25,since))
  if since<0 or written=="": write(Jackpot.counted(b,age),tall,Jackpot.SCORE_AT+shake,sin(age*61)*.035*pow(strain,1.6)*(1+force),age,1.4*u if age<Jackpot.HIT else 0.0)
  for ink in [paint,letter_paint]:
   ink.set_shader_parameter("clock",age)
   ink.set_shader_parameter("heat",smoothstep(.25,1,strain))
   ink.set_shader_parameter("line",gone if since>=0 else -1.0)
  if letter.visible:
   # Her rank falls out of the sky like a stamp.
   var rank:int=b.ranks[-1]
   var fall:=clampf((age-Jackpot.HIT-.12)/.17,0,1)
   var after:=maxf(0,age-Jackpot.HIT-.29)
   letter.mesh=shape_of(b.GRADES[rank])
   letter_paint.set_shader_parameter("metal",METALS[rank])
   var big:float=lerpf(430,96,fall*fall)*(1+.22*exp(-after*11)*cos(after*34)*float(fall>=1))
   var facing:=Basis(Vector3.RIGHT,UP,LENS)*Basis(Vector3.BACK,.5*(1-fall))*Basis(Vector3.UP,.30*sin(age*2.3)*float(fall>=1)+1.2*(1-fall))
   letter.transform=Transform3D(facing.scaled_local(Vector3.ONE*big/metre),at_glass(Vector2(270,Jackpot.SCORE_AT.y-128*lerpf(.4,1,fall))+shake*.6)+LENS*(1-fall)*9)
 if on and since>=0 and filled!=b.cleared_at: fill(b,stage)
 for node in nodes:
  # fill caps departure at HOP - FLY. Both shaders collapse the mesh
  # at arrival. Allow 1 ms for float rounding on the GPU.
  node.visible=on and since>=0 and age<Jackpot.HOP+.001
  if not node.visible: continue
  node.material_override.set_shader_parameter("clock",since)
  node.material_override.set_shader_parameter("her",chest)
