extends RefCounted

# The weapon canister that a big robot leaves. It is a thing on the road, not a
# picture over the game: whoever stands nearer to us covers it, she too
# (Stephen, December 30: never a power-up over her).
const WIDE:=1.86 # metres, the whole picture of the canister
const LEAP:=.18 # into her hands
const NEARS:=.45 # so long before it lands its shadow shows on the road
const HIGH:=1.02
const SHEET:=preload("res://assets/arcade/cores.png")
# AMONG THE SOLDIERS, NOT OVER THEM (Stephen, 198, January 1: "I do not like how the power up appears over the troops. Maybe they could just be
# kind of see through. Also, it should have a directional shadow."). 0: as before. 1: the soldiers step aside before it lands and close ranks when
# it is gone, so it stands free on the road; whoever is behind it is hidden by it. 2: the canister itself is see-through. Both with a true shadow.
# (Soldiers turning see-through in front of it was tried first: three ranks of ghosts, and the canister pale behind them.)
static var among:=4
# 3: whoever stands in front of it is see-through from head to foot, three ranks of ghosts. 4, his pick of January 1, 9:33 PM ("I want see-through soldiers
# after all"): exactly those whom the player would see IN FRONT of it turn see-through as whole soldiers, as they do in front of her (`before`), and a
# little more where it stands itself. A window cut into them left soldiers without heads (a reviewer, January 1).
var clears:=Vector4.ZERO # its middle in the world, and how clear the spot is where it stands: it opens in the last tenth of a second, under the canister, so nobody sees a hole
var turned:=0.0 # how far the soldiers in front of it have turned see-through: they begin a moment before it lands
const HELMET:=.74 # of a soldier's whole picture, so high above his boots is the top of his helmet
var tall:=1.0 # metres of that picture, bridge.gd says it
# 1 as he is, .40 when he stands right in front of it, seen from where the player looks.
func before(pos:Vector3,eye:Vector3)->float:
 if among!=4 or turned<=.01 or pos.z<clears.z+.05: return 1.0
 var k:=(clears.z-eye.z)/minf(pos.z-eye.z,-.1)
 var side:=absf(eye.x+(pos.x-eye.x)*k-clears.x)
 var helmet:=eye.y+(pos.y+HELMET*tall-eye.y)*k-clears.y
 return lerpf(1,.40,turned*(1-smoothstep(.95,1.35,side))*smoothstep(-.98,-.72,helmet))
const SUN:=Vector3(.42,0,.53) # a shadow reaches this far for every metre of height, as the soldiers' do
var parts:=[]
var solid:=ShaderMaterial.new()
var over:Material

# It stands on the road: its foot where its shadow begins. Before, it hung a hand's width above it.
func high()->float: return .84 if among==4 else HIGH

func _init(parent:Node3D):
 for i in 4:
  var node:=MeshInstance3D.new()
  if i!=2:
   var card:=QuadMesh.new()
   card.size=Vector2.ONE
   node.mesh=card
  else:
   var sheet:=PlaneMesh.new()
   sheet.size=Vector2.ONE
   node.mesh=sheet
  var paint:=ShaderMaterial.new()
  paint.shader=preload("res://stage/pod.gdshader")
  paint.set_shader_parameter("part",i)
  if i==0 or i==3: paint.set_shader_parameter("sheet",SHEET)
  paint.render_priority=[5,4,1,1][i]
  node.material_override=paint
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.hide()
  parent.add_child(node)
  parts.append(node)
 over=parts[0].material_override
 solid.shader=preload("res://stage/pod_solid.gdshader")
 solid.set_shader_parameter("sheet",SHEET)
 solid.render_priority=1 # before the soldiers, and it leaves its depth behind: they stand before or behind it

var stands_at:=Vector3.INF # where it stands on the road, for the soldiers who make room
var opened:=0.0 # seconds since they began to step aside, counted back down when it is gone
const WARN:=.80 # so long before it lands they begin
const STEP:=.58 # and each of them needs this long
const ROOM:=1.60 # metres that stay free beside it
const INNER:=1.45 # whoever stands nearer to her than this from it stays where he is
const WIDE_OUT:=4.3
var seen_at:=-1.0
# How far along they are: 0 nobody, above it somebody moves or stands aside.
func room(b)->float:
 var t:float=b.time
 var dt:=clampf(t-seen_at,0,.1)
 seen_at=t
 if among!=1: return 0.0
 var c=b.cores
 var wanted:bool=b.drops and b.result=="" and c.lying and t>=c.dropped_at+c.FLY-WARN
 opened=clampf(opened+(dt if wanted else -dt),0,STEP+.3)
 return opened
# One soldier: how far he steps to the side, and whether his legs walk.
func aside(at:Vector3,her:float,nerve:float)->Vector2:
 if place==Vector3.INF or at.z<place.z-.9: return Vector2.ZERO
 var dx:float=at.x-place.x
 # All of them away from her: between her and the canister there is no room for a man, beside her they would only turn see-through.
 var side:=signf(place.x-her) if place.x!=her else 1.0
 var from:=dx*side
 if from<-INNER or from>=WIDE_OUT: return Vector2.ZERO
 # The ranks beside it close up, those far out hardly move.
 var far:=ROOM+(from+INNER)*(WIDE_OUT-ROOM)/(WIDE_OUT+INNER)-from
 var way:=clampf((opened-.22*nerve)/STEP,0,1)
 var u:=lerpf(way,smoothstep(0,1,way),.45) # he walks off and arrives at a walk, he does not creep the last hand's width
 return Vector2(side*far*u,1.0 if u>.001 and u<.999 else 0.0)
var place:=Vector3.INF
func sync(b,stage,hand:Vector3):
 var c=b.cores
 var now:float=b.time
 var rest:float=now-c.dropped_at-c.FLY
 var lies:bool=c.lying and rest>=0
 var leap:float=(now-c.armed_at)/LEAP if c.armed_at>0 and c.arm>=0 else 9.0
 var gone:float=(now-c.lost_at)/.5
 var jumps:bool=not c.lying and leap<1
 var fades:bool=not c.lying and not jumps and gone>=0 and gone<1
 for node in parts: node.visible=b.drops and b.result=="" and (lies or jumps or fades)
 # It comes through the world all the way, no picture over the game that drops behind the soldiers in its last moment (a reviewer, January 1).
 var falls:bool=among==4 and b.drops and b.result=="" and c.lying and rest<0
 if falls: parts[0].show()
 var comes:bool=among>0 and b.drops and b.result=="" and c.lying and rest<0 and rest>-NEARS # still in the air, its shadow runs ahead of it
 parts[3].visible=(parts[3].visible or comes) and among>0
 parts[0].material_override=solid if among in [1,3] and lies or among==4 else over
 clears=Vector4(stage.actor_world(c.at.x,c.at.y).x,high(),stage.actor_world(c.at.x,c.at.y).z,smoothstep(-.12,.01,rest)) if among==4 and b.drops and c.lying and rest>-.30 else Vector4(clears.x,clears.y,clears.z,maxf(0,clears.w-.34))
 turned=smoothstep(-.30,-.02,rest) if among==4 and b.drops and c.lying else maxf(0,turned-.34)
 if stage.support: stage.support.set_shader_parameter("clear_at",clears)
 stands_at=Vector3.INF
 if b.drops and c.lying: place=stage.actor_world(c.at.x,c.at.y)
 if among>0 and b.drops and b.result=="" and c.lying and rest<0:
  # Where it will land: the ring lies on the road, and whoever still stands there stands on it.
  var far:=clampf(1+rest/c.FLY,0,1)
  var ground:Vector3=stage.actor_world(c.at.x,c.at.y)
  parts[2].show()
  var mark:ShaderMaterial=parts[2].material_override
  mark.set_shader_parameter("clock",now)
  mark.set_shader_parameter("tint",stage.lamps.CORES[c.kind])
  mark.set_shader_parameter("blob",0.0)
  mark.set_shader_parameter("land",0.0)
  mark.set_shader_parameter("shown",.55*far)
  parts[2].transform=Transform3D(Basis.IDENTITY.scaled(Vector3(WIDE*2.1*lerpf(.3,1,far),1,WIDE*2.1*lerpf(.3,1,far))),ground+Vector3.UP*.045)
 if comes:
  # High up it is thin and far to the side, where it lands it closes in under it.
  var near:=1+rest/NEARS
  cast(stage.actor_world(c.at.x,c.at.y),high()+6.0*-rest,1.0,near*near,c,2.2*(c.FLY+rest))
 if not parts[0].visible: return
 var lens:=Basis(Vector3.RIGHT,-.2443461)
 if falls:
  solid.set_shader_parameter("kind",float(c.kind))
  solid.set_shader_parameter("turn",2.2*(now-c.dropped_at))
  solid.set_shader_parameter("shown",1.0)
  parts[0].transform=Transform3D(lens.scaled(Vector3.ONE*WIDE),flight(stage,c,1+rest/c.FLY))
  return
 var spot:Vector3=stage.actor_world(c.at.x,c.at.y)
 # It blinks before it goes.
 var shown:float=1.0 if not lies or c.fading(now)>=1 or c.blink(now)%2==0 else .16
 var size:=1.0
 var at:Vector3=spot+Vector3.UP*(high()+(.03 if among==4 else .09)*sin(now*2.6))
 # It sinks in a little as it arrives and springs back.
 if among==4 and lies: at.y+=.30*absf(sin(rest*10.0))*exp(-rest*7.5) # it stands on the road, so it cannot sink in: it hops once and lies still
 elif among>0 and lies: at.y-=.55*sin(rest*13.0)*exp(-rest*6.0)
 if jumps:
  at=at.lerp(hand,leap*leap)+Vector3.UP*1.3*sin(leap*PI)
  # Into her hands, and those are before her, away from us: it goes past her side and behind her back.
  if among==4: at.z=lerpf(spot.z,hand.z-.9,smoothstep(0,.45,leap))
  size=1-.4*leap
 elif fades:
  size=(1-gone)*(1-gone)
  shown=1-gone
 if lies: stands_at=spot
 for i in 4:
  var paint:ShaderMaterial=parts[i].material_override
  paint.set_shader_parameter("clock",now)
  paint.set_shader_parameter("kind",float(c.kind))
  paint.set_shader_parameter("tint",stage.lamps.CORES[c.kind])
  # It goes on turning from where it was in the air, no picture is skipped.
  paint.set_shader_parameter("turn",now*(.42 if lies else 2.4) if among==0 else 2.2*c.FLY+.42*((c.armed_at if jumps else now)-c.dropped_at-c.FLY)+(2.4*(now-c.armed_at) if jumps else 0.0))
  paint.set_shader_parameter("shown",shown*(1-leap if jumps and i>=2 else 1.0)*(.58 if among==2 and i==0 and lies else 1.0)*(smoothstep(0,.22,rest) if among>0 and lies and i==1 else lerpf(.55,1,smoothstep(0,.22,rest)) if among>0 and lies and i==2 else 1.0))
  paint.set_shader_parameter("blob",0.0 if among>0 else 1.0)
  paint.set_shader_parameter("land",maxf(0,1-rest/.3) if lies else 0.0)
 parts[0].transform=Transform3D(lens.scaled(Vector3.ONE*WIDE*size),at)
 parts[1].transform=Transform3D(lens.scaled(Vector3.ONE*WIDE*1.9*size),at-Vector3.BACK*.12)
 parts[2].transform=Transform3D(Basis.IDENTITY.scaled(Vector3(WIDE*2.1,1,WIDE*2.1)),spot+Vector3.UP*.045)
 cast(spot,at.y-spot.y,size,-1.0,c,0.0,at)

# Thrown out of the falling robot in a high bow, to the place where it will stand. `part` from 0 to 1.
func flight(stage,c,part:float)->Vector3:
 var t:=clampf(part,0,1)
 var go:=t*t*.55+t*.45
 return stage.foe_world(c.from.x,c.from.y).lerp(stage.actor_world(c.at.x,c.at.y),go)+Vector3.UP*(lerpf(3.0,high(),go)+5.2*4*t*(1-t)*.6)

# The sun lays its own drawing along the road, further away the higher it floats.
func cast(spot:Vector3,high:float,size:float,strong:float,c,turn:float,at:=Vector3.INF):
 if strong>=0:
  var paint:ShaderMaterial=parts[3].material_override
  paint.set_shader_parameter("shown",strong)
  paint.set_shader_parameter("kind",float(c.kind))
  paint.set_shader_parameter("turn",turn)
 var under:=spot if at==Vector3.INF else Vector3(at.x,spot.y,at.z)
 parts[3].transform=Transform3D(Basis(Vector3.RIGHT*WIDE*size,SUN*WIDE*size,Vector3.UP),under+Vector3.UP*.035+SUN*high)
