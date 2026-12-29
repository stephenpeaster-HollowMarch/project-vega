extends Node
const PREP:=false
const RESIZE:=false

func _ready(): run.call_deferred()

func run():
 var a=preload("res://src/arcade.gd").new()
 a.table=a.Scores.new()
 a.sound=func(_name,_v:=0.0,_p:=1.0): pass
 add_child(a)
 a.set_process(false)
 a.open_menu(0,1)
 for i in 5:
  a._process(1.0/60)
  await RenderingServer.frame_post_draw
 print("CPU viewport ",get_viewport().size)
 var server:=TextServerManager.get_primary_interface()
 var rid:RID=a.TYPE.get_rids()[0]
 var initial:=server.font_get_size_cache_info(rid)
 var images:=[]
 for lap in 3:
  a.close()
  await RenderingServer.frame_post_draw
  a.clock=0
  for i in 10:
   if lap==0 and PREP: await prepare_digit(a,i)
   for sub in 2:
    await get_tree().process_frame
    a.costs.fill(0)
    var start:=Time.get_ticks_usec()
    if i==0 and sub==0: a.open(0,21350,false,false)
    a.age=i+.18
    a.clock=a.age
    a.redraw()
    await RenderingServer.frame_post_draw
    var total:=Time.get_ticks_usec()-start
    if a.show!=a.Show.CONTINUE:
     print("CPU FAIL countdown")
     return
    print("CPU ",JSON.stringify([lap,i,sub,total]+a.costs))
    print("CPU parts ",JSON.stringify([lap,i,sub]+a.parts))
    if lap==0 and i==0 and sub==0:
     print("CPU cache ",server.font_get_size_cache_info(rid).filter(func(entry): return entry not in initial))
    if sub==0:
     var image:=get_viewport().get_texture().get_image()
     if image.is_empty() or (lap>0 and image.get_data()!=images[i]):
      print("CPU FAIL pixels ",i)
      return
     if lap==0: print("CPU pixels ",i," ",hash(image.get_data()))
     if lap==0: images.append(image.get_data())
 if RESIZE:
  for width in [320,270,320,270]:
   var before:Vector2i=get_viewport().size
   print("CPU resize ",width)
   for frame in 180:
    await get_tree().process_frame
    if get_viewport().size!=before: break
   if get_viewport().size==before:
    print("CPU FAIL resize")
    return
   for frame in 5:
    a.redraw()
    await RenderingServer.frame_post_draw
   var storage:=0
   for entry in server.font_get_size_cache_info(rid):
    if entry.size_px.x>=140: storage+=int(entry.textures_size)
   var data:=get_viewport().get_texture().get_image().get_data()
   print("CPU resized ",JSON.stringify([width,get_viewport().size.x,get_viewport().size.y,storage,hash(data)]))
 print("CPU DONE")

func prepare_digit(a, i):
 var server:=TextServerManager.get_primary_interface()
 var rid:RID=a.TYPE.get_rids()[0]
 var glyph:=server.font_get_glyph_index(rid,300,57-i,0)
 for ring in [0,44,30,18,8]:
  await get_tree().process_frame
  var start:=Time.get_ticks_usec()
  server.font_render_glyph(rid,Vector2i(300,ring),glyph)
  print("CPU prep ",JSON.stringify([i,ring,Time.get_ticks_usec()-start]))
  await RenderingServer.frame_post_draw
