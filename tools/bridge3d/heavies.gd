extends RefCounted

# What the special soldiers do, drawn: the heavy laser's steady beam from the
# muzzle to whatever it holds, the mortar's shell over everybody's heads.
const Battle=preload("res://src/battle.gd")
const Heavies=preload("res://src/heavies.gd")
const LENS:=Vector3(0,.2419,.9703)
const UP:=Vector3(0,.9703,-.2419)
const MOST:=40
# Their places in the squad: lasers in the first line beside her, mortars in the
# second. In the sheet: two rows each after the rifleman's two.
const PLACES:=[[1,0,3,2],[7,6,9,8]]
# Muzzle and tube, in cells from the soles, standing and walking.
const TIP:=[[Vector2(.315,.80),Vector2(.32,.74)],[Vector2(.075,.86),Vector2(.17,.85)]]
var batch:=MultiMesh.new()
var used:=0
var kinds:={} # slot in the squad: 1 laser, 2 mortar
var burst_for:={}
var kicks:=[-9.0,-9.0,-9.0,-9.0]

func _init(parent:Node3D):
 var quad:=QuadMesh.new()
 var paint:=ShaderMaterial.new()
 paint.shader=preload("res://stage/heavies.gdshader")
 paint.set_shader_parameter("sheet",preload("res://stage/heavies.png"))
 # Over the raiders, behind the squad.
 paint.render_priority=1
 quad.material=paint
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_custom_data=true
 batch.use_colors=true
 batch.mesh=quad
 batch.instance_count=MOST
 batch.visible_instance_count=0
 var node:=MultiMeshInstance3D.new()
 node.multimesh=batch
 node.sorting_offset=40
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.custom_aabb=AABB(Vector3(-60,-5,-260),Vector3(120,80,300))
 parent.add_child(node)

func put(basis:Basis,at:Vector3,how:Color,tint:=Color.WHITE):
 if used>=MOST: return
 batch.set_instance_transform(used,Transform3D(basis,at))
 batch.set_instance_custom_data(used,how)
 batch.set_instance_color(used,tint)
 used+=1

func flat(at:Vector3,size:float,turn:float,cell:int,alpha:=1.0):
 var right:=Vector3.RIGHT.rotated(LENS,turn)
 put(Basis(right*size,LENS.cross(right)*size,LENS),at,Color(cell,1,0,0),Color(1,1,1,alpha))

# Who stands where, before the squad is drawn.
func muster(b:Battle):
 kinds.clear()
 if not b.elites: return
 for kind in 2:
  for k in b.heavies.count[kind]:
   if PLACES[kind][k]<b.recruits: kinds[PLACES[kind][k]]=kind+1

func tip(scene,kind:int,k:int)->Vector3:
 var i:int=PLACES[kind][k]
 var running:int=0 if scene.last_formation==null else int(scene.last_formation.jogging[mini(i/6,3)])
 var at:Vector2=TIP[kind][running]*scene.ALLY_CELL
 return scene.ally_place(i)+scene.shoved[i]+Vector3(at.x,at.y*.97+.03,-at.y*.242+.116)

func goal(b:Battle,scene)->Vector3:
 match b.heavies.aim:
  Heavies.Aim.BOSS:
   if b.warded and b.warding() and scene.sword and scene.sword.behind_shield(b): return scene.Spots.on_him(scene.sword.at_feet,scene.sword.tall_now,Vector2(560,520))
   return scene.boss.position+Vector3.UP*scene.BOSS_HEIGHT*scene.boss.scale.x*.60+LENS*1.2
  Heavies.Aim.FOE:
   for foe in b.foes.active:
    if foe.id==b.heavies.aim_id: return scene.foe_world(foe.x,foe.y)+Vector3.UP*scene.foe_height(foe,false)+LENS*.8
 return scene.foe_world(b.heavies.aim_x,b.heavies.aim_y)+Vector3.UP*2.3+LENS*.4

func sync(b:Battle,scene,t:float):
 used=0
 if b.elites:
  if b.heavies.sweeping(t): sweep(b,scene,t)
  else: beams(b,scene,t)
  shells(b,scene,t)
 batch.visible_instance_count=used

# SHOTS INSTEAD OF STICKS (Stephen, 181: "something just looks off"). The beams stood in the air all the time like rods
# from the rifle to the target, with a sun in front of each barrel. Now every laser fires short hard bolts, one after the
# other: it cracks out thin, swells, and is gone; the barrel flashes, the target spits sparks. Off until he has seen it.
static var bolts:=OS.has_environment("BOLTS")
const BEAT:=.58 # seconds from one bolt of a soldier to his next
const LIT:=.30 # so long it is seen
func fire(b:Battle,scene,t:float):
 var h=b.heavies
 var to:=goal(b,scene)
 var struck:=0.0
 for k in h.count[0]:
  if PLACES[0][k]>=b.recruits: continue
  var clock:float=t+k*BEAT/maxi(1,h.count[0])
  var age:float=fposmod(clock,BEAT)
  var turn:float=floorf(clock/BEAT)
  if age>LIT or t-h.held_since<.05: continue
  var from:=tip(scene,0,k)
  # Each bolt goes a hand's breadth elsewhere, like aimed fire, not like a pointer.
  var way:Vector3=to+Vector3(sin(turn*2.4+k)*.55,cos(turn*3.1+k*2)*.45,0)-from
  var long:float=way.length()
  if long<1.0: continue
  var along:Vector3=way/long
  var side:Vector3=LENS.cross(along).normalized()
  # Head first: in a twentieth of a second it is there, then the tail follows.
  var head:float=clampf(age/.05,0,1)
  var tail:float=smoothstep(.12,LIT,age)
  var body:float=(1-tail)*head
  var wide:float=1.25*sin(PI*clampf((age+.03)/(LIT+.03),0,1))
  var middle:Vector3=from+way*(tail+(head-tail)*.5)
  if (head-tail)*long>.4: put(Basis(along*long*(head-tail),side*maxf(.12,wide),LENS),middle,Color(0,long*(head-tail)/9.0,fposmod(t*5.2+k*.37,1.0),.22))
  var flash:float=1-clampf(age/.11,0,1)
  if flash>0:
   flat(from+along*.35+LENS*.2,.55+.75*flash,turn*1.9+k,1,flash)
   scene.lamps.extra.append([from+along*1.5+Vector3.UP*.3,4.5,.8*flash,Color(.35,.8,1),1.0])
  if age>.04 and age<.24:
   var hit:float=1-(age-.04)/.20
   flat(from+way+LENS*.3+UP*.3,1.0+1.5*(1-hit)+.5*body,turn*2.7,2,hit)
   struck=maxf(struck,hit)
 if struck>0: scene.lamps.extra.append([to+LENS,6.5,1.1*struck,Color(.35,.82,1),1.0])

func beams(b:Battle,scene,t:float):
 var h=b.heavies
 if h.aim==Heavies.Aim.NONE or h.count[0]==0: return
 if bolts: return fire(b,scene,t)
 var to:=goal(b,scene)
 var since:float=t-h.held_since
 # The beam shoots out, thin at first, then stands.
 var out:=clampf(since/.16,0,1)
 var full:=smoothstep(.10,Heavies.TURN,since)
 for k in h.count[0]:
  if PLACES[0][k]>=b.recruits: continue
  var from:=tip(scene,0,k)
  var way:=(to-from)*out
  var long:=way.length()
  if long<.5: continue
  var along:=way/long
  var side:=LENS.cross(along).normalized()
  var wide:=lerpf(.35,1.05,full)*(1+.06*sin(t*31+k*2.1))
  put(Basis(along*long,side*wide,LENS),from+way*.5,Color(0,long/9.0,fposmod(t*2.6+k*.37,1.0),.10))
  flat(from+along*.1+LENS*.2,1.15*(.9+.12*sin(t*37+k)),t*2+k,1)
  scene.lamps.extra.append([from+along*2+Vector3.UP*.3,4.0,.45*full,Color(.35,.8,1),1.0])
 if out<1: return
 flat(to+LENS*.3+UP*.35,(1.7+.25*h.count[0])*(.88+.2*absf(sin(t*23))),.25*sin(t*17),2)
 scene.lamps.extra.append([to+LENS,6.0,.9*full,Color(.35,.82,1),1.0])

# All lasers together: their beams meet in one ball of light over the squad, and
# out of it one huge beam sweeps the whole road, there and back.
var seared:=-10.0
func sweep(b:Battle,scene,t:float):
 var h=b.heavies
 var age:float=t-h.volley_at[Heavies.LASER]
 if seared<h.volley_at[Heavies.LASER]: seared=h.volley_at[Heavies.LASER]+Heavies.SWEEP_IN
 var tips:=[]
 for k in h.count[0]: if PLACES[0][k]<b.recruits: tips.append(tip(scene,0,k))
 if tips.is_empty(): return
 var heart:=Vector3.ZERO
 for one in tips: heart+=one/tips.size()
 heart+=Vector3(0,3.2,-1.2)
 var grown:=smoothstep(0,Heavies.SWEEP_IN,age)
 var fades:=1-smoothstep(Heavies.SWEEP-.22,Heavies.SWEEP,age)
 for one in tips:
  var way:Vector3=heart-one
  var long:=way.length()
  put(Basis(way,LENS.cross(way/long).normalized()*.9*fades,LENS),one+way*.5,Color(0,long/9.0,fposmod(t*3.4,1.0),.10))
  flat(one+LENS*.2,1.3*fades,t*2,1)
 flat(heart+LENS*.5,(1.0+3.4*grown+.4*sin(t*47))*fades,t*1.7,1)
 flat(heart+LENS*.6,(.8+3.0*grown)*(.9+.2*absf(sin(t*29)))*fades,-t*2.3,2)
 scene.lamps.extra.append([heart,16.0,1.5*grown*fades,Color(.35,.82,1),1.0])
 if age<Heavies.SWEEP_IN: return
 var out:=clampf((age-Heavies.SWEEP_IN)/.10,0,1)
 var line:float=h.sweep_x(t)
 var end:Vector3=scene.boss.position+Vector3.UP*scene.BOSS_HEIGHT*scene.boss.scale.x*.55+LENS*1.4 if b.boss>0 else scene.foe_world(line,205)+Vector3.UP*2.2
 var whole:Vector3=(end-heart)*out
 var far:=whole.length()
 var along:=whole/far
 var side:=LENS.cross(along).normalized()
 var throb:=1+.07*sin(t*39)
 for part in [[15.0,.40,2.1],[9.0,1.0,4.3],[4.8,1.0,6.0]]:
  put(Basis(whole,side*part[0]*throb*fades,LENS),heart+whole*.5+LENS*.1*part[2],Color(0,far/22.0,fposmod(t*part[2],1.0),.03),Color(1,1,1,part[1]))
 if out<1: return
 flat(end+LENS*.8,(17.0+2.4*sin(t*33))*fades,.3*sin(t*19),2)
 scene.lamps.extra.append([end+LENS*2,15.0,1.6*fades,Color(.35,.82,1),1.0])
 # What it touches on the road goes up behind it.
 if b.boss<=0 and t-seared>.13 and fades>.5:
  seared=t
  var row:=lerpf(250,470,fposmod(t*7.31,1.0))
  scene.siege.burst(scene.foe_world(line,row)+Vector3.UP*.3,t,5.2)

func shells(b:Battle,scene,t:float):
 for shell in b.heavies.shells:
  var whose:int=shell[4]
  var from:=tip(scene,1,whose)
  var to:Vector3
  if b.boss>0 or shell[3]<=0: to=scene.boss.position+Vector3(sin(shell[0]*7)*1.6,scene.BOSS_HEIGHT*scene.boss.scale.x*.45,1.5)
  else: to=scene.foe_world(shell[2],shell[3])
  var age:float=t-shell[0]
  var u:=age/Heavies.FLIGHT
  if u<1:
   # Up in a high arc and down on them, nose first.
   var high:float=11.0+.05*from.distance_to(to)
   var at:=from.lerp(to,u)+Vector3.UP*high*4*u*(1-u)
   var next:=from.lerp(to,u+.02)+Vector3.UP*high*4*(u+.02)*(.98-u)
   var turn:=Vector2((next-at).dot(Vector3.RIGHT),(next-at).dot(UP)).angle()-PI*.5
   if not bolts:
    flat(at,1.9,turn,3)
    if age<.30: scene.siege.puff(from+Vector3.UP*.5,2.2+age*4,age*1.6,shell[0]*3.1)
   else:
    # The shell is as big as the tube it came from, small up in the sky, and drags a thin tail of smoke through its arc.
    for n in 7:
     var back:=u-.030*(n+1)
     if back<0: break
     var was:=from.lerp(to,back)+Vector3.UP*high*4*back*(1-back)
     scene.siege.puff(was,.55+.13*n,.10+n*.12,shell[0]*3.1+n*.37)
    flat(at,1.25-.25*sin(PI*u),turn,3)
    # The tube spits fire, warm, not the cold light of the lasers.
    if age<.14: scene.siege.stand(from+Vector3.UP*.55+LENS*.2,2.6*(1-age/.14)+.6,2.6*(1-age/.14)+.6,0,Color(-1,3,0,0),Color(1,.78,.42,1-age/.14))
    if age<.45: scene.siege.puff(from+Vector3.UP*(.5+age*2.2),1.1+age*2.4,age/.45,shell[0]*3.1)
  elif not burst_for.has(shell[0]):
   burst_for[shell[0]]=true
   if burst_for.size()>60: burst_for.clear()
   scene.siege.burst(to+Vector3.UP*.4,shell[1],3.4)
   scene.siege.scar(to,shell[1],1.5)
