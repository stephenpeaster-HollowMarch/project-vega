extends Node
func _ready(): call_deferred("run")

func state(scene):
 var data:=[scene.active_row,scene.belt_rows.duplicate(),scene.supplies.visible]
 for mesh in [scene.goods,scene.beams,scene.gems,scene.mines,scene.belts[0],scene.belts[1]]:
  var n:int=mesh.visible_instance_count
  data.append(n)
  if n>0:
   var stride:int=mesh.buffer.size()/mesh.instance_count
   data.append(mesh.buffer.slice(0,n*stride))
 return data

func run():
 var game=preload("res://src/main.gd").new()
 add_child(game)
 game.menu.deploy.emit()
 game.set_process(false)
 game.set_physics_process(false)
 var scene=game.battlefield
 var b=game.b
 var belt=b.belt
 belt.most=b.cap()
 belt.mixed=true
 scene.show_goods=true
 for i in 320:
  var t:=i*.145
  belt.set_maxed(i%80>=55)
  belt.advance(t,300 if belt.maxed else 64)
  if i%7==0:
   var item=belt.tracks[0][i%10]
   item.hp=0
   item.broken_at=t
  var drain:=1.8 if i%23==0 else 0.0
  scene.old_scroll_supplies(t,drain,belt)
  var before=state(scene)
  scene.scroll_supplies(t,drain,belt)
  if before!=state(scene):
   print("CPU FAIL buffer ",i)
   return
 print("CPU matched 320 belt states")
 # Time moving rows in batches as a second check against noisy frame samples.
 for sample in 20:
  for baseline in [sample%2==0,sample%2!=0]:
   var start:=Time.get_ticks_usec()
   for j in 48:
    var t:=50.0+(sample*48+j)/60.0
    if baseline: scene.old_scroll_supplies(t,0,belt)
    else: scene.scroll_supplies(t,0,belt)
   print("CPU batch ",baseline," ",(Time.get_ticks_usec()-start)/48.0)
 for count in [64,300]:
  b.recruits=count
  belt.set_maxed(count==300)
  for i in 30: game.formation.follow(270,count)
  for i in 72:
   b.time=50.0+floori(i/2.0)*.05
   belt.advance(b.time,count)
   game.x=[76.0,270.0,464.0][floori(i/12.0)%3]
   scene.baseline=i%4 in [0,3]
   game.panels_us=-1
   game.queue_redraw()
   await RenderingServer.frame_post_draw
   if game.panels_us<0:
    print("CPU FAIL panel")
    return
   if i>=12: print("CPU ",JSON.stringify([count,scene.baseline,scene.belt_us,game.panels_us]))
 print("CPU DONE")
