extends RefCounted

# The weak spots on the Dreadnought while time stands almost still (queue 89).
# Golden frames around the places to tap, a bright ring that closes and shows
# how long is left, the crack that stays, the burst of the hit. And the blue
# splashes where the squad's rounds break on his shield.
const Battle=preload("res://src/battle.gd")
const LENS:=Vector3(0,.2419,.9703)
const UP:=Vector3(0,.9703,-.2419)
const MOST:=48
# On the picture he was filmed from, 1024 wide. His soles are at 512, 948, and
# he is 846.7 of it tall.
const PLACE:={Battle.Spot.SHOULDER:Vector2(292,236),Battle.Spot.KNEE:Vector2(328,658),Battle.Spot.HEAD:Vector2(512,232),Battle.Spot.STUMP:Vector2(196,420),
 Battle.Spot.FAR_SHOULDER:Vector2(738,238),Battle.Spot.FOOT:Vector2(262,880),Battle.Spot.FAR_FOOT:Vector2(772,880),Battle.Spot.CORE:Vector2(626,520)}
# On the glass, never past its rim: where, how large, how turned, from which round.
const GLASS:=[[Vector2(560,440),1.02,.4,1],[Vector2(618,742),.76,2.3,2],[Vector2(650,335),.50,1.2,2],[Vector2(505,585),.50,4.0,2]]
const SIZE:=.165 # of his height, half as wide as the frame
var batch:=MultiMesh.new()
var used:=0
var splashes:=[]
var shot:=-1
var dice:=RandomNumberGenerator.new()

func _init(parent:Node3D):
 var quad:=QuadMesh.new()
 quad.size=Vector2(2,2)
 var paint:=ShaderMaterial.new()
 paint.shader=preload("res://stage/spots.gdshader")
 paint.set_shader_parameter("sheet",preload("res://assets/duel/marks.png"))
 paint.render_priority=6
 quad.material=paint
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_custom_data=true
 batch.use_colors=true
 batch.mesh=quad
 batch.instance_count=MOST
 batch.visible_instance_count=0
 var node:=MultiMeshInstance3D.new()
 node.multimesh=batch
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.custom_aabb=AABB(Vector3(-60,-5,-260),Vector3(120,60,300))
 parent.add_child(node)

static func on_him(at:Vector3,tall:float,pixel:Vector2)->Vector3:
 return at+Vector3.RIGHT*((pixel.x-512)/846.7*tall)+UP*((948-pixel.y)/846.7*tall)+LENS*.5

func put(cell:int,at:Vector3,size:float,turn:float,alpha:float,cold:=0.0,red:=0.0):
 if used>=MOST or alpha<=.004: return
 var right:=Vector3.RIGHT.rotated(LENS,turn)
 batch.set_instance_transform(used,Transform3D(Basis(right*size,LENS.cross(right)*size,LENS*size),at))
 batch.set_instance_custom_data(used,Color(cell,cold,red,0))
 batch.set_instance_color(used,Color(1,1,1,alpha))
 used+=1

func pop(age:float,long:float)->float: return 1-pow(1-clampf(age/long,0,1),3)

# at: his feet, tall: his height, guard: his film shows him behind the shield.
func sync(b:Battle,at:Vector3,tall:float,guard:bool,lamps):
 used=0
 var unit:=SIZE*tall
 if guard:
  for spot in b.broken_spots:
   if spot==Battle.Spot.CORE: continue
   var fresh:float=b.sights-b.spot_hit if b.aiming() and not b.duels and spot==b.last_spot else 9.0
   put(2,on_him(at,tall,PLACE[spot]),unit*.86*lerpf(.4,1,pop(fresh,.12)),spot*1.7,1)
  # The glass cracks a step further with every round.
  for one in GLASS:
   if b.bout_round>=one[3]: put(2,on_him(at,tall,one[0]),unit*one[1],one[2],.94,1)
 # Their rounds break on the shield.
 if b.shot_number!=shot:
  shot=b.shot_number
  if guard and b.warding() and b.flash>0:
   dice.seed=shot
   for k in 2:
    splashes.append([b.time,Vector2(dice.randf_range(430,705),dice.randf_range(330,850)),dice.randf_range(0,TAU),dice.randf_range(.36,.6)])
 for s in splashes.duplicate():
  var age:float=b.time-s[0]
  if age>.22 or age<0 or not guard: splashes.erase(s)
  else: put(3,on_him(at,tall,s[1]),unit*s[3]*lerpf(.45,1,pop(age,.10)),s[2],1 if age<.15 else .5,1)
 if not splashes.is_empty(): lamps.extra.append([on_him(at,tall,Vector2(570,560))+LENS,6.0,.55,Color(.35,.8,1),1.0])
 if b.aiming() and not b.duels: aim(b,at,tall,unit,lamps)
 batch.visible_instance_count=used

func aim(b:Battle,at:Vector3,tall:float,unit:float,lamps):
 var now:float=b.sights
 # The hit: a flash on the armour, then it is cracked.
 var hit:float=now-b.spot_hit
 if b.last_spot>=0 and hit>=0 and hit<.34:
  var place:=on_him(at,tall,PLACE[b.last_spot])
  var cold:=1.0 if b.last_spot==Battle.Spot.CORE else 0.0
  put(3,place+LENS*.2,unit*(1.5+.9*cold)*lerpf(.35,1,pop(hit,.09)),b.last_spot*2.1+.3,1-smoothstep(.20,.34,hit),cold)
  put(0,place+LENS*.25,unit*(1+1.3*pop(hit,.3)),hit*2,1-smoothstep(.05,.24,hit))
  lamps.extra.append([place+LENS*2,8.0,1.6*(1-hit/.34),Color(1,.8,.4) if cold==0 else Color(.4,.85,1),1.0])
 var spot:int=b.open_spot()
 var late:=0.0
 if spot<0 and b.spot_missed>=0:
  spot=b.spots()[b.cracks]
  late=now-b.spot_missed
  if late>.5: return
 if spot<0: return
 var age:float=now-b.spot_from
 var here:=on_him(at,tall,PLACE[spot])
 var red:=1.0 if b.spot_missed>=0 else 0.0
 var gone:=1-smoothstep(.25,.5,late)
 var beat:=1+.05*sin(now*11)
 var wide:=unit*beat*lerpf(2.2,1,pop(age,.18))
 put(0,here,wide,sin(now*2.2)*.25,smoothstep(0,.08,age)*gone,0,red)
 # It closes onto the frame: gone means too late.
 put(1,here+LENS*.05,unit*lerpf(.80,2.0,b.spot_left()),0,smoothstep(0,.12,age)*gone,0,red)
 lamps.extra.append([here+LENS*1.6,5.0,.7,Color(1,.78,.32) if red==0 else Color(1,.2,.1),1.0])
