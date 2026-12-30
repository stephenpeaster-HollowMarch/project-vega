extends Node2D
@export var save_records:=false
const Game=preload("res://src/main.gd")
const Battle=preload("res://src/battle.gd")
var b=Battle.new(0,true)
var formation=Game.Formation.new()
var s
var arms=preload("res://src/arms.gd").new()
var reactions=preload("res://src/reactions.gd").new()

func _draw():
 if s: arms.draw(self,b,s,270,s.BLASTS)

func memory()->Array:
 return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
  RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)]

func _ready():
 var queen:bool=JavaScriptBridge.get_interface("window").splitLoads
 print("CPU monitor")
 for i in 15: await RenderingServer.frame_post_draw
 var initial:=memory()
 s=load("res://stage/bridge.gd").new()
 add_child(s)
 b.stage=1 if queen else 2
 b.fierce=true
 b.boss_at=200
 b.boss=5000
 b.boss_y=Battle.LINE
 b.time=220
 b.recruits=300
 b.stand_x=270
 b.choose_gap()
 b.strike_time=Battle.QUEEN_STRIKE_TIME if queen else Battle.THRESHER_STRIKE_TIME
 b.dive_lane=1
 b.cores.arm=b.cores.BOLT
 b.cores.armed_at=b.time-2
 for i in 120: formation.follow(270,b.recruits)
 s.follow(270,1)
 var peak:=[0,0]
 var lights:=0
 var effects:=0
 for i in 24:
  b.time=220+i*.04
  b.strike_left=1.0-i*.04
  if queen and i>=10: b.last_strike=220.4
  b.cores.hit_at=b.time-.06
  if i==8:
   for k in 4: s.siege.burst(s.actor_world(180+k*60,500),b.time+.05*k,5)
  s.sync(b,270,formation)
  queue_redraw()
  await RenderingServer.frame_post_draw
  if s.allies.visible_instance_count!=24 or s.queen.body.visible!=queen or s.thresher.root.visible==queen:
   print("CPU FAIL actors")
   return
  if i==23 and not queen and not s.thresher.drum_node.visible:
   print("CPU FAIL drum")
   return
  var sample:=memory()
  for j in 2: peak[j]=maxi(peak[j],sample[j])
  lights=maxi(lights,s.siege.tints.size())
  effects=maxi(effects,s.siege.used)
 if effects==0 or lights==0 or peak[0]<=0:
  print("CPU FAIL effects or counters ",effects," ",lights," ",peak)
  return
 print("CPU boss ",JSON.stringify([b.stage,initial,peak,memory(),lights,effects]))
 print("CPU DONE")
