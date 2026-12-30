extends RefCounted

# Overdrive on Vega herself (queue 91). Drawn lightning that is really there: it
# leaves her, strikes the road beside her, lights it and leaves a mark. Stephen's
# pick, December 30: "1 Strikes the road", and "tone it down a little bit".
const LENS:=Vector3(0,.2419,.9703)
const UP:=Vector3(0,.9703,-.2419)
const SHEET:=1088.0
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
 paint.set_shader_parameter("sheet",preload("res://stage/surge.png"))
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
 put(into,Basis(side*scale,up*scale*bow,LENS),middle,Rect2(stage*208,kind*208,208,208),Color(1.0,.90,.62))

var hero_x:=0.0
func mark(at:Vector3,when:float,size:float):
 marks.append([Vector3(at.x,.05,at.z),when,size])
 if marks.size()>16: marks.pop_front()

func sync(b,s,muzzle:Vector3):
 for into in used: used[into]=0
 var on:bool=b.hero==0 and b.boost>0 and b.result==""
 var since:float=b.OVERDRIVE_TIME-b.boost
 var her:Vector3=s.hero.position
 hero_x=her.x
 if on: strikes(b,s,her,muzzle,since)
 else:
  struck.clear()
  marked.clear()
 # What it burned into the road stays for a moment.
 while not marks.is_empty() and (b.time-marks[0][1]>1.3 or b.time<marks[0][1]): marks.pop_front()
 for m in marks:
  var age:float=(b.time-m[1])/1.3
  var wide:float=m[2]
  put(floor_marks,Basis(Vector3(wide,0,0),Vector3(0,0,-wide),Vector3.UP),m[0],Rect2(0,832,256,256),Color(1,1,1,.7*(1-smoothstep(.45,1,age))))
  if age<.10: put(floor_marks,Basis(Vector3(wide*.9,0,0),Vector3(0,0,-wide*.9),Vector3.UP),m[0]+Vector3.UP*.01,Rect2(256,832,256,256))
 for into in used: into.visible_instance_count=used[into]

func stage_of(t:float)->int:
 for k in 4: if t<LIFE[k]: return k
 return -1

func dice(a:int,c:int,d:int)->float: return absf(float(hash([a,c,d])%10007))/10007.0

func strikes(b,s,her:Vector3,muzzle:Vector3,since:float):
 var first:=since<.7
 for slot in (5 if first else 3):
  var clock:=since+slot*.137
  var turn:=int(floorf(clock/EVERY))
  var t:=fposmod(clock,EVERY)
  var stage:=stage_of(t)
  if stage<0: continue
  # Out of her gun, her shoulders or her boots, down to the road beside her.
  var left:=-1.0 if (turn+slot)%2==0 else 1.0
  var angle:=lerpf(-.75,.85,dice(turn,slot,1))
  var far:=lerpf(1.2,2.1,dice(turn,slot,2))*(1.2 if first else 1.0)
  var key:=[turn,slot]
  # It holds on to the spot it struck, also when she runs on.
  if not struck.has(key):
   if struck.size()>40: struck.clear()
   struck[key]=Vector3(her.x+left*far*cos(angle),.05,her.z+far*sin(angle))
  var foot:Vector3=struck[key]
  var from:Vector3=muzzle+Vector3(0,0,.1) if slot==0 else her+UP*lerpf(.6,2.3,dice(turn,slot,3))+Vector3.RIGHT*signf(foot.x-her.x)*.28
  # It snaps when she has run away from it.
  if from.distance_to(foot)>3.9: continue
  var front:=foot.z>her.z+.2
  arc(before if front else behind,from+LENS*(.25 if front else -.25),foot,stage,int(dice(turn,slot,4)*3.99),lerpf(.28,.50,dice(turn,slot,5)))
  if stage<3: s.lamps.extra.append([foot+Vector3.UP*.5,3.0,.85*(1-t/EVERY),GOLD,1.0])
  if stage==1 and not key in marked:
   marked.append(key)
   if marked.size()>24: marked.pop_front()
   mark(foot,b.time,lerpf(.8,1.25,dice(turn,slot,6)))

var marked:=[]
