extends Node2D

const SHEET=preload("res://stage/allies_hit.png")
var reactions=preload("res://src/reactions.gd").new()
var fx=preload("res://src/knock.gd").new()
var battlefield:Dictionary
var mode:=-1
var elapsed:=0
var age:=0.0

func _ready():
 var world:=Node3D.new()
 add_child(world)
 battlefield={"siege":preload("res://stage/siege.gd").new(world)}
 for i in 26:
  var spot:=[i,Vector2(64+67*(i%7),550+80*(i/7)),80.0+i]
  var body=fx.launch(spot,Vector2(270,640),0.0,i,true)
  body.place=Vector3(i%7-3,0,i/7)
  fx.bodies.append(body)
 run.call_deferred()

func _draw():
 var start:=Time.get_ticks_usec()
 match mode:
  0: fx.draw_control(self,age,SHEET)
  1: fx.draw_bodies(self,age,SHEET)
  2: fx.no_dust(self,age,SHEET)
  3: fx.no_light(self,age,SHEET)
 elapsed=Time.get_ticks_usec()-start

func run():
 var siege=battlefield.siege
 for count in [0,2,8]:
  siege.fires.clear()
  for i in count: siege.shine(Vector3(i-4,6,-2),Vector3(4-i,0,5),6,.6)
  var prior:=PackedByteArray()
  for t in [.01,.08,.18,.58,.85,1.05,1.28,1.65]:
   age=t
   fx.hold=int(t<.05)
   var old:=PackedByteArray()
   for version in 2:
    mode=version
    queue_redraw()
    await RenderingServer.frame_post_draw
    var img:=get_viewport().get_texture().get_image()
    if img.is_empty() or img.get_used_rect().size.x==0 or img.get_data().is_empty() or (version==1 and old!=img.get_data()):
     print("CPU FAIL pixels ",t," ",count)
     return
    old=img.get_data()
   if old==prior:
    print("CPU FAIL unchanged pose ",t)
    return
   prior=old
  if count==0: continue
  age=.18
  var samples:=[[],[],[],[]]
  # Every version occupies each position equally. Balance the previous
  # frame's command load as well by using all 24 permutations.
  for block in range(-4,24):
   var order:=[0,1,2,3]
   var index:=maxi(0,block)
   while not order.is_empty():
    var pick:=index%order.size()
    index=index/order.size()
    mode=order.pop_at(pick)
    queue_redraw()
    await RenderingServer.frame_post_draw
    if block>=0: samples[mode].append(elapsed)
  print("CPU samples ",count," ",JSON.stringify(samples))
 print("CPU DONE")
