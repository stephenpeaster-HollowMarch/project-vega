extends Node2D

const SHEET=preload("res://stage/allies_hit.png")
var reactions=preload("res://src/reactions.gd").new()
var fx=preload("res://src/knock.gd").new()
var battlefield:Dictionary
var mode:=-1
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
 match mode:
  0: fx.draw_control(self,age,SHEET)
  1: fx.draw_bodies(self,age,SHEET)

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
  var points:=PackedVector3Array()
  for body in fx.bodies:
   for step in 16:
    var point:Vector3=body.place+Vector3.UP*(2.0+3.0*sin(PI*step/15.0))
    if siege.glow_at(point)!=siege.glow_control(point):
     print("CPU FAIL light ",count," ",point)
     return
    points.append(point)
  var samples:=[[],[]]
  for block in range(-4,24):
   for pass_id in 2:
    var variant:=(block+pass_id)&1
    var query:Callable=siege.glow_control if variant==0 else siege.glow_at
    var start:=Time.get_ticks_usec()
    for point in points: query.call(point)
    var duration:=Time.get_ticks_usec()-start
    if block>=0: samples[variant].append(duration)
   await get_tree().process_frame
  print("CPU samples ",count," ",JSON.stringify(samples))
 print("CPU DONE")
