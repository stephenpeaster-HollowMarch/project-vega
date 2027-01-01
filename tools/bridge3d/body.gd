extends "res://stage/puppet.gd"
# Boss 1 in the sword fight as a solid body (Stephen, January 1, 185: "stiff", "does not appear like a professionally
# animated and smooth attack"). The surface is painted from his sheet, every attack moves the whole of him. How it was
# made: docs/animation-method.md. Off (SOLID_ON in main.gd) until he has said yes.
# Everything is set in his own space: x to picture right, y up, z toward the player. Lengths are in legs. Angles in
# degrees, turning to picture right is plus.
# Everything he is made of comes with the loading at the start, not in the middle of the fight (measured by Codex).
const READY:=[preload("res://stage/body_skin.jpg"),preload("res://stage/body_mesh.res"),
 preload("res://stage/body_sleeve.res"),preload("res://stage/body_sleeve.jpg"),preload("res://stage/body_clamp.res"),preload("res://stage/body_clamp.jpg"),
 preload("res://stage/body_collar.res"),preload("res://stage/body_collar.jpg"),preload("res://stage/body_elbow.res"),preload("res://stage/body_elbow.jpg"),
 preload("res://stage/body_blade.gdshader"),preload("res://stage/body_ink.gdshader"),preload("res://stage/body_halo.gdshader"),preload("res://stage/body_trail.gdshader")]
var model:Node3D
var stride:={"Left":Vector3.ZERO,"Right":Vector3.ZERO} # where each foot is beside its place in the pose, y is how high
var parent:Node3D
var blade:MeshInstance3D
var body:MeshInstance3D
var digs:=false # only the chop puts the point into the road
var armless:=false # the right cannon is gone from the mesh itself
var sleeve:MeshInstance3D
var clamp_ring:MeshInstance3D
var collar:MeshInstance3D
var gaiter:MultiMeshInstance3D # the ribbed rubber sleeve of his right elbow: it bends with the arm and joins it to the ring
var unit:=1.0 # one length of his model in the scene
var leg:=1.0
var high:=1.0
var home:={} # feet at rest
var rest_hips:Vector3
var ground:=0.0
var rest:={} # world turn of each bone at rest

# One broad blade, one unit long: a flat diamond in cross section, straight sides, one point.
static func sword()->ArrayMesh:
 var wide:=.088 # half of it
 var deep:=.036
 var tip:=.80
 var tool:=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var ring:Array[Vector2]=[Vector2(1,0),Vector2(0,1),Vector2(-1,0),Vector2(0,-1)]
 var steps:=PackedFloat32Array()
 for n in 49: steps.append(tip*n/48.0)
 for n in range(1,9): steps.append(lerpf(tip,1.0,n/8.0))
 for k in 4:
  var a:=ring[k]
  var b:=ring[(k+1)%4]
  for n in steps.size()-1:
   for q in [[a,0],[b,0],[b,1],[a,0],[b,1],[a,1]]:
    var c:Vector2=q[0]
    var v:float=steps[n+int(q[1])]
    var scale:=minf(1.0,(1.0-v)/(1.0-tip))
    var out_of:=Vector3(c.x*.7,0.0 if v<.999 else 1.0,c.y).normalized()
    tool.set_normal(out_of)
    tool.set_tangent(Plane(out_of,1.0))
    tool.set_uv(Vector2(c.x*scale,v))
    var gush:=smoothstep(.166,.195,v)*(1-smoothstep(.21,.33,v)) # where it comes out of the cuff it fills it
    tool.add_vertex(Vector3(c.x*wide*scale*(1+.24*gush),v,c.y*deep*scale*(1+2.7*gush)))
 # Through plain arrays: a mesh straight from the tool loses what TANGENT carries for the line round it.
 var arrays:=tool.commit_to_arrays()
 var out:=ArrayMesh.new()
 out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 return out

# A part he wears: the torn sleeve, the clamp. Same light and same ink line as the body.
func part(name:String,skin:Material)->MeshInstance3D:
 if not skin is ShaderMaterial: return null
 var out:=MeshInstance3D.new()
 out.mesh=load("res://stage/body_%s.res"%name)
 out.material_override=painted("res://stage/body_%s.jpg"%name)
 out.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(out)
 return out

# His painted surface, the sun, the light of his blade and the ink line.
static func painted(file:String)->ShaderMaterial:
 var skin:=ShaderMaterial.new()
 skin.shader=preload("res://stage/body_skin.gdshader")
 skin.set_shader_parameter("paint",load(file))
 var ink:=ShaderMaterial.new()
 ink.shader=preload("res://stage/body_ink.gdshader")
 skin.next_pass=ink
 return skin

func _init(where:Node3D,height:float,skin:Material):
 parent=where
 high=height
 model=preload("res://stage/dreadnought.glb").instantiate()
 where.add_child(model)
 attach(model,["walk"])
 var shape:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
 body=shape
 if skin: shape.material_override=skin
 if skin is ShaderMaterial:
  # Made ready beforehand (tools/art/skin/bake_mesh.gd): no cannon on the right arm, and the line round him without gaps.
  armless=true
  shape.mesh=preload("res://stage/body_mesh.res")
 shape.extra_cull_margin=6
 if ResourceLoader.exists("res://stage/cast.gdshader"):
  var cast:=ShaderMaterial.new()
  cast.shader=load("res://stage/cast.gdshader")
  shape.material_overlay=cast
 var box:=shape.mesh.get_aabb()
 model.scale=Vector3.ONE*height/box.size.y
 model.rotation.y=-PI/2
 ground=-box.position.y*height/box.size.y
 model.position.y=ground
 skeleton.reset_bone_poses()
 leg=place_of("LeftUpLeg").distance_to(place_of("LeftLeg"))+place_of("LeftLeg").distance_to(place_of("LeftFoot"))
 rest_hips=local(place_of("Hips"))
 for side in ["Left","Right"]: home[side]=local(place_of(side+"Foot"))
 for name in ["Hips","Spine","Spine1","Spine2","Head","LeftFoot","RightFoot"]: rest[name]=world_turn(name)
 # the energy sword on the stump of his right arm
 blade=MeshInstance3D.new()
 blade.mesh=sword()
 var hot:=ShaderMaterial.new()
 hot.shader=load("res://stage/body_blade.gdshader")
 var rim:=ShaderMaterial.new()
 rim.shader=load("res://stage/body_ink.gdshader")
 rim.set_shader_parameter("ink",Color(.42,.05,.02))
 rim.set_shader_parameter("wide",2.0)
 rim.set_shader_parameter("blade",1.0)
 hot.next_pass=rim
 var before:ShaderMaterial=rim
 for step in [[8.0,Color(1,.50,.14,.40)],[17.0,Color(1,.34,.08,.20)]]:
  var halo:=ShaderMaterial.new()
  halo.shader=preload("res://stage/body_halo.gdshader")
  halo.set_shader_parameter("wide",step[0])
  halo.set_shader_parameter("tone",step[1])
  before.next_pass=halo
  before=halo
 blade.material_override=hot
 where.add_child(blade)
 unit=height/box.size.y
 sleeve=part("sleeve",skin)
 clamp_ring=part("clamp",skin)
 collar=part("collar",skin)
 if skin is ShaderMaterial:
  gaiter=MultiMeshInstance3D.new()
  gaiter.multimesh=MultiMesh.new()
  gaiter.multimesh.transform_format=MultiMesh.TRANSFORM_3D
  gaiter.multimesh.mesh=preload("res://stage/body_elbow.res")
  gaiter.multimesh.instance_count=RIBS
  gaiter.material_override=painted("res://stage/body_elbow.jpg")
  gaiter.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  gaiter.extra_cull_margin=6
  parent.add_child(gaiter)
 for thing in [sleeve,collar,gaiter]:
  var dress:Material=thing.material_override if thing else null
  while dress is ShaderMaterial:
   dress.set_shader_parameter("arm",1.0)
   dress=dress.next_pass
 if gaiter: (gaiter.material_override as ShaderMaterial).set_shader_parameter("tone",Vector3(.52,.51,.55))
 if skin is ShaderMaterial: make_arcs()
 streak=MeshInstance3D.new()
 streak.mesh=ImmediateMesh.new()
 var glow:=ShaderMaterial.new()
 glow.shader=load("res://stage/body_trail.gdshader")
 streak.material_override=glow
 streak.extra_cull_margin=9
 where.add_child(streak)

var streak:MeshInstance3D
var lands_at:=.26
var measured:=-9
var reaches:=0.0
var edge:=99.0
var held_back:=0.0
var scene # the bridge
var broad:=false # the blade comes straight at us: its trail is a band across, not a crescent
# THE TRAIL: where the blade was in the last tenth of a second, as one drawn crescent. Kept from what was really shown
# (and two or three places between two pictures), so it costs next to nothing and fits at any frame rate.
var been:=[] # [time, near end, far end] in the world, the newest last
func remember(when:float):
 var ends:=[Vector3(0,.60,0),Vector3(0,.90,0)]
 var to_world:=parent.global_transform*blade.transform
 been.append([when,to_world*ends[0],to_world*ends[1]])
 while been.size()>40: been.pop_front()
func draw_trail(now_is:float):
 var mesh:ImmediateMesh=streak.mesh
 mesh.clear_surfaces()
 var long:=.110
 while been.size()>0 and been[0][0]<now_is-long: been.pop_front()
 var far:=0.0
 for i in range(1,been.size()): far+=been[i][2].distance_to(been[i-1][2])
 if been.size()<3 or far<leg*(.9 if broad else 1.9)*parent.scale.x: return
 (streak.material_override as ShaderMaterial).set_shader_parameter("back",1.7 if broad else .10)
 var back:=parent.global_transform.affine_inverse()
 # a smooth line through the places he passed
 var path:=[]
 for i in range(been.size()-1,0,-1):
  var a:Array=been[i]
  var b:Array=been[i-1]
  var before:Array=been[mini(i+1,been.size()-1)]
  var after:Array=been[maxi(i-2,0)]
  for k in 3:
   var u:=k/3.0
   path.append([back*(a[1] as Vector3).cubic_interpolate(b[1],before[1],after[1],u),back*(a[2] as Vector3).cubic_interpolate(b[2],before[2],after[2],u)])
 mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 # As wide as the blade where the blade is, running out to a point where it came from.
 for i in path.size()-1:
  var age:=[i/float(path.size()-1),(i+1)/float(path.size()-1)]
  for band in 3:
   var row:=[]
   for k in 2:
    var left:float=1-age[k]
    var wide:float=pow(left,.75)
    var cream:float=wide*.46*left
    var edge:=[0.0,cream,minf(wide*(.46*left+.30),wide),wide]
    var tip:Vector3=path[i+k][1]
    var base:Vector3=path[i+k][0]
    if broad:
     var slim:float=.30*pow(left,1.1)
     row.append([tip.lerp(base,.5+[-slim,-slim*.55,slim*.55][band]),tip.lerp(base,.5+[-slim*.55,slim*.55,slim][band])])
    else: row.append([tip.lerp(base,edge[band]),tip.lerp(base,edge[band+1])])
   # White hot at the edge, cream behind it, one thin warm step at the end: never the red or orange of a danger mark.
   var tone:Color=([Color(1,.84,.56,.62),Color(1,.97,.90,.90),Color(1,.84,.56,.62)] if broad else [Color(1,1,.97,.95),Color(1,.97,.88,.62),Color(1,.93,.78,.28)])[band]
   tone.a*=smoothstep(0,.45,1-age[0])
   for v in [row[0][0],row[0][1],row[1][1],row[0][0],row[1][1],row[1][0]]:
    mesh.surface_set_color(tone)
    mesh.surface_add_vertex(v)
 mesh.surface_end()

# LIGHTNING on the torn arm, as on his sheet: three arcs at most, each lives for a fifth of a second and then jumps elsewhere.
var arcs:=MultiMesh.new()
func make_arcs():
 var quad:=QuadMesh.new()
 var paint:=ShaderMaterial.new()
 paint.shader=preload("res://stage/body_arc.gdshader")
 paint.set_shader_parameter("sheet",preload("res://stage/surge.png"))
 quad.material=paint
 arcs.transform_format=MultiMesh.TRANSFORM_3D
 arcs.use_custom_data=true
 arcs.mesh=quad
 arcs.instance_count=4
 arcs.visible_instance_count=0
 var node:=MultiMeshInstance3D.new()
 node.multimesh=arcs
 node.top_level=true
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.custom_aabb=AABB(Vector3(-60,-5,-260),Vector3(120,60,300))
 parent.add_child(node)
const EVERY:=.24
func spark(t:float):
 var n:=0
 var eye:=parent.get_viewport().get_camera_3d()
 if eye:
  var carry:=parent.global_transform*on_bone("RightForeArm")
  var along:=(carry.basis*RIGHT_AXIS).normalized()
  var size:=unit*parent.scale.x
  var root:Vector3=carry*RIGHT_END
  var look:=(eye.global_position-root).normalized()
  var side:=along.cross(look).normalized()
  for k in 4:
   var own:=t+k*.071
   var turn:=floorf(own/EVERY)
   var chance:=fposmod(sin(turn*12.9+k*78.2)*43758.5,1.0)
   if chance<.42: continue
   var stage:=int(fposmod(own,EVERY)/EVERY*4)
   var from_side:=-1.0 if fposmod(chance*17,1.0)<.5 else 1.0
   var low:=lerpf(-.14,.02,fposmod(chance*31,1.0))
   var high:=low+lerpf(.09,.15,fposmod(chance*53,1.0))
   var a:=root+(along*low+side*from_side*.072)*size+look*size*.07
   var z:=root+(along*high+side*from_side*lerpf(.02,.10,fposmod(chance*71,1.0)))*size+look*size*.07
   var way:=z-a
   var wide:=way.length()/172.0*256.0
   var across:=way.normalized()
   var up:=look.cross(across).normalized()
   if up.dot(side)*from_side<0: up=-up
   arcs.set_instance_transform(n,Transform3D(Basis(across*wide,up*wide*.68,look),(a+z)*.5+up*wide*.68*80.0/256.0))
   arcs.set_instance_custom_data(n,Color(stage*208/1088.0,int(chance*997)%4*208/1088.0,208/1088.0,208/1088.0))
   n+=1
 arcs.visible_instance_count=n

# The blade as a line of light for everybody round him: [from, to] in the world.
func blade_line()->Array:
 var to_world:=parent.global_transform*blade.transform
 return [to_world.origin,to_world*Vector3.UP]

# IN THE FIGHT. The battle clock leads, like with the films: the blow falls in the picture in which the battle says so.
const Battle=preload("res://src/battle.gd")
const MIX:=.15 # seconds from one movement into the next
const STEP:=.16 # so far may a foot stay behind before it follows, in his heights
var clock:=-1.0
var serial:=-1
var keys:=[]
var strikes:=0.0 # the picture of the movement in which it hits
var shown_at:=-1.0 # the picture shown last, -1 while he stands
var pose_now:={}
var pose_was:={}
var blend:=1.0
var moved:=Vector3.ZERO # how far this movement takes him from the place the battle gives him
var stood:={"Left":Vector3.ZERO,"Right":Vector3.ZERO} # where he was when he set this foot down
var lifted:={"Left":Vector3.ZERO,"Right":Vector3.ZERO}
var goes:={"Left":1.0,"Right":1.0} # a step from 0 to 1
var pace:=Vector3.ZERO
var place_was:=Vector3.ZERO

func inks()->Array:
 var out:=[]
 for thing in [body,sleeve,clamp_ring,collar,gaiter]:
  if thing: out.append(thing.material_override)
 return out
func visible()->bool: return parent.visible
func shown()->bool: return clock>=0
# What everybody shoots at: his chest, wherever he leans.
func chest()->Vector3: return place_of("Spine2")+parent.global_basis.z.normalized()*leg*.3*parent.scale.x
# Where a foot of his stands on the road.
func sole(side:String)->Vector3:
 var at:=place_of(side+"Foot")
 return Vector3(at.x,parent.global_position.y,at.z)
func hide():
 parent.hide()
 clock=-1

static func longest_of(kind:String)->Array: return chop() if kind=="chop" else sweep()
const KNEELING:=-2
var kneels:=false
# Which picture of a movement is due, or -1: he stands or walks.
func due_picture(b)->float:
 kneels=b.beaten_back() or b.keen and b.dueling() and b.duel.part>=b.duel.Part.BROKEN
 if kneels:
  # Thrown back by his own shield: he waits behind the end of the duel in his first picture, then he gets up.
  if serial!=KNEELING:
   serial=KNEELING
   keys=kneel()
   strikes=9999.0
  return clampf((b.time-b.ward_at)*60,0,length(keys)-.01) if b.beaten_back() else 0.0
 var c=b.special
 if not b.swords() or not c or not c.kind in ["sweep","chop","charge"]: return -1.0
 var warn:bool=b.special_on and c.phase==c.Phase.WARNING
 var since:float=b.time-b.special_at
 if not warn and (b.special_at<b.down_at or since<0): return -1.0
 if serial!=c.serial:
  if not warn: return -1.0
  serial=c.serial
  broad=c.kind=="chop"
  runs=c.kind=="charge" and c.ticks_left>=RUNUP
  keys=charge(c.ticks_left,runs) if c.kind=="charge" else longest_of(c.kind)
  strikes=strikes_at(keys,4) if c.kind=="charge" else {"sweep":50.0,"chop":56.0}[c.kind]
 if measured!=serial:
  # Measured once for this blow: where the point of the blade (or his front foot) is when it strikes.
  measured=serial
  var row:={"sweep":(c.zones[0].rect.end.y if not c.zones.is_empty() else 720.0)-4,"chop":748.0,"charge":735.0}[c.kind] as float
  edge=scene.actor_world(270,row).z
  if c.kind=="charge": reaches=1.30*leg
  else:
   pose(keys[4 if c.kind=="sweep" else 5][0])
   var point:Vector3=blade.transform*Vector3.UP
   reaches=point.z
   if broad: lands_at=clampf(-.4-point.x*parent.scale.x,-3.5,3.5)
 var frame:float=strikes-c.ticks_left if warn else strikes+since*60
 return frame if frame<length(keys) else -1.0

# How he stands at the end of the film in which he gets up. From there he drops into his fighting stance with a short hop.
const UPRIGHT:={"hips":Vector3(0,.03,0),"yaw":0.0,"lean":1.0,"roll":0.0,"twist":0.0,"bow":3.0,"tilt":0.0,"look":0.0,"nod":6.0,
 "left":Vector3(.02,0,.02),"right":Vector3(-.03,0,0),"left_up":0.0,"right_up":0.0,"left_yaw":12.0,"right_yaw":-12.0,
 "arm":Vector3(-.66,-.72,.16),"fore":Vector3(-.40,-.84,.36),"gun_arm":Vector3(.62,-.70,.34),"gun_fore":Vector3(-.74,-.36,.57)}
const DROPS:=.42
var dropping:=0.0

# He stands: weight from leg to leg, breath in the chest, the blade never quite still, his eyes on her.
var busy_at:=-9.0 # when his last move ended
func standing(t:float,her:Vector3)->Dictionary:
 # Several rhythms that never come to rest together: weight, breath, a slow bob like a fighter's, the sword that will not wait.
 var spent:=exp(-maxf(0,t-busy_at)*.9)
 var breath:=sin(t*3.1)+1.5*spent*sin(t*7.0)
 var heave:=sin(t*3.1-.7)+1.5*spent*sin(t*7.0-.7) # the shoulders follow the chest
 var sway:=.80*sin(t*2.7)+.25*sin(t*5.4+1.0)
 var bob:=sin(t*5.4)
 var to_her:=clampf(rad_to_deg(atan2(her.x-parent.position.x,maxf(1.0,her.z-parent.position.z))),-26,26)
 return with(STANCE,{"hips":Vector3(.165*sway,-.14-.030*breath-.050*bob,.05*sin(t*2.7+.9)),"roll":6.0*sway,"tilt":-7.5*sway,"bow":12.0+4.6*breath+3.4*bob,"twist":to_her*.3+10.0*sin(t*2.7-.5),"look":to_her*.8+4.0*sin(t*1.5+2.0),"nod":5-3.4*breath+1.8*sin(t*5.4-.9),
  "arm":Vector3(-.64,-.70+.07*heave,.10+.09*sin(t*2.1)),"fore":Vector3(-.44+.14*sin(t*2.1-.5),-.74+.07*heave,.44+.16*sin(t*2.9)),
  "right_up":.065*pow(maxf(0,sin(t*2.7)),3),"left_up":.065*pow(maxf(0,-sin(t*2.7)),3),
  "gun_arm":Vector3(.68+.12*sway,-.66+.12*heave,.14-.18*sway),"gun_fore":Vector3(-.10-to_her*.012+.30*sin(t*2.7-.9),-.42+.22*sin(t*2.7+.8),.86)})

# His feet stand on the road. When he is moved, one after the other follows with a step.
var shift_to:=Vector3.ZERO
var shift_far:=0.0
var skips:=0.0 # how high the short jump aside is now, in his heights
func set_feet(dt:float,tall:float,free:bool,quick:bool):
 var here:=parent.position
 pace=pace.lerp((here-place_was)/dt if dt>.0001 else Vector3.ZERO,minf(1,dt*12))
 place_was=here
 var takes:=.11 if quick else .24
 for side in ["Left","Right"]:
  if free or (stood[side]-here).length()>tall*.9:
   stood[side]=here
   goes[side]=1.0
 var first:="Left" if (stood.Left-here).length()>=(stood.Right-here).length() else "Right"
 var second:="Right" if first=="Left" else "Left"
 if goes[first]>=1 and goes[second]>=(.55 if quick else .9) and (stood[first]-here).length()>STEP*tall*(.55 if quick else 1.0):
  goes[first]=0.0
  lifted[first]=stood[first]
 for side in ["Left","Right"]:
  var high:=0.0
  if goes[side]<1:
   goes[side]=minf(1,goes[side]+dt/takes)
   var s:=smoothstep(0,1,goes[side])
   var ahead:=pace*takes*.8
   ahead.y=0
   stood[side]=lifted[side].lerp(here+ahead.limit_length(tall*.20),s)
   high=sin(PI*s)
  var off:Vector3=(stood[side]-here)/parent.scale.x
  stride[side]=Vector3(off.x,high*(.22 if quick else .20),off.z)

# HE RUNS, HE DOES NOT GLIDE (found by tests/look_boss.gd, January 1). He had room for one step, pretended three and ran on the
# spot. With a long warning he leaps back first and comes in three strides, with a short one he lunges off his back leg. The foot
# that carries him stays on its spot of the road, the other one goes to where he will be.
const RUNUP:=72 # ticks of warning that are enough for the leap back
const COILED:=31.0 # pictures before the blow: from here the strides have the say
var runs:=false
var begun:=false
var start_z:=0.0
var spots:={} # where each foot stands on the road
var lifts:={} # where it left the road
var steps_done:=[] # 0 to come, 1 in the air, 2 on the road
# foot, leaves the road, comes down (pictures before the blow), and where beside him it comes down, in lengths of his leg
const STRIDES:=[["Left",-28.0,-16.0,Vector3(-.02,0,.42)],["Right",-18.0,-6.0,Vector3(-.10,0,.40)],["Left",-8.0,0.0,Vector3(-.02,0,.74)],["Right",-3.0,5.0,Vector3(-.18,0,-.24)]]
const LUNGES:=[["Left",-15.0,0.0,Vector3(-.02,0,.74)],["Right",-8.0,4.0,Vector3(-.18,0,-.24)]]
func way_in(before:float)->float:
 return lerpf(start_z,edge-reaches*parent.scale.x,pow(clampf(1+before/(30.0 if runs else 17.0),0,1),1.35))
func set_off():
 begun=true
 start_z=parent.position.z
 for side in ["Left","Right"]: spots[side]=parent.position+(pose_now[side.to_lower()]*leg+Vector3(stride[side].x,0,stride[side].z))*parent.scale.x
 steps_done=[0,0,0,0]
 moved=Vector3(0,0,-.8) # from here way_in says where he is
 shift_to=moved
 shift_far=0.0
# What the strides make of his pose: chest and arms swing with the foot that is in front, and both feet are where they stand.
func strides(before:float)->Dictionary:
 var size:float=leg*parent.scale.x
 var o:Dictionary
 if before>=0: o=keys[-4][0].duplicate()
 elif runs:
  var front:=smoothstep(-28,-16,before)-2*smoothstep(-16,-6,before) # 1: the left foot, -1: the right foot
  o=mix(keys[-8][0],keys[-7][0],{"all":smoothstep(-COILED,-22,before)}) # out of the crouch
  o=mix(o,mix(keys[-6][0],keys[-5][0],{"all":.5+.5*front}),{"all":smoothstep(-27,-16,before)})
  o=mix(o,keys[-4][0],{"all":smoothstep(-7,0,before)})
 else: o=mix(mix(keys[-8][0],keys[-7][0],{"all":smoothstep(-17,-9,before)}),keys[-4][0],{"all":smoothstep(-10,0,before)})
 var up:={"Left":0.0,"Right":0.0}
 var rides:=0.0
 var plan:Array=STRIDES if runs else LUNGES
 for k in plan.size():
  var step:Array=plan[k]
  var side:String=step[0]
  if before<step[1] or steps_done[k]==2: continue
  if steps_done[k]==0:
   steps_done[k]=1
   lifts[side]=spots[side]
  var u:=clampf((before-step[1])/(step[2]-step[1]),0,1)
  spots[side]=lifts[side].lerp(Vector3(parent.position.x,parent.position.y,way_in(step[2]))+step[3]*size,smoothstep(0,1,u))
  up[side]=sin(PI*u)
  rides+=up[side]*up[side]*(1.0 if step[2]<=0 else 0.0)
  if u>=1: steps_done[k]=2
 for side in up:
  var off:Vector3=(spots[side]-parent.position)/size
  o[side.to_lower()]=Vector3(off.x,0,off.z)
  o[side.to_lower()+"_up"]=(.34 if runs else .24)*up[side]
 o.hips=o.hips+Vector3.UP*rides*(.11 if runs else .06) # each stride carries him up and lets him down again
 return o

# A new attack may begin while he is still in the air from the last one. He finishes his leap first: what is left of it is
# carried over and runs out, instead of standing him on the road in one picture (found by tests/look_boss.gd, January 1).
const CARRIES:=.20
var carried:=Vector3.ZERO
var carried_at:=-9.0
var stood_at:=Vector3.ZERO
var move_was:=""
func carry_over(now:float,move:String,fresh:bool,tall:float):
 if fresh: carried=Vector3.ZERO
 elif move!=move_was:
  var gap:Vector3=stood_at-parent.position
  if gap.length()>.06*tall:
   carried=gap
   carried_at=now
 move_was=move
 var left:=clampf(1-(now-carried_at)/CARRIES,0,1)
 parent.position+=Vector3(carried.x*left*left*(3-2*left),carried.y*(1-(1-left)*(1-left)),carried.z*left*left*(3-2*left))
 stood_at=parent.position
 if left==0: carried=Vector3.ZERO

func show(b,at:Vector3,tall:float,sword,her:Vector3):
 scene=sword.parent
 parent.show()
 var dt:float=clampf(b.time-clock,0,.1) if clock>=0 and b.time>=clock else 0.0
 var fresh:bool=clock<0 or b.time<clock-.1 # (while she gets up after CONTINUE his clock swings back a little)
 clock=b.time
 var frame:=due_picture(b)
 var kind:String="" if frame<0 else "kneel" if kneels else str(b.special.kind)
 # Each movement wants its own room: a step back for the long blade, or a little aside.
 var goal:Vector3={"sweep":Vector3(-.10,0,0),"chop":Vector3(lands_at,0,-1.15),"charge":Vector3(0,0,-1.5*leg*tall/high if runs and not begun and frame<strikes-COILED else -.8)}.get(kind,Vector3.ZERO)
 if frame>=0 and frame>length(keys)-26: goal=Vector3.ZERO
 if fresh or goal.distance_to(shift_to)>.01:
  shift_to=goal
  shift_far=0.0 if fresh else goal.distance_to(moved)
 moved=goal if fresh else moved.move_toward(goal,dt*(maxf(5.2,shift_far/.34) if shift_far>.6 else 3.4))
 skips=(.075+.10*clampf((shift_far-3)/7,0,1))*sin(PI*clampf(1-moved.distance_to(goal)/shift_far,0,1)) if shift_far>.6 else 0.0
 var lean_in:=Vector3.ZERO
 if kind=="charge": lean_in.x=-sword.aside+sword.lane*1.30*clampf(sword.forward/.94,0,1)
 parent.scale=Vector3.ONE*tall/high
 parent.position=at+moved+lean_in
 # He leaps there and back, he never glides.
 parent.position+=Vector3.UP*(sword.hop+skips)*tall
 # How near he comes: what reaches furthest ends where the red ends. The sword never lies in the green, his foot comes
 # down before hers, and the blow of the chop is seen on the road and not under the buttons.
 var excess:=0.0
 if kind in ["sweep","chop","charge"]: excess=maxf(0,parent.position.z+reaches*parent.scale.x-edge)
 var move:=kind+str(serial if frame>=0 else -1)
 held_back=excess if fresh or move!=move_was else move_toward(held_back,excess,dt*60)
 parent.position.z-=held_back
 if kind!="charge" or frame<strikes-COILED or frame>=strikes+5 or fresh: begun=false
 elif not begun and not pose_now.is_empty(): set_off()
 if begun and frame<strikes: parent.position.z=way_in(frame-strikes)
 carry_over(b.time,move,fresh,tall)
 if fresh:
  place_was=parent.position
  pose_now={}
  been.clear()
  shown_at=-1
  blend=1.0
  if frame<0:
   # Straight out of the film: its last pose first.
   pose_was=UPRIGHT
   pose_now=UPRIGHT
   blend=0.0
   dropping=DROPS
  for side in stood:
   stood[side]=parent.position
   goes[side]=1.0
 var rushing:=begun
 set_feet(dt,tall,rushing or kneels or sword.hop+skips>.004 or carried.y>.02*tall and b.time<carried_at+CARRIES,frame>=0)
 # A new movement, or none any more: out of the pose that is on screen now.
 var starts:bool=(frame>=0)!=(shown_at>=0) or frame>=0 and frame<shown_at-1
 if starts and not pose_now.is_empty():
  pose_was=pose_now
  blend=0.0
 blend=minf(1,blend+dt/(DROPS if dropping>0 else MIX))
 if frame>=0 or blend>=1: dropping=0
 if frame>=0: busy_at=b.time
 var still:=standing(b.time,her)
 var steps:float=maxf(stride.Left.y,stride.Right.y)
 var lean:float=(stride.Left.y-stride.Right.y)
 still.hips+=Vector3(-.28*lean,-.10*steps,0)
 still.roll+=14.0*lean
 still.tilt-=10.0*lean
 still.twist+=22.0*lean
 jumps=kind
 digs=kind=="chop" and frame>strikes-4 and frame<strikes+26 or kneels and frame<108
 if dropping>0:
  # one foot after the other goes out to the side, his weight comes down on them
  still.left_up=.10*sin(PI*clampf(blend/.6,0,1))
  still.right_up=.10*sin(PI*clampf((blend-.4)/.6,0,1))
  still.hips.y-=.10*sin(PI*clampf((blend-.55)/.45,0,1))
 var swift:bool=frame>=0 and absf(frame-strikes)<16
 var passes:=3 if swift and shown_at>=0 and frame-shown_at>.5 else 1
 for k in range(1,passes+1):
  var part:=k/float(passes)
  var want:Dictionary=at_picture(lerpf(shown_at,frame,part) if passes>1 else frame,still)
  if begun: want=strides(frame-strikes)
  if frame>=0: want=mix(want,still,{"all":smoothstep(length(keys)-34,length(keys)-12,frame),"left":0.0,"right":0.0,"left_up":0.0,"right_up":0.0}) # his feet get there with steps of their own
  pose_now=mix(pose_was,want,{"all":smoothstep(0,1,blend)}) if blend<1 else want
  if blend<1:
   for side in ["left","right"]: # into another stance with a step, not on his soles
    var far:float=((want[side] as Vector3)-(pose_was[side] as Vector3)).length()
    if far>.035: pose_now[side+"_up"]=maxf(pose_now[side+"_up"],minf(.16,.04+far*.5)*sin(PI*smoothstep(0,1,blend)))
  pose_now=leap(pose_now,sword,frame,b.time-dt*(1-part))
  since_pose=1.0 if fresh else dt/passes
  pose(pose_now)
  remember(b.time-dt*(1-part))
 if frame<0: been.clear()
 shown_at=frame
 parent.force_update_transform()
 blade.force_update_transform()
 skeleton.force_update_all_bone_transforms()
 if kind=="sweep" and absf(frame-strikes)<15: draw_trail(b.time)
 else: (streak.mesh as ImmediateMesh).clear_surfaces()
 spark(b.time)
 digs_now=kind=="chop" and frame>strikes-3 and frame<strikes+40
 covered=1.0 if kind!="chop" or frame<strikes else 1-smoothstep(30,38,frame-strikes)
 keep_behind(her+Vector3.UP*.9)
# HE LEAPS with his whole weight: down into the knees first, legs drawn up in the air, the back one trailing.
var aloft:=-9.0 # when he was last seen in the air
func leap(p:Dictionary,sword,frame:float,now:float)->Dictionary:
 var air:float=clampf(sword.hop/(sword.HOP*1.5)+skips*7.0,0,1)
 var before:float=(strikes-frame)-({"chop":18.0,"sweep":14.4}.get(jumps,-99.0)) # pictures until he takes off
 var dip:float=sin(PI*clampf(1-before/11.0,0,1)) if before>-1 and before<11 else 0.0
 if air>.02: aloft=now
 elif aloft>-1 and now-aloft>.5: aloft=-9.0
 var since:float=now-aloft if air<=.02 and aloft>-1 else -1.0 # seconds since his feet are down again
 var sinks:float=minf(1,since/.05)*exp(-maxf(0,since-.05)*8.5) if since>=0 and jumps!="chop" else 0.0
 if sinks<.02: sinks=0.0
 if air<.01 and dip<.01 and sinks<=0: return p
 var o:=p.duplicate()
 o.hips+=Vector3(0,-.13*dip-.05*air,-.03*dip)
 o.lean+=7.0*dip+5.0*sinks
 o.bow+=6.0*dip+17.0*sinks
 o.nod-=9.0*sinks
 o.hips+=Vector3(0,-.15*sinks,.02*sinks)
 o.arm=(o.arm+Vector3(-.16,-.22,0)*sinks).normalized()
 o.gun_arm=(o.gun_arm+Vector3(.16,-.22,0)*sinks).normalized()
 o.left_up+=.10*air
 o.right_up+=.19*air
 o.left+=Vector3(-.05,0,.05)*air
 o.right+=Vector3(.05,0,-.20)*air
 return o
var jumps:=""
func at_picture(frame:float,still:Dictionary)->Dictionary: return at_(keys,frame) if frame>=0 else still

func local(point:Vector3)->Vector3: return parent.global_transform.affine_inverse()*point
func out(v:Vector3)->Vector3: return parent.global_basis*v

# Where his arms end, measured on the model at rest (in its own space): the axis of each round collar and the point
# where the gun begins in it.
const RIGHT_AXIS:=Vector3(.885,-.337,.322)
const RIGHT_END:=Vector3(.088,.545,.295)
const LEFT_AXIS:=Vector3(.890,-.377,-.257)
const LEFT_END:=Vector3(.090,.5495,-.3095)
const SLEEVE:=.132 # how large the torn sleeve is, in heights of his model
const LONG:=.465 # the blade from the sleeve to the point, as on his sheet
const SEAT:=-0.048 # how far out of the collar it starts
const COLLAR:=.072 # outer radius of the round collar of his sword arm
const COLLAR_AT:=-.078 # its middle
const CUFF:=Vector3(-.098,.605,.306) # the middle of the end of his upper arm, on the model at rest
const UPPER_AXIS:=Vector3(.31,-.53,.79) # the way the upper arm runs there
const RIBS:=7
const CLAMP:=.078 # inner radius of the clamp
const CLAMP_AT:=-.075 # behind the collar
const CLAMP_FACES:=Vector3(.35,.30,-1.0) # the way its disc looks
# What carries a point of the model at rest to where that bone has it now, in the space of his parent.
func on_bone(name:String)->Transform3D:
 var bone:int=bones[name]
 return parent.global_transform.affine_inverse()*skeleton.global_transform*skeleton.get_bone_global_pose(bone)*skeleton.get_bone_global_rest(bone).affine_inverse()
func straighten(name:String,axis:Vector3,way:Vector3):
 var bone:int=bones[name]
 var now:=(parent.global_basis*(on_bone(name).basis*axis)).normalized()
 var want:=(parent.global_basis*way).normalized()
 var turn:=Quaternion(now,want)
 var above:=(skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone))).basis.get_rotation_quaternion()
 skeleton.set_bone_pose_rotation(bone,above.inverse()*turn*above*skeleton.get_bone_pose_rotation(bone))
# One pose: a dictionary with every channel. All of them are numbers or vectors, so two poses can be mixed.
const CHANNELS:=["hips","yaw","lean","roll","twist","bow","tilt","look","nod","left","right","left_up","right_up","arm","fore","gun_arm","gun_fore","left_yaw","right_yaw","heel","knee"] # heel: his right sole turned up behind him, knee: that knee lies on the road
var sunk:=0.0
var since_pose:=1.0 # seconds since the last pose
func goal_of(side:String,p:Dictionary)->Vector3:
 var spot:Vector3=p[side.to_lower()]
 return home[side]+Vector3(spot.x,p[side.to_lower()+"_up"]+stride[side].y,spot.z)*leg+Vector3(stride[side].x,0,stride[side].z)
func pose(p:Dictionary):
 skeleton.reset_bone_poses()
 model.position=Vector3(0,ground,0)
 # hips: where they are and where they face
 whole("Hips",Quaternion(Vector3.UP,deg_to_rad(p.yaw))*Quaternion(Vector3.BACK,deg_to_rad(-p.roll))*Quaternion(Vector3.RIGHT,deg_to_rad(p.lean)))
 var now:=local(place_of("Hips"))
 model.position+=rest_hips+p.hips*leg-now
 # Is his leg too short for the spot his foot stands on, he bends his knees: the hips come down, the foot is not dragged along.
 var sinks:=0.0
 for side in ["Left","Right"]:
  var bears:=1-smoothstep(0.0,.16,p[side.to_lower()+"_up"]+stride[side].y) # a foot in the air holds nothing down
  var far:Vector3=local(place_of(side+"UpLeg"))-goal_of(side,p)
  var flat_far:=Vector2(far.x,far.z).length()
  sinks=maxf(sinks,bears*(far.y-sqrt(maxf(.05,pow(leg*.985,2)-flat_far*flat_far))))
 # Softly, and only so far: what is missing then he takes from his heel, which leaves the road first.
 sunk=lerpf(sunk,minf(sinks,leg*.17),1-exp(-since_pose*16))
 model.position.y-=sunk
 # the chest turns further than the hips, a third in each part of the spine
 var share:=0.0
 for name in ["Spine","Spine1","Spine2"]:
  share+=1.0/3
  whole(name,Quaternion(Vector3.UP,deg_to_rad(p.yaw+p.twist*share))*Quaternion(Vector3.BACK,deg_to_rad(-lerpf(p.roll,p.tilt,share)))*Quaternion(Vector3.RIGHT,deg_to_rad(lerpf(p.lean,p.bow,share))))
 whole("Head",Quaternion(Vector3.UP,deg_to_rad(p.look))*Quaternion(Vector3.RIGHT,deg_to_rad(p.nod)))
 # feet stay where they are set, the knees follow
 for side in ["Left","Right"]:
  var raised:float=p[side.to_lower()+"_up"]+stride[side].y
  var goal:=goal_of(side,p)
  var sign:=1.0 if side=="Left" else -1.0
  var toward:Vector3=out(Vector3(sin(deg_to_rad(p["left_yaw" if side=="Left" else "right_yaw"])),0,1).normalized()+Vector3(sign*.35,0,0))
  if side=="Right" and p.get("knee",0.0)>0: toward=toward.lerp(out(Vector3(.55,-1.0,.45).normalized()),p.knee)
  reach(side+"UpLeg",side+"Leg",side+"Foot",parent.global_transform*goal,toward)
  whole(side+"Foot",Quaternion(Vector3.UP,deg_to_rad(p["left_yaw" if side=="Left" else "right_yaw"]))*Quaternion(Vector3.RIGHT,raised*1.6+(p.get("heel",0.0) if side=="Right" else 0.0)))
 # arms: where the upper arm points and where the forearm points. The blade is the forearm made longer.
 aim("RightArm","RightForeArm",p.arm)
 aim("RightForeArm","RightHand",p.fore)
 straighten("RightForeArm",RIGHT_AXIS,p.fore)
 # The point stays above the road. Where it is meant to go in, only the point goes in.
 var carried:=on_bone("RightForeArm")
 var points:=(carried.basis*RIGHT_AXIS).normalized()
 var starts:Vector3=carried*(RIGHT_END+RIGHT_AXIS*SEAT)
 var lowest:float=((-.055 if digs else .045)*unit-starts.y)/(unit*(LONG+SLEEVE*.34))
 if points.y<lowest:
  var flat_way:=Vector3(points.x,0,points.z).normalized()
  var up:=clampf(lowest,-.98,.5)
  straighten("RightForeArm",RIGHT_AXIS,flat_way*sqrt(1-up*up)+Vector3.UP*up)
 aim("LeftArm","LeftForeArm",p.gun_arm)
 aim("LeftForeArm","LeftHand",p.gun_fore)
 if not armless: skeleton.set_bone_pose_scale(bones["RightHand"],Vector3.ONE*.02)
 var carry:=on_bone("RightForeArm")
 var way:=(carry.basis*RIGHT_AXIS).normalized()
 var to:Vector3=carry*(RIGHT_END+RIGHT_AXIS*SEAT)
 var long:float=unit*LONG
 var flat:=way.cross(Vector3(0,0,1))
 if flat.length()<.05: flat=Vector3.RIGHT
 flat=flat.normalized()
 var thick:float=unit*SLEEVE
 var mouth:Vector3=to-way*thick*.02
 blade.transform=Transform3D(Basis(flat*long,way*long,flat.cross(way)*long),mouth)
 if sleeve: sleeve.transform=Transform3D(Basis(flat*thick,-way*thick,-flat.cross(way)*thick),to)
 if collar: collar.transform=Transform3D(Basis(flat,-way,-flat.cross(way))*Basis.from_scale(Vector3(1,.78,1)*unit*COLLAR),carry*(RIGHT_END+RIGHT_AXIS*COLLAR_AT))
 if gaiter:
  var upper:=on_bone("RightArm")
  var from:Vector3=upper*CUFF
  var lead:Vector3=(upper.basis*UPPER_AXIS).normalized()*unit
  var into:Vector3=carry*(RIGHT_END+RIGHT_AXIS*COLLAR_AT)
  var bend:=[from-lead*.045,from+lead*.045,into-way*unit*.066,into+way*unit*.012]
  var last:=-1.0
  for k in RIBS:
   var u:=k/float(RIBS-1)
   var spot:Vector3=bend[0].bezier_interpolate(bend[1],bend[2],bend[3],u)
   var along:Vector3=bend[0].bezier_derivative(bend[1],bend[2],bend[3],u).normalized()
   var aside:=along.cross(Vector3.FORWARD if absf(along.z)<.8 else Vector3.UP).normalized()
   var gap:float=bend[0].distance_to(bend[3])/(RIBS-1)
   var round_:float=unit*(.043+.008*u)*(1.0 if k%2==0 else .74)
   gaiter.multimesh.set_instance_transform(k,Transform3D(Basis(aside*round_,along.cross(aside)*round_,along*maxf(gap,unit*.012)*(.58 if k%2==0 else .80)),spot))
 if clamp_ring:
  var other:=on_bone("LeftForeArm")
  var along:=(other.basis*LEFT_AXIS).normalized()
  var outward:=other.basis*CLAMP_FACES
  outward=(outward-along*outward.dot(along)).normalized()
  clamp_ring.transform=Transform3D(Basis(along.cross(outward),along,outward)*Basis.from_scale(Vector3.ONE*unit*CLAMP),other*(LEFT_END+LEFT_AXIS*CLAMP_AT))
 for thing in [body,sleeve,clamp_ring,collar,gaiter]:
  var dress:ShaderMaterial=thing.material_override as ShaderMaterial if thing else null
  if dress==null: continue
  dress.set_shader_parameter("blade_from",parent.global_transform*to)
  dress.set_shader_parameter("blade_to",parent.global_transform*(to+way*long))
  dress.set_shader_parameter("blade_light",1.0 if blade.visible else 0.0)

# How deep the heroine stands, for everything that must stay behind her.
var covered:=1.0
var digs_now:=false
func keep_behind(her:Vector3):
 var cam:=parent.get_viewport().get_camera_3d()
 if cam==null: return
 var deep:float=-(cam.global_transform.affine_inverse()*her).z-3.2
 var seen:=cam.global_transform.affine_inverse()
 var side_of:=(seen*her).x
 # How much his blade points at us: only then it is lifted over the troops (body_behind.gdshaderinc).
 var line:=blade_line()
 var way:Vector3=((line[1] as Vector3)-(line[0] as Vector3)).normalized()
 # And only until the fire of the blow stands: from then on arm and blade are both behind it.
 var aims:=smoothstep(.02,.40,way.dot(cam.global_basis.z))*smoothstep(.20,-.15,way.y)*covered
 for thing in [body,blade,sleeve,clamp_ring,collar,gaiter,streak]:
  if thing==null: continue
  var look:Material=thing.material_override
  while look is ShaderMaterial:
   look.set_shader_parameter("hers",deep)
   look.set_shader_parameter("her_side",side_of)
   look.set_shader_parameter("toward",aims)
   look.set_shader_parameter("whole_arm",1.0 if broad and digs_now else 0.0)
   look=look.next_pass

func whole(name:String,turned:Quaternion):
 var bone:int=bones[name]
 var above:=(skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone))).basis.get_rotation_quaternion()
 var base:=parent.global_basis.get_rotation_quaternion()
 skeleton.set_bone_pose_rotation(bone,above.inverse()*(base*turned*base.inverse()*rest[name]))
func aim(bone:String,tip:String,way:Vector3): swing(bone,place_of(tip)-place_of(bone),out(way.normalized()))

static func mix(a:Dictionary,b:Dictionary,t:Dictionary)->Dictionary:
 var o:={}
 for key in CHANNELS:
  var k:float=t.get(key,t.all)
  if key in ["arm","fore","gun_arm","gun_fore"]: o[key]=a[key].normalized().slerp(b[key].normalized(),k) if a[key].normalized().dot(b[key].normalized())>-.98 else a[key].lerp(b[key],k)
  else: o[key]=lerp(a.get(key,0.0),b.get(key,0.0),k)
 return o

const STANCE:={"hips":Vector3(0,-.06,0),"yaw":0.0,"lean":4.0,"roll":0.0,"twist":0.0,"bow":8.0,"tilt":0.0,"look":0.0,"nod":4.0,
 "left":Vector3(.20,0,.05),"right":Vector3(-.20,0,0),"left_up":0.0,"right_up":0.0,"left_yaw":14.0,"right_yaw":-14.0,
 "arm":Vector3(-.62,-.72,.10),"fore":Vector3(-.42,-.80,.42),"gun_arm":Vector3(.62,-.74,.10),"gun_fore":Vector3(-.15,-.45,.88)}
static func with(base:Dictionary,change:Dictionary)->Dictionary:
 var o:=base.duplicate()
 for key in change: o[key]=change[key]
 return o

# HE KNEELS where his own shield threw him: one knee on the road, he leans on the blade he has rammed into it, chest
# heaving. Then he tears it out, sets his foot down hard, looks at her from below and rises to his full height.
# The dust of it is in sword.gd (kneel_dust): blade out at 1.67 s, foot down at 2.24 s.
static func kneel()->Array:
 var k0:=STANCE
 # The leg he kneels on lies out to the side: both legs are to be seen at every moment.
 var down:=with(k0,{"hips":Vector3(.06,-.50,-.02),"yaw":6.0,"lean":8.0,"roll":-3.0,"twist":-8.0,"bow":11.0,"tilt":-5.0,"look":0.0,"nod":22.0,
  "left":Vector3(.26,0,.26),"left_yaw":18.0,"right":Vector3(-.46,.0,-.30),"right_up":.02,"right_yaw":-72.0,"heel":.10,"knee":1.0,
  "arm":Vector3(-.92,-.06,.34),"fore":Vector3(-.20,-.88,.42),"gun_arm":Vector3(.66,-.68,.30),"gun_fore":Vector3(-.26,-.58,.77)})
 var torn:=with(down,{"hips":Vector3(.02,-.42,.0),"yaw":-10.0,"twist":-18.0,"bow":12.0,"tilt":3.0,"roll":0.0,"nod":0.0,
  "arm":Vector3(-.86,-.30,.42),"fore":Vector3(-.84,.02,.54)})
 var over_:=with(torn,{"hips":Vector3(.08,-.36,.08),"yaw":-2.0,"lean":12.0,"roll":6.0,"twist":-12.0,"bow":22.0,"tilt":5.0,"nod":4.0,"right":Vector3(-.32,0,-.10),"right_up":.13,"right_yaw":-34.0,"heel":.20,"knee":.25,
  "arm":Vector3(-.88,-.34,.33),"fore":Vector3(-.88,-.10,.46)})
 var stamp:=with(k0,{"hips":Vector3(-.02,-.36,.06),"lean":14.0,"bow":30.0,"twist":-6.0,"nod":-6.0,"left":Vector3(.26,0,.26),"left_yaw":18.0,"heel":0.0,"knee":0.0,
  "arm":Vector3(-.84,-.46,.28),"fore":Vector3(-.80,-.34,.50),"gun_arm":Vector3(.74,-.60,.30),"gun_fore":Vector3(.10,-.45,.88)})
 var tall_:=with(k0,{"hips":Vector3(.0,.0,.0),"lean":0.0,"bow":-7.0,"nod":4.0,
  "arm":Vector3(-.80,-.56,.20),"fore":Vector3(-.66,-.60,.46),"gun_arm":Vector3(.80,-.58,.14),"gun_fore":Vector3(.34,-.56,.75)})
 return [[down,0,"",0],[down,0,"",98,"pant"],[torn,13,"in",3,"kneel"],[over_,11,"both",0,"kneel"],[stamp,9,"in",16,"kneel"],[tall_,34,"both",8,"kneel"],[k0,24,"both",0,"kneel"]]
# THE SWEEP, blade from picture left to picture right.
static func sweep()->Array:
 var k0:=STANCE
 var k1:=with(k0,{"right":Vector3(-.32,0,-.06),"hips":Vector3(-.08,-.16,0),"yaw":-16.0,"lean":9.0,"twist":-10.0,"bow":15.0,"tilt":-4.0,"look":-2.0,"nod":2.0,"arm":Vector3(-.78,-.55,-.10),"fore":Vector3(-.66,-.66,.18),"gun_arm":Vector3(.55,-.72,.35),"gun_fore":Vector3(-.10,-.30,.95)})
 var k2:=with(k0,{"right":Vector3(-.42,0,-.10),"hips":Vector3(-.16,-.27,-.04),"yaw":-30.0,"lean":8.0,"roll":-6.0,"twist":-32.0,"bow":10.0,"tilt":-4.0,"look":20.0,"nod":-4.0,"left_yaw":4.0,"right_yaw":-34.0,
  "arm":Vector3(-.90,.06,-.38),"fore":Vector3(-.84,.42,-.34),"gun_arm":Vector3(.34,-.86,.38),"gun_fore":Vector3(-.22,-.42,.88)}) # the blade beside him, seen in its full length
 var k3:=with(k2,{"hips":Vector3(-.04,-.33,.06),"yaw":14.0,"lean":10.0,"roll":2.0,"twist":-62.0,"bow":18.0,"tilt":-4.0,"look":-2.0,"left":Vector3(.46,0,.24),"left_up":.05,"left_yaw":26.0,"right_yaw":-20.0,
  "arm":Vector3(-.94,-.04,-.34),"fore":Vector3(-.96,.10,-.26),"gun_arm":Vector3(.55,-.50,.67),"gun_fore":Vector3(.30,-.15,.94)})
 var k4:=with(k3,{"hips":Vector3(.10,-.38,.14),"yaw":28.0,"roll":6.0,"twist":-18.0,"bow":22.0,"tilt":4.0,"look":4.0,"nod":6.0,"left_up":0.0,"left_yaw":16.0,"right_yaw":-8.0,
  "arm":Vector3(-.64,-.30,.70),"fore":Vector3(-.50,-.20,.84),"gun_arm":Vector3(.85,-.45,.25),"gun_fore":Vector3(.75,-.25,.60)})
 var k5:=with(k4,{"hips":Vector3(.12,-.38,.14),"yaw":30.0,"roll":8.0,"twist":12.0,"bow":20.0,"tilt":8.0,"look":8.0,"left_yaw":2.0,"right_up":.04,"right_yaw":10.0,
  "arm":Vector3(.18,-.34,.92),"fore":Vector3(.62,-.18,.76),"gun_arm":Vector3(.90,-.40,-.15),"gun_fore":Vector3(.95,-.20,.20)})
 # his back foot stays where it is and turns on its toes
 var k6:=with(k5,{"hips":Vector3(.20,-.24,.12),"yaw":34.0,"roll":9.0,"twist":30.0,"bow":15.0,"tilt":12.0,"look":14.0,"nod":4.0,"left_yaw":-8.0,"right_up":.09,"right_yaw":26.0,
  "arm":Vector3(.38,-.34,.86),"fore":Vector3(.90,.10,.42),"gun_arm":Vector3(.62,-.52,-.58),"gun_fore":Vector3(.85,-.35,-.38)})
 # Then he takes the blade up over himself and back to his side: not a second time through the road.
 var k7:=with(k6,{"hips":Vector3(.10,-.30,.04),"yaw":26.0,"twist":4.0,"bow":12.0,"lean":8.0,"tilt":5.0,"look":4.0,"nod":4.0,"right_up":0.0,"right_yaw":-4.0,
  "arm":Vector3(-.10,-.34,.93),"fore":Vector3(.46,.84,.28),"gun_arm":Vector3(.80,-.58,-.10),"gun_fore":Vector3(.72,-.55,.42)})
 var k8:=with(k0,{"hips":Vector3(.02,-.16,.02),"yaw":4.0,"twist":-14.0,"bow":6.0,"tilt":-3.0,"look":2.0,"nod":2.0,"left":Vector3(.40,0,.20),
  "arm":Vector3(-.80,-.42,.42),"fore":Vector3(-.62,.70,.34),"gun_arm":Vector3(.72,-.68,.05),"gun_fore":Vector3(.25,-.52,.82)})
 # [pose, pictures at 60 a second on the way to it, how it gets there, pictures it is held]
 return [[k0,0,"",0],[k1,8,"out",0],[k2,11,"out",22],[k3,7,"in",0],[k4,5,"",0],[k5,5,"",2],[k6,12,"out",0],[k7,15,"both",0],[k8,14,"both",2],[k0,22,"both",0]]
# THE CHOP: straight down in front of him, with everything he has.
static func chop()->Array:
 var k0:=STANCE
 # sinks, the blade swings back past his hip, the chest turns away from it
 var k1:=with(k0,{"hips":Vector3(.03,-.24,.02),"yaw":-14.0,"lean":16.0,"twist":-16.0,"bow":32.0,"look":0.0,"nod":-4.0,"arm":Vector3(-.76,-.62,-.18),"fore":Vector3(-.74,-.64,-.20),"gun_arm":Vector3(.58,-.70,.42),"gun_fore":Vector3(.10,-.40,.91)})
 # up on his legs, arched backward, the blade high behind his head, the cannon out in front for balance. HELD
 var k2:=with(k0,{"hips":Vector3(.05,-.08,-.12),"yaw":-18.0,"lean":-6.0,"twist":-20.0,"bow":-14.0,"tilt":-6.0,"look":4.0,"nod":10.0,"left":Vector3(.26,0,.20),"left_yaw":10.0,"right_yaw":-26.0,
  "arm":Vector3(-.80,.50,-.33),"fore":Vector3(-.60,.66,-.45),"gun_arm":Vector3(.46,-.40,.79),"gun_fore":Vector3(.14,-.12,.98)})
 # hips and the front foot go first, the chest still leans back, the blade is still behind him
 var k3:=with(k2,{"hips":Vector3(.02,-.12,.20),"yaw":4.0,"lean":8.0,"twist":-18.0,"bow":-8.0,"nod":6.0,"left":Vector3(.24,0,.62),"left_up":.04,"left_yaw":6.0,
  "arm":Vector3(-.52,.84,.12),"fore":Vector3(-.28,.84,-.46),"gun_arm":Vector3(.66,-.50,.56),"gun_fore":Vector3(.45,-.20,.87)})
 # the blade comes over the top
 var k4:=with(k3,{"hips":Vector3(.03,-.26,.30),"yaw":8.0,"lean":18.0,"twist":-4.0,"bow":24.0,"nod":8.0,"left_up":0.0,
  "arm":Vector3(-.26,.46,.85),"fore":Vector3(-.02,.52,.85),"gun_arm":Vector3(.82,-.52,.10),"gun_fore":Vector3(.72,-.42,.55)})
 # in the road: deep on the front leg, chest over the knee, the back leg long behind him
 var k5:=with(k4,{"hips":Vector3(.04,-.46,.34),"yaw":12.0,"lean":26.0,"twist":8.0,"bow":46.0,"tilt":4.0,"nod":4.0,"right":Vector3(-.24,0,-.22),"right_yaw":-30.0,
  "arm":Vector3(-.18,-.50,.85),"fore":Vector3(.02,-.80,.60),"gun_arm":Vector3(.78,-.28,-.56),"gun_fore":Vector3(.80,-.10,-.59)})
 # the weight goes on after it: shoulder down, head over the blade
 var k6:=with(k5,{"hips":Vector3(.05,-.52,.38),"bow":54.0,"lean":30.0,"tilt":7.0,"nod":14.0,"gun_arm":Vector3(.72,-.02,-.69),"gun_fore":Vector3(.78,.18,-.60)})
 # he looks up at her first, then tears it out
 var k7:=with(k6,{"hips":Vector3(.03,-.42,.28),"bow":38.0,"lean":20.0,"tilt":2.0,"nod":-8.0,"arm":Vector3(-.30,-.62,.72),"fore":Vector3(-.16,-.62,.77),"gun_arm":Vector3(.80,-.55,-.20),"gun_fore":Vector3(.72,-.50,.48)})
 var pull:=with(k6,{"hips":Vector3(-.02,-.34,.14),"yaw":-8.0,"twist":-10.0,"bow":30.0,"lean":12.0,"tilt":-5.0,"nod":2.0,"arm":Vector3(-.10,-.62,.78),"fore":Vector3(.04,-.86,.51),"gun_arm":Vector3(.66,-.40,.64),"gun_fore":Vector3(.30,-.20,.93)})
 var free:=with(k7,{"hips":Vector3(-.10,-.24,.06),"yaw":-22.0,"twist":-20.0,"bow":8.0,"lean":4.0,"tilt":-8.0,"nod":-4.0,"arm":Vector3(-.84,-.12,.53),"fore":Vector3(-.82,.20,.54)})
 var k8:=with(k0,{"hips":Vector3(.0,-.16,.10),"yaw":2.0,"lean":8.0,"bow":18.0,"nod":0.0,"left":Vector3(.24,0,.30),"right":Vector3(-.22,0,-.08),"arm":Vector3(-.56,-.74,.38),"fore":Vector3(-.50,-.66,.56),"gun_arm":Vector3(.66,-.72,.10),"gun_fore":Vector3(.10,-.48,.87)})
 # his right foot stays out of the lane she dodged into
 for k in [k1,k2,k3,k4,k5,k6,k7,pull,free]: k.right=Vector3(k.right.x+(.14 if k==k1 or k==k2 else .24),k.right.y,k.right.z-(.10 if k==k1 or k==k2 else 0.0))
 return [[k0,0,"",0],[k1,11,"out",0],[k2,14,"both",17],[k3,6,"in",0],[k4,4,"",0],[k5,4,"",5],[k6,6,"out",8],[pull,12,"both",2],[free,9,"both",0],[k8,16,"both",0],[k0,18,"both",0]]
# THE CHARGE: a bull. Horns down, face to us, arms laid back like wings. He paws the road, coils, three huge strides, rams
# through them and throws his head up. (First try: shoulder first. From the front that was a heap without a face.)
static func charge(warning:=86,leaps:=false)->Array:
 var k0:=STANCE
 var k1:=with(k0,{"hips":Vector3(-.05,-.26,-.06),"lean":14.0,"bow":36.0,"nod":12.0,"left":Vector3(.10,0,.26),"right":Vector3(-.12,0,-.18),"left_yaw":12.0,"right_yaw":-22.0,
  "arm":Vector3(-.90,-.42,.02),"fore":Vector3(-.88,.38,.28),"gun_arm":Vector3(.52,-.82,-.18),"gun_fore":Vector3(-.34,-.56,.75)})
 # he scrapes the back foot over the road, his weight rocks with it
 var k2:=with(k1,{"hips":Vector3(.06,-.28,.04),"roll":5.0,"tilt":6.0,"bow":40.0,"nod":16.0,"right":Vector3(-.14,0,-.50),"right_up":.12})
 var k3:=with(k1,{"hips":Vector3(-.02,-.32,-.08),"roll":-2.0,"tilt":-2.0,"bow":38.0,"nod":13.0,"right":Vector3(-.12,0,-.06),"right_up":.02})
 # coiled, as low as he gets, quite still, the horns on her
 var k4:=with(k1,{"hips":Vector3(-.02,-.46,-.24),"lean":24.0,"bow":44.0,"nod":8.0,"right":Vector3(-.15,0,-.44),
  "arm":Vector3(-.94,-.32,-.08),"fore":Vector3(-.90,.36,.22),"gun_arm":Vector3(.56,-.74,-.36),"gun_fore":Vector3(-.36,-.46,.81)})
 var k5:=with(k4,{"hips":Vector3(.0,-.24,.26),"lean":32.0,"bow":46.0,"nod":6.0,"left":Vector3(.06,0,.34),"right":Vector3(-.14,0,-.66),"right_up":.10})
 var k6:=with(k5,{"hips":Vector3(-.09,-.30,.30),"yaw":18.0,"twist":-34.0,"roll":-8.0,"tilt":-15.0,"look":-12.0,"nod":16.0,"bow":54.0,"left":Vector3(.02,0,-.60),"left_up":.22,"right":Vector3(-.02,0,.72),"right_up":.02,"right_yaw":-6.0,
  "arm":Vector3(-.82,-.50,.26),"fore":Vector3(-.74,.48,.46),"gun_arm":Vector3(.72,-.50,-.50),"gun_fore":Vector3(-.10,-.66,.68)})
 var k7:=with(k5,{"hips":Vector3(.09,-.14,.34),"yaw":-18.0,"twist":34.0,"roll":8.0,"tilt":15.0,"look":12.0,"nod":2.0,"bow":38.0,"left":Vector3(-.02,0,.74),"left_up":.02,"left_yaw":6.0,"right":Vector3(-.04,0,-.62),"right_up":.22,
  "arm":Vector3(-.96,-.18,-.20),"fore":Vector3(-.96,.24,.06),"gun_arm":Vector3(.48,-.84,.20),"gun_fore":Vector3(-.52,-.30,.80)})
 # impact: one line from the back heel to the horns
 var k8:=with(k7,{"hips":Vector3(.02,-.38,.40),"yaw":-4.0,"twist":4.0,"lean":34.0,"bow":52.0,"tilt":2.0,"roll":0.0,"nod":14.0,"right_up":0.0,"right":Vector3(-.18,0,-.24),
  "arm":Vector3(-.95,-.26,-.14),"fore":Vector3(-.92,.34,.16),"gun_arm":Vector3(.56,-.70,-.44),"gun_fore":Vector3(-.36,-.42,.83)})
 # he tears his head up, chest open, arms flung wide: they fly
 var k9:=with(k8,{"hips":Vector3(.0,-.10,.36),"yaw":0.0,"twist":0.0,"lean":-4.0,"bow":-20.0,"tilt":0.0,"nod":-26.0,
  "arm":Vector3(-.92,-.34,.06),"fore":Vector3(-.80,.34,.44),"gun_arm":Vector3(.74,-.66,-.04),"gun_fore":Vector3(-.10,-.52,.85)})
 var k10:=with(k0,{"hips":Vector3(.0,-.24,.14),"lean":12.0,"bow":24.0,"nod":8.0,"left":Vector3(.26,0,.42),"right":Vector3(-.24,0,-.18),"arm":Vector3(-.74,-.60,.30),"fore":Vector3(-.62,-.66,.42),"gun_arm":Vector3(.74,-.62,.24),"gun_fore":Vector3(.30,-.56,.77)})
 # As much run-up as the warning leaves: twice over the road, once, or straight down into the crouch. The rest is stillness.
 var leap:=11 if leaps else 0 # first he is in the air, and comes down crouched
 warning-=leap
 var scrapes:=2 if warning>=94 else 1 if warning>=72 else 0
 var keys:=[[k0,0,"",0],[k1,20,"both",0,"air"] if leaps else [k1,9,"out",0]]
 for i in scrapes: keys.append_array([[k2,7,"in",0],[k3,7,"out",1]])
 keys.append([k4,12,"both",maxi(3,warning-9-15*scrapes-12-31)])
 keys.append_array([[k5,7,"in",0],[k6,9,"",0],[k7,9,"",0],[k8,6,"in",4],[k9,13,"both",9],[k10,20,"both",0],[k0,22,"both",0]])
 return keys
# The picture in which a move strikes: the end of the way to its pose number so many from the end.
static func strikes_at(keys:Array,from_end:int)->int:
 var n:=0
 for i in keys.size()-from_end+1: n+=keys[i][1]+(keys[i][3] if i<keys.size()-from_end else 0)
 return n
const NAMES:=["stance","sink","wound up","hips first","blade passes","contact","over-swing","caught","push up","stance"]

static func length(keys:Array)->int:
 var n:=0
 for k in keys: n+=k[1]+k[3]
 return n
# Where he is after so many pictures. In each move the hips go first, the chest after them, the arm and the blade last.
static func at_(keys:Array,frame:float)->Dictionary:
 var t:=frame
 for i in range(1,keys.size()):
  var k:Array=keys[i]
  var a:Dictionary=keys[i-1][0]
  if keys[i-1][3]>0 and keys[i-1][4 if keys[i-1].size()>4 else 2]!="pant": a=held(keys,i-1,1.0)
  if t<k[1]:
   var u:float=t/k[1]
   if i==3 and k.size()<5: return mix(a,k[0],{"all":ease_of("both",u),"twist":u*u*u,"bow":u*u,"tilt":u*u,"arm":u*u*u,"fore":u*u*u*u,"look":u*u})
   var out_:=mix(a,k[0],{"all":ease_of(k[2],u),"arm":ease_of(k[2],lag(u,.10)),"fore":ease_of(k[2],lag(u,.20)),"twist":ease_of(k[2],lag(u,.06)),"look":ease_of(k[2],lag(u,.12)),"gun_fore":ease_of(k[2],lag(u,.12))})
   # Nobody slides on his soles: in the quiet parts one foot is lifted and set down, then the other.
   if k[1]>=9 and not (k.size()>4 and k[4]=="air"):
    var moves:=[]
    for side in ["left","right"]:
     if ((k[0][side] as Vector3)-(a[side] as Vector3)).length()>=.035: moves.append(side)
    for side in ["left","right"]:
     var far:float=((k[0][side] as Vector3)-(a[side] as Vector3)).length()
     if far<.035 or a[side+"_up"]>.03 or k[0][side+"_up"]>.03: continue
     # One foot alone takes its time, and his weight goes over to the other one (in half the time it was a twitch, January 1).
     var w:float=u if moves.size()<2 else clampf(u/.52,0,1) if side=="left" else clampf((u-.46)/.54,0,1)
     if moves.size()<2: out_.hips+=Vector3((-.07 if side=="left" else .07)*sin(PI*w),.02*sin(PI*w),0)
     out_[side]=(a[side] as Vector3).lerp(k[0][side],smoothstep(0,1,w))
     out_[side+"_up"]=minf(.24 if moves.size()>1 else .15,.05+far*.6)*sin(PI*w)
   return out_
  t-=k[1]
  if t<k[3]: return held(keys,i,t/k[3],t)
  t-=k[3]
 return keys[-1][0]
# Held, but never still: the movement goes on a little further the way it came, slower and slower. Wound up he trembles
# with it, after a blow it shakes through him and dies away, on his knee he fights for breath.
static func held(keys:Array,i:int,part:float,t:=0.0)->Dictionary:
 var k:Array=keys[i]
 if k.size()>4 and k[4]=="pant":
  var calm:=1-.45*part
  var breath:=sin(t*.125)
  var o:Dictionary=k[0].duplicate()
  o.bow+=6.5*breath*calm
  o.nod-=5.0*sin(t*.125-.6)*calm
  o.hips+=Vector3(0,.022*breath,0)
  o.tilt+=1.6*sin(t*.06)
  o.gun_arm=(o.gun_arm+Vector3(0,.05*breath,0)).normalized()
  return o
 var long:float=k[3]
 var go:float=(.24 if long>=12 else .10)*(1-(1-part)*(1-part))
 var o:=mix(keys[i-1][0],k[0],{"all":1+go})
 for side in ["left","right"]:
  o[side]=k[0][side]
  o[side+"_up"]=k[0][side+"_up"]
 if long>=12:
  var coil:=smoothstep(0,1,part)
  o.twist+=sin(t*2.3)*2.4*coil-7.0*coil
  o.bow+=5.0*coil
  o.look+=6.0*coil
  o.hips+=Vector3(sin(t*2.7)*.006-.02,sin(t*2.1)*.006-.045,0)*coil
  o.fore=(o.fore+Vector3(.02*sin(t*2.9),.025*sin(t*2.5),0)*coil).normalized()
 elif part<1:
  var shake:=exp(-t*.30)*sin(t*1.55)
  o.bow+=5.5*shake
  o.tilt+=3.4*shake
  o.hips+=Vector3(0,.016*shake,0)
 return o
static func lag(u:float,by:float)->float: return clampf((u-by)/(1-by),0,1)
static func ease_of(how:String,u:float)->float:
 match how:
  "in": return u*u
  "out": return 1-(1-u)*(1-u)
  "both": return u*u*(3-2*u)
 return u
