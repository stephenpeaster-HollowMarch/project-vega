extends Node
# Disposable benchmark scene. Reuse the same simulation and bridge in every pass.
func _ready(): call_deferred("run")

func run():
 var page=JavaScriptBridge.get_interface("window")
 var game=preload("res://src/main.gd").new()
 add_child(game)
 game.menu.deploy.emit()
 game.set_process(false)
 game.set_physics_process(false)
 var b=game.b
 var scene=game.battlefield
 b.threats.clear()
 b.head=0
 b.recruits=256
 for i in 1000: b.threats.append(695.0-i*.575)
 for i in 30: game.formation.follow(270,256)
 var sim=preload("res://src/battle.gd").new(0,true)
 sim.set_assault(true)
 sim.threats.assign(b.threats)
 sim.recruits=256
 var start:=Time.get_ticks_usec()
 for i in 120: sim.tick(1.0/60)
 print("PROFILE simulation mean us ",(Time.get_ticks_usec()-start)/120.0)
 scene.sync(b,270,game.formation)
 var original=scene.march.get_shader_parameter("spans")
 var original_mesh=scene.swarm.mesh
 var tight=original.duplicate()
 var narrow=original.duplicate()
 var image=scene.RAIDER_SHEET.get_image()
 var width:int=image.get_width()/8
 for i in 8:
  var box=image.get_region(Rect2i(i*width,0,width,image.get_height())).get_used_rect()
  tight[i]=Vector2(maxi(0,box.position.x-4),mini(width,box.end.x+4))/float(width)
  narrow[i]=Vector2(maxi(0,box.position.x-8),mini(width,box.end.x+8))/float(width)
 var tighter=scene.soldier_quad(1.0-float(image.get_used_rect().position.y-4)/image.get_height())
 tighter.surface_set_material(0,scene.march)
 var reference:Image
 for mode in ["skip","discard","full","tight","narrow","hide_swarm","msaa4","narrow","tight","full"]:
  scene.march.set_shader_parameter("spans",tight if mode=="tight" else narrow if mode=="narrow" else original)
  scene.swarm.mesh=tighter if mode=="tight" else original_mesh
  page.profileMode=mode
  get_viewport().msaa_3d=Viewport.MSAA_4X if mode=="msaa4" else Viewport.MSAA_DISABLED
  var times:=[]
  for i in 11:
   b.time=10.0+i/60.0
   start=Time.get_ticks_usec()
   game.queue_redraw()
   await RenderingServer.frame_post_draw
   page.profileFence()
   if i>=4: times.append(Time.get_ticks_usec()-start)
  if mode=="full": reference=get_viewport().get_texture().get_image()
  if mode in ["tight","narrow"]:
   print("PROFILE image ",mode," ",reference.compute_image_metrics(get_viewport().get_texture().get_image(),false))
  times.sort()
  if scene.swarm.visible_instance_count!=1000:
   print("PROFILE FAIL count")
   return
  print("PROFILE ",mode," median us ",times[3]," samples ",times," allies ",scene.allies.visible_instance_count)
 page.profileMode="full"
 print("PROFILE DONE")
