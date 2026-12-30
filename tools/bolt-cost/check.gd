extends Node2D
@export var save_records:=false
const Game=preload("res://src/main.gd")
const Battle=preload("res://src/battle.gd")
const CASES:=["stock","single","grouped"]
var reactions=preload("res://src/reactions.gd").new()
var stock=preload("res://src/arms.gd").new()
var s
var b=Battle.new(0,true)
var formation=Game.Formation.new()
var batch=preload("res://src/bolt_variant.gd").new()
var mode:=0
var draw_us:=-1

func _draw():
 batch.grouped=mode==2
 batch.submissions=0
 var arms=stock if mode==0 else batch
 var start:=Time.get_ticks_usec()
 arms.draw(self,b,s,270,s.BLASTS)
 if mode!=0: batch.flush(self)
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
 for block in range(-3,18):
  var times:={}
  var frames:={}
  for step in 3:
   mode=posmod(block/2+(step if block%2==0 else 2-step),3)
   var key:String=CASES[mode]
   draw_us=-1
   var start:=Time.get_ticks_usec()
   prepare(b.cores.BOLT)
   var sync_us:=Time.get_ticks_usec()-start
   queue_redraw()
   await RenderingServer.frame_post_draw
   var image:=get_viewport().get_texture().get_image()
   var total:=Time.get_ticks_usec()-start
   if image.is_empty() or draw_us<0 or (mode==1 and batch.submissions!=1) or (mode==2 and batch.submissions!=10):
    print("CPU FAIL draw ",key," ",batch.submissions)
    return
   frames[key]=image.get_data()
   times[key]=[sync_us,draw_us,total,batch.submissions]
  if block>=0:
   print("CPU block ",JSON.stringify(times)," match ",frames.stock==frames.single," ",frames.stock==frames.grouped)
 print("CPU DONE")
