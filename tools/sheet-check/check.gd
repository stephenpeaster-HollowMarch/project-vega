extends Node
const Game=preload("res://src/main.gd")

func _ready(): run.call_deferred()

func fail(reason:String):
 print("CPU FAIL ",reason)
 get_tree().quit(1)

func run():
 var game=Game.new()
 add_child(game)
 game.menu.deploy.emit()
 game.set_physics_process(false)
 game.set_process(false)
 var scene=game.battlefield
 var materials=[scene.march,scene.support]
 var current:=[]
 var original:=[]
 var bytes:=0
 for i in 2:
  var name_of:String=["raiders","allies"][i]
  var sheet:Texture2D=materials[i].get_shader_parameter("sheet")
  if sheet!=load("res://stage/"+name_of+".png"): return fail("texture copied")
  var old:Image=load("res://stage/control_"+name_of+".png").get_image()
  if old.has_mipmaps(): return fail("invalid control")
  if i==0 and ProjectSettings.get_setting("bullet_belles/raider_trim",-1)!=(maxi(0,old.get_used_rect().position.y-16) & ~15): return fail("trim mismatch")
  bytes+=old.get_data_size()
  old.generate_mipmaps()
  current.append(sheet)
  original.append(ImageTexture.create_from_image(old))
  if DisplayServer.get_name()=="headless":
   var imported:=sheet.get_image()
   if imported.get_data()!=old.get_data() or imported.get_size()!=old.get_size() or imported.get_format()!=old.get_format():
    return fail("mip mismatch "+name_of)
 print("CPU base bytes ",bytes)
 if DisplayServer.get_name()!="headless":
  game.b.recruits=300
  for i in 2048: game.b.threats.append(695.0-i*.28)
  for x in [270,76,464]:
   game.x=x
   game.b.time+=.183
   game.formation.follow(x,300)
   scene.follow(x,1.)
   game.queue_redraw()
   for frame in 7: await RenderingServer.frame_post_draw
   if scene.swarm.visible_instance_count!=2048 or scene.allies.visible_instance_count!=scene.ALLIES_SHOWN:
    return fail("missing soldiers")
   var reference:=PackedByteArray()
   for sheets in [original,current]:
    for i in 2: materials[i].set_shader_parameter("sheet",sheets[i])
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    var img:=get_viewport().get_texture().get_image()
    if img.is_empty() or img.get_pixel(10,10)==img.get_pixel(270,312):
     return fail("empty frame")
    if reference.is_empty(): reference=img.get_data()
    elif reference!=img.get_data(): return fail("pixels at "+str(x))
   print("CPU matched ",x)
 game.free()
 await get_tree().create_timer(.6).timeout
 print("CPU DONE")
 get_tree().quit()
