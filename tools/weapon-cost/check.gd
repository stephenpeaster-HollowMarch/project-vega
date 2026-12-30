extends Node2D
@export var save_records:=false
const Game=preload("res://src/main.gd")
const Battle=preload("res://src/battle.gd")
const CASES:=["plain","fire","lightning","rockets"]
var reactions=preload("res://src/reactions.gd").new()
var arms=preload("res://src/arms.gd").new()
var s
var b=Battle.new(0,true)
var formation=Game.Formation.new()
var draw_us:=-1

func _draw():
 var start:=Time.get_ticks_usec()
 arms.draw(self,b,s,270,s.BLASTS)
 draw_us=Time.get_ticks_usec()-start

func prepare(kind:int):
 var c=b.cores
 c.arm=kind
 c.armed_at=b.time-2 if kind>=0 else -100
 c.hit_at=b.time-.06
 c.hits.clear()
 c.flying.clear()
 if kind==c.ROCKETS:
  b.time-=.38
  c.launch(b)
  b.time=8
 elif kind>=0:
  for i in 10: c.hits.append(Vector2(Battle.enemy_x(i,true),b.threats[i]))
 s.sync(b,270,formation)

func _ready():
 s=load("res://stage/bridge.gd").new()
 add_child(s)
 b.hazards=true
 b.fierce=true
 b.drops=true
 for i in 2: b.advance_stage()
 b.cleared_at=-60
 b.stage_from=0
 b.time=8
 b.recruits=300
 b.powers.offers.clear()
 for i in 2048: b.threats.append(490.0-370.0*i/2048)
 b.foes.enlist(0,7,4000)
 b.foes.enlist(1,7,4000)
 b.foes.active[0].y=390
 b.foes.active[1].y=475
 b.obstacle.begin(2,b.time-3.5,2)
 for i in 120: formation.follow(270,b.recruits)
 prepare(-1)
 var counts:=[b.stage,s.swarm.visible_instance_count,s.allies.visible_instance_count,
  s.troops.batch.visible_instance_count,s.goods.visible_instance_count,s.barrier.root.visible]
 print("CPU fixture ",JSON.stringify(counts))
 if counts!=[2,2048,24,2,20,true]:
  print("CPU FAIL fixture")
  return
 if DisplayServer.get_name()=="headless":
  get_tree().quit()
  return
 var pixels:={}
 for block in range(-2,16):
  var times:={}
  for step in 4:
   var index:=posmod(block/2+(step if block%2==0 else 3-step),4)
   var key:String=CASES[index]
   draw_us=-1
   var start:=Time.get_ticks_usec()
   prepare(index-1)
   var sync_us:=Time.get_ticks_usec()-start
   queue_redraw()
   await RenderingServer.frame_post_draw
   var image:=get_viewport().get_texture().get_image()
   var total:=Time.get_ticks_usec()-start
   if image.is_empty() or draw_us<0:
    print("CPU FAIL draw")
    return
   if block==-1: pixels[key]=hash(image.get_data())
   times[key]=[sync_us,draw_us,total,s.siege.tints.size()]
  if block>=0: print("CPU block ",JSON.stringify(times))
 print("CPU pixels ",JSON.stringify(pixels))
 print("CPU DONE")
