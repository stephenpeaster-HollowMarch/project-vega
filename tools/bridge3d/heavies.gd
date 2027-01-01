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
 stage=parent
 var quad:=QuadMesh.new()
 var paint:=ShaderMaterial.new()
 paint.shader=preload("res://stage/heavies.gdshader")
 paint.set_shader_parameter("sheet",preload("res://stage/heavies.png"))
 if bolts: paint.set_shader_parameter("bolts",load("res://stage/bolts.png"))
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
 if not bolts: return
 var over:MultiMeshInstance3D=node.duplicate()
 front=MultiMesh.new()
 front.transform_format=MultiMesh.TRANSFORM_3D
 front.use_custom_data=true
 front.use_colors=true
 var sheet:=QuadMesh.new()
 var ink:ShaderMaterial=paint.duplicate()
 ink.render_priority=3
 sheet.material=ink
 front.mesh=sheet
 front.instance_count=12
 front.visible_instance_count=0
 over.multimesh=front
 parent.add_child(over)

var front:MultiMesh
var ahead:=0
func before(basis:Basis,at:Vector3,how:Color,tint:=Color.WHITE):
 if ahead>=12: return
 front.set_instance_transform(ahead,Transform3D(basis,at))
 front.set_instance_custom_data(ahead,how)
 front.set_instance_color(ahead,tint)
 ahead+=1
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
 ahead=0
 if b.elites:
  if b.heavies.sweeping(t): sweep(b,scene,t)
  else: beams(b,scene,t)
  shells(b,scene,t)
 batch.visible_instance_count=used
 if front: front.visible_instance_count=ahead

# SHOTS INSTEAD OF STICKS (Stephen, 181: "something just looks off"). The beams stood in the air all the time like rods
# from the rifle to the target, with a sun in front of each barrel. Now every laser fires one short drawn bolt after the
# other: bright head, thin tail, aimed once when it leaves the barrel, and it flies. Off until he has seen it.
static var bolts:=not OS.has_environment("BEAMS") # his yes January 1 (181)
const BEAT:=.44 # seconds from one bolt of a soldier to his next
const FLY:=.22 # from the barrel to the target
const SPARK:=.18
const BOLT:=[.30,1.25] # its length as a share of the way (it flies away from us and is seen shortened), its height in metres
var stage # the bridge
var aimed:={} # soldier: [which shot, from, to]
func fire(b:Battle,scene,t:float):
 var h=b.heavies
 var mark:=[h.aim,h.aim_id,h.aim_x]
 for k in h.count[0]:
  if PLACES[0][k]>=b.recruits: continue
  var clock:float=t+k*BEAT/maxi(1,h.count[0])
  var age:float=fposmod(clock,BEAT)
  var turn:int=floori(clock/BEAT)
  if not aimed.has(k) or aimed[k][0]!=turn:
   # Aimed once. Whoever it was meant for may fall meanwhile: the bolt flies on where it was sent, to its end.
   if scene.musters and scene.absent(PLACES[0][k]): continue # nobody fires before he is there
   if age>.035 or h.aim==Heavies.Aim.NONE or through_her(scene,tip(scene,0,k),chest(b,scene)): continue
   aimed[k]=[turn,tip(scene,0,k),chest(b,scene),mark]
  var from:Vector3=aimed[k][1]
  # It was aimed at where he walks: as long as he lives the bolt meets him, and the splash stays on him.
  if aimed[k][3]==mark and h.aim!=Heavies.Aim.NONE: aimed[k][2]=chest(b,scene)
  var to:Vector3=aimed[k][2]
  var way:=to-from
  var far:=way.length()
  if far<1.0: continue
  var along:=way/far
  var side:=LENS.cross(along).normalized()
  if age<.085:
   # the star at the barrel, two drawings
   var wide:float=[3.3,2.9][int(age>.045)]
   put(Basis(along.cross(LENS).cross(LENS).normalized()*-wide if absf(along.dot(LENS))<.99 else Vector3.RIGHT*wide,side*wide,LENS),from+along*.35+LENS*.1,Color(7+int(age>.045),0,0,1))
   scene.lamps.extra.append([from+along*2.2+UP*.3,2.4,.5*(1-age/.085),Color(.35,.8,1),1.0])
  if age<FLY:
   var head:float=minf(far,4.0+far*age/FLY)
   var whole:=clampf(far*BOLT[0],5.0,40.0)
   var long:float=minf(whole,head)
   put(Basis(along*long,side*BOLT[1]*lerpf(.45,1.0,long/whole),LENS),from+along*(head-long*.5),Color(4+posmod(turn+floori(age*30),3),0,0,1))
   scene.lamps.extra.append([from+along*head,4.2,.55,Color(.35,.82,1),1.0])
  elif age<FLY+SPARK:
   var hit:float=1-(age-FLY)/SPARK
   flat(to+LENS*1.2,1.7+1.5*(1-hit),turn*2.7,2,smoothstep(0,.5,hit))
   scene.lamps.extra.append([to+LENS,5.0,.9*hit,Color(.35,.82,1),1.0])
func way_of(along:Vector3)->float: return Vector2(along.dot(Vector3.RIGHT),along.dot(UP)).angle()-PI*.5
# The middle of his body, a little toward us.
func chest(b:Battle,scene)->Vector3:
 var h=b.heavies
 if h.aim==Heavies.Aim.RAIDER: return scene.foe_world(h.aim_x,h.aim_y)+Vector3.UP*1.5+LENS*.5
 return goal(b,scene)

func beams(b:Battle,scene,t:float):
 var h=b.heavies
 if bolts:
  fire(b,scene,t)
  return
 if h.aim==Heavies.Aim.NONE or h.count[0]==0: return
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
  else: to=scene.foe_world(270.0 if bolts and single(shell) else shell[2],shell[3])+own(shell)
  var late_by:=second(shell)
  var age:float=t-shell[0]-late_by
  var u:=age/(Heavies.FLIGHT-late_by)
  if u<1 and not (bolts and u<.022): # the first moment it is still in the tube
   # Up in a high arc and down on them, nose first.
   var high:float=arc(from,to)*(1.16 if late_by>0 else 1.0)
   var at:=from.lerp(to,u)+Vector3.UP*high*4*u*(1-u)+swerve(u)
   var next:=from.lerp(to,u+.02)+Vector3.UP*high*4*(u+.02)*(.98-u)+swerve(u+.02)
   var turn:=Vector2((next-at).dot(Vector3.RIGHT),(next-at).dot(UP)).angle()-PI*.5
   if bolts:
    # The nose points where it goes in the picture: up, over the top, and down on them.
    var goes:Vector2=scene.on_glass(next)-scene.on_glass(at)
    turn=Vector2(goes.x,-goes.y).angle()-PI*.5
   if not bolts:
    flat(at,1.9,turn,3)
    if age<.30: scene.siege.puff(from+Vector3.UP*.5,2.2+age*4,age*1.6,shell[0]*3.1)
   else:
    # Larger on its way down, or nobody would see what hits them. Smoke and fire of it: see smoke() below.
    var size:=lerpf(1.25,2.6,smoothstep(.0,.9,u))
    if u<.11:
     var right:=Vector3.RIGHT.rotated(LENS,turn)
     var back_:=Vector3.RIGHT.rotated(LENS,turn+PI)
     before(Basis(back_*size*.7,LENS.cross(back_)*size*.9,LENS),at+LENS.cross(back_)*size*.72+LENS*1.1,Color(9,0,0,1))
     before(Basis(right*size,LENS.cross(right)*size,LENS),at+LENS*1.2,Color(3,1,0,0))
    else:
     # A short flame at its tail the whole way: the eye never loses it, up, over the top and down.
     var tail:=Vector3.RIGHT.rotated(LENS,turn+PI)
     var burns:=size*lerpf(.95,1.30,smoothstep(.12,.30,u))*(1.0+.15*sin(t*50+whose))
     put(Basis(tail*burns*.8,LENS.cross(tail)*burns,LENS),at+LENS.cross(tail)*(size*.34+burns*.42)-LENS*.05,Color(9,0,0,1))
     flat(at,size,turn,3)
  elif u>=1 and not burst_for.has([shell[0],whose] if bolts else shell[0]):
   burst_for[[shell[0],whose] if bolts else shell[0]]=true
   if burst_for.size()>60: burst_for.clear()
   if not bolts: scene.siege.burst(to+Vector3.UP*.4,shell[1],3.4)
   scene.siege.scar(to,shell[1],1.5,-1.0,false,bolts)
  if bolts and age>=0 and age<.095:
   var high_:float=2.2*(1-age/.16)
   var lean:=UP.rotated(LENS,-.20) # as the tube leans over his shoulder
   before(Basis(lean.cross(LENS)*high_,lean*high_,LENS),from+Vector3.RIGHT*.10-UP*.38+lean*high_*.5+LENS*1.4,Color(9,0,0,1))
   scene.lamps.extra.append([from+LENS*.5,3.2,.34*(1-age/.11),Color(1,.66,.28),1.0]) # it lights him and his neighbours

# How high a shell flies. The new ones stay under the score, so the eye never loses them.
func arc(from:Vector3,to:Vector3)->float: return 11.0+.05*from.distance_to(to) if not bolts else 8.6+.030*from.distance_to(to)+.16*from.x

# The smoke of the shells and the fire of the tube. The siege empties its list when its turn comes, so it calls this
# itself (guests in siege.gd). Drawn from the squad's turn it was wiped away every single time.
func smoke(b:Battle,_spot):
 if not bolts or not b.elites: return
 var scene=stage
 var t:float=b.time
 for shell in b.heavies.shells:
  var late_by:=second(shell)
  var flies:=Heavies.FLIGHT-late_by
  var age:float=t-shell[0]-late_by
  var u:=age/flies
  if age<0 or age>flies+.9: continue
  var from:=tip(scene,1,shell[4])
  var to:Vector3
  if b.boss>0 or shell[3]<=0: to=scene.boss.position+Vector3(sin(shell[0]*7)*1.6,scene.BOSS_HEIGHT*scene.boss.scale.x*.45,1.5)
  else: to=scene.foe_world(270.0 if bolts and single(shell) else shell[2],shell[3])+own(shell)
  var high:=arc(from,to)*(1.16 if late_by>0 else 1.0)
  # Only near the tube: higher up the smoke stood before the raiders and cut the bolts into pieces.
  for n in 15:
   var back:=.0085*n
   if back>u-.010: break
   var old:float=(u-.010-back)*flies/lerpf(.34,.14,n/14.0)
   if old>1: continue
   scene.siege.puff(from.lerp(to,back)+Vector3.UP*high*4*back*(1-back)+swerve(back)-LENS*.4,lerpf(1.0,.28,n/14.0),.10+.90*old,shell[0]*3.1+n*.37+shell[4])
  if u>=1:
   # It bursts on the road, flat at its foot, each a little different in size and time.
   var late:float=age-flies+.03
   if late>=0: scene.siege.blast(to+Vector3.UP*.1,(10.0 if shell[6]<2 else 6.5)*(1.0-.16*(shell[4]%2)),late*1.25,shell[4]%2==1,true)
  # its shadow runs over the road below it and gathers where it will come down
  if u<1:
   var ground:=from.lerp(to,u)
   ground.y=.02
   scene.siege.lay(ground,lerpf(1.3,2.6,u),lerpf(1.0,2.0,u),Color(-1,0,.55,0),Color(1,1,1,lerpf(.25,.75,u)),.05)
  # A volley of fourteen shells may not hide the road: then one small puff for each.
  var alone:=b.heavies.shells.size()<5
  for k in 3 if alone else 1:
   if age<.32: scene.siege.puff(from+Vector3((k-1.0 if alone else 0.0)*.6*(.4+age),-.5+age*2.4,0)+LENS*.8,.9+age*.9,age/.32,shell[0]*3.1+k*.41)

# Two tubes fire at the same moment: one shell comes down left, one right, never into each other.
func own(shell:Array)->Vector3: return Vector3((1.0 if shell[4]%2==0 else -1.0)*3.2,0,(shell[4]%3)*1.6) if bolts and single(shell) else Vector3.ZERO
# One shot of a mortar, not one of the fourteen of a tapped volley: those keep the places the fight gave them.
func single(shell:Array)->bool: return shell[6]<2
func second(shell:Array)->float: return .13 if bolts and single(shell) and shell[4]%2==1 else 0.0
func swerve(u:float)->Vector3: return Vector3(3.2*sin(PI*minf(u*1.6,1.0))*(1-u),0,0) if bolts else Vector3.ZERO
# Does the line of fire run behind her on the screen? Then he holds his fire this time, the others go on.
func through_her(scene,from:Vector3,to:Vector3)->bool:
 var head:Vector2=scene.on_glass(scene.leader()+Vector3.UP*4.3)
 var a:Vector2=scene.on_glass(from)
 var b:Vector2=scene.on_glass(to)
 if absf(a.x-head.x)>60.0 or a.y<=head.y or b.y>=head.y: return false
 var there:float=lerpf(a.x,b.x,(a.y-head.y)/(a.y-b.y))
 return (there-head.x)*signf(a.x-head.x)<24.0
