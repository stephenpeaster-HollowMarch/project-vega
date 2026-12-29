extends Node

func _ready(): run.call_deferred()

func tap(a,at):
 var e:=InputEventScreenTouch.new()
 e.pressed=true
 e.position=at
 a.handle(e)

func run():
 var a=preload("res://src/arcade.gd").new()
 a.table=a.Scores.new()
 add_child(a)
 a.set_process(false)
 for lap in 2:
  a.close()
  await RenderingServer.frame_post_draw
  a.clock=0
  a.open_menu(0,1)
  for i in 90:
   await get_tree().process_frame
   match i:
    18: tap(a,a.PANEL_COIN)
    44,66: tap(a,a.place()+(a.GLASS.position+a.hero_box().get_center())*a.zoom())
    56: a.harden(2)
    70: tap(a,a.CAB_BUTTON.get_center())
    81: a.open_menu(0,1)
    84: a.age=a.ATTRACT+.1
    87: a.age=a.ATTRACT+a.SCORES_FOR
   a.costs.fill(0)
   var start:=Time.get_ticks_usec()
   a._process(1.0/30)
   await RenderingServer.frame_post_draw
   var elapsed:=Time.get_ticks_usec()-start
   if (i==35 and not a.picking) or (i==45 and a.hero!=1) or (i==57 and a.level!=2) or (i==67 and a.hero!=0) or (i==80 and a.show!=a.Show.DIVE):
    print("CPU FAIL state ",i)
    return
   print("CPU ",JSON.stringify([lap,i,elapsed]+a.costs))
   if i in [1,16,18,19,22,29,30,31,32,39,43,44,45,55,56,57,65,66,67,72,79,80,81,84,85,87,89]:
    var tube:Image=a.tube.get_texture().get_image()
    var screen:=get_viewport().get_texture().get_image()
    if tube.is_empty() or screen.is_empty():
     print("CPU FAIL readback")
     return
    print("CPU pixels ",JSON.stringify([lap,i,hash(tube.get_data()),hash(screen.get_data())]))
 print("CPU DONE")
