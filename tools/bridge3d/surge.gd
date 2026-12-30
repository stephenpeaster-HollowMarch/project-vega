extends RefCounted

# Overdrive on Vega herself (queue 91). Drawn lightning that is really there: it
# leaves her, strikes something, lights it and leaves a mark. 0 as it was.
# 1 it strikes the road around her, 2 an aura burns around her, 3 it jumps from
# her gun to the guns of her troops.
static var look:=0
const LENS:=Vector3(0,.2419,.9703)
const UP:=Vector3(0,.9703,-.2419)
const SHEET:=2048.0
const GOLD:=Color(1.0,.74,.26)
const MOST:=40
const LIFE:=[.04,.15,.27,.35]
const EVERY:=.40
var behind:=MultiMesh.new()
var before:=MultiMesh.new()
var floor_marks:=MultiMesh.new()
var used:={}
var marks:=[]
var struck:={}

func layer(parent:Node3D,into:MultiMesh,order:int):
 var quad:=QuadMesh.new()
 var paint:=ShaderMaterial.new()
 paint.shader=preload("res://stage/surge.gdshader")
 paint.set_shader_parameter("sheet",load("res://stage/surge.png"))
 paint.render_priority=order
 quad.material=paint
 into.transform_format=MultiMesh.TRANSFORM_3D
 into.use_custom_data=true
 into.use_colors=true
 into.mesh=quad
 into.instance_count=MOST
 into.visible_instance_count=0
 used[into]=0
 var node:=MultiMeshInstance3D.new()
 node.multimesh=into
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.custom_aabb=AABB(Vector3(-60,-5,-260),Vector3(120,60,300))
 parent.add_child(node)

func _init(parent:Node3D):
 layer(parent,floor_marks,0)
 layer(parent,behind,2) # she is drawn at 4
 layer(parent,before,5)

func put(into:MultiMesh,basis:Basis,at:Vector3,cut:Rect2,tint:=Color.WHITE):
 var n:int=used[into]
 if n>=MOST: return
 into.set_instance_transform(n,Transform3D(basis,at))
 into.set_instance_custom_data(n,Color(cut.position.x/SHEET,cut.position.y/SHEET,cut.size.x/SHEET,cut.size.y/SHEET))
 into.set_instance_color(n,tint)
 used[into]=n+1

# From one point to another. In its picture an arc stands on two feet, 172 of 256
# apart, and bows upward.
func arc(into:MultiMesh,a:Vector3,z:Vector3,stage:int,kind:int,bow:float):
 var way:=z-a
 var scale:=way.length()/172.0*256.0
 var side:=way.normalized()
 var up:=LENS.cross(side).normalized()
 if up.dot(UP)<0 or absf(up.dot(UP))<.35 and up.x*(z.x-hero_x)<0: up=-up
 var middle:=(a+z)*.5+up*scale*bow*(208.0-128.0)/256.0
 put(into,Basis(side*scale,up*scale*bow,LENS),middle,Rect2(stage*208,1208+kind*208,208,208),Color(1.0,.90,.62))

var hero_x:=0.0
func mark(at:Vector3,when:float,size:float):
 marks.append([Vector3(at.x,.05,at.z),when,size])
 if marks.size()>16: marks.pop_front()

func sync(b,s,muzzle:Vector3):
 for into in used: used[into]=0
 var on:bool=look>0 and b.hero==0 and b.boost>0 and b.result==""
 var since:float=b.OVERDRIVE_TIME-b.boost
 var her:Vector3=s.hero.position
 hero_x=her.x
 if on:
  match look:
   1: strikes(b,s,her,muzzle,since)
   2: aura(b,s,her,since)
   3: chain(b,s,her,muzzle,since)
 # What it burned into the road stays for a moment.
 while not marks.is_empty() and (b.time-marks[0][1]>1.3 or b.time<marks[0][1]): marks.pop_front()
 for m in marks:
  var age:float=(b.time-m[1])/1.3
  var wide:float=m[2]
  put(floor_marks,Basis(Vector3(wide,0,0),Vector3(0,0,-wide),Vector3.UP),m[0],Rect2(840,1208,256,256),Color(1,1,1,1-smoothstep(.55,1,age)))
  if age<.10: put(floor_marks,Basis(Vector3(wide*.9,0,0),Vector3(0,0,-wide*.9),Vector3.UP),m[0]+Vector3.UP*.01,Rect2(1104,1208,256,256))
 for into in used: into.visible_instance_count=used[into]

func stage_of(t:float)->int:
 for k in 4: if t<LIFE[k]: return k
 return -1

func dice(a:int,c:int,d:int)->float: return absf(float(hash([a,c,d])%10007))/10007.0

func strikes(b,s,her:Vector3,muzzle:Vector3,since:float):
 var first:=since<.7
 for slot in (9 if first else 6):
  var clock:=since+slot*.071
  var turn:=int(floorf(clock/EVERY))
  var t:=fposmod(clock,EVERY)
  var stage:=stage_of(t)
  if stage<0: continue
  # Out of her gun, her shoulders or her boots, down to the road beside her.
  var left:=-1.0 if (turn+slot)%2==0 else 1.0
  var angle:=lerpf(-.75,.85,dice(turn,slot,1))
  var far:=lerpf(1.3,2.5,dice(turn,slot,2))*(1.3 if first else 1.0)
  var key:=[turn,slot]
  # It holds on to the spot it struck, also when she runs on.
  if not struck.has(key):
   if struck.size()>40: struck.clear()
   struck[key]=Vector3(her.x+left*far*cos(angle),.05,her.z+far*sin(angle))
  var foot:Vector3=struck[key]
  var from:Vector3=muzzle+Vector3(0,0,.1) if slot==0 else her+UP*lerpf(.7,3.3,dice(turn,slot,3))+Vector3.RIGHT*signf(foot.x-her.x)*.28
  var front:=foot.z>her.z+.2
  arc(before if front else behind,from+LENS*(.25 if front else -.25),foot,stage,int(dice(turn,slot,4)*3.99),lerpf(.32,.62,dice(turn,slot,5)))
  if stage<3: s.lamps.extra.append([foot+Vector3.UP*.5,3.6,1.5*(1-t/EVERY),GOLD,1.0])
  if stage==1 and not key in marked:
   marked.append(key)
   if marked.size()>24: marked.pop_front()
   mark(foot,b.time,lerpf(1.3,1.9,dice(turn,slot,6)))

var marked:=[]

func aura(b,s,her:Vector3,since:float):
 # It shoots up out of the road, overshoots, and burns until the last moment.
 var rise:=1-exp(-since*9)*cos(since*16)
 rise*=smoothstep(0,.35,b.boost)
 if rise<.03: return
 var beat:float=pow(1-fposmod(since*2.5,1.0),2.4)
 var tall:=6.7*rise*(1+.05*beat)
 var wide:=6.5*lerpf(1.25,1.0,clampf(rise,0,1))*(1+.03*beat)
 var n:=posmod(int(since*12),12)
 var cut:=Rect2(n%4*400,n/4*400,400,400)
 # Its ring lies around her boots: the back of it behind her, the front before her.
 const RING:=.905
 var foot:=her+LENS*-.35
 put(behind,Basis(Vector3(wide,0,0),UP*tall*RING,LENS),foot+UP*tall*RING*.5,Rect2(cut.position,Vector2(400,400*RING)))
 var low:=tall*(1-RING)
 put(before,Basis(Vector3(wide,0,0),UP*low,LENS),her+LENS*.45-UP*low*.5,Rect2(cut.position+Vector2(0,400*RING),Vector2(400,400*(1-RING))))
 s.lamps.extra.append([her+Vector3.UP*1.6+Vector3.BACK*.8,5.5,(.75+.35*beat)*minf(1,rise),GOLD,.8])

func chain(b,s,her:Vector3,muzzle:Vector3,since:float):
 var many:int=mini(b.recruits,s.ALLIES_SHOWN)
 for side in 2:
  for slot in 2:
   var clock:=since+slot*.21+side*.10
   var turn:=int(floorf(clock/EVERY))
   var t:=fposmod(clock,EVERY)
   # Three jumps, one a little after the other: her gun, a soldier, the next, the next.
   var at:=muzzle
   var last:=-1
   for jump in 3:
    var step:=stage_of(t-jump*.035) if t>=jump*.035 else -1
    var best:=-1
    var near:=1e9
    var skip:=int(dice(turn,slot*8+side,jump)*2.99)
    for i in many:
     if i%2!=side or i==last: continue
     var tip:Vector3=s.ally_muzzle_world(i)
     var away:=tip.distance_to(at)+absf(float(i/6-jump-slot))*1.2+float((i/2+skip)%3)*1.1
     if away<near:
      near=away
      best=i
    if best<0: break
    var to:Vector3=s.ally_muzzle_world(best)
    if to.distance_to(at)>9: break
    if step>=0:
     arc(before,at+LENS*.3,to+LENS*.3,step,int(dice(turn,slot+side*4,jump+9)*3.99),.34+.26*dice(turn,side,jump))
     if step<3: s.lamps.extra.append([to,2.6,.45*(1-t/EVERY),GOLD,.6])
    at=to
    last=best
