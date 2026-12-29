extends Node

func _ready(): call_deferred("run")

func run():
 var game=preload("res://src/main.gd").new()
 add_child(game)
 game.menu.deploy.emit()
 game.set_process(false)
 game.set_physics_process(false)
 var scene=game.battlefield
 var b=game.b
 var formation=game.formation
 scene.brace_squad(b,0.0)
 for frame in 480:
  var t:=frame/60.0
  b.recruits=[1,6,15,23,24,300,0,13][frame%8]
  var x:=270.0+194.0*sin(t*3)
  formation.follow(x,b.recruits)
  scene.hero.position.x=(x-270)*scene.STRAFE
  scene.siege.covers.clear()
  scene.danger.covers.clear()
  scene.shoved.fill(Vector3.ZERO)
  scene.hurry.fill(0.0)
  if frame%3==0: scene.siege.covers.append([Vector3(2,0,15),Vector2(7,4),false,.8])
  if frame%5==0: scene.danger.covers.append([Vector3(-2,0,15),Vector2(4,7),true,1.0])
  if frame%4==1:
   scene.shoved[0]=Vector3(.15,.7,1.4)
   scene.hurry[0]=1
  if frame%9==0: scene.fallen[1]=t+.5
  var initial=scene.fallen.duplicate()
  scene.ref_sync(b,formation,t)
  var expected=scene.buffers[1].duplicate()
  var dead=scene.fallen.duplicate()
  scene.fallen=initial
  scene.sync_allies(b,formation,t)
  if expected!=scene.buffers[1] or dead!=scene.fallen or scene.allies.visible_instance_count!=mini(b.recruits,24):
   print("CPU FAIL buffer ",frame)
   return
  for i in scene.ALLIES_SHOWN:
   if scene.ref_place(i)!=scene.ally_place(i):
    print("CPU FAIL position ",frame)
    return
 scene.fallen.clear()
 scene.siege.covers.clear()
 scene.danger.covers.clear()
 b.recruits=300
 formation.follow(270,300)
 for marked in [false,true]:
  if marked: scene.danger.covers.append([Vector3(0,0,16),Vector2(6,6),true,.75])
  var samples:=[[],[]]
  for batch in 22:
   for version in [batch%2,1-batch%2]:
    var start:=Time.get_ticks_usec()
    if version==0:
     for i in 96: scene.ref_sync(b,formation,i/60.0)
    else:
     for i in 96: scene.sync_allies(b,formation,i/60.0)
    if batch>=2: samples[version].append((Time.get_ticks_usec()-start)/96.0)
  for series in samples: series.sort()
  print("CPU marked=",marked," median us ",(samples[0][9]+samples[0][10])*.5," -> ",(samples[1][9]+samples[1][10])*.5)
 game.free()
 await get_tree().create_timer(.6).timeout
 print("CPU DONE")
 get_tree().quit()
