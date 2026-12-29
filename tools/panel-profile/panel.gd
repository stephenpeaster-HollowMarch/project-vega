extends Node
func _ready(): call_deferred("run")

func run():
 var view:=SubViewport.new()
 view.size=Vector2i(540,960)
 view.transparent_bg=true
 view.disable_3d=true
 view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 add_child(view)
 var game=preload("res://src/main.gd").new()
 view.add_child(game)
 game.menu.deploy.emit()
 game.set_process(false)
 game.set_physics_process(false)
 for child in game.get_children():
  if child is CanvasItem or child is CanvasLayer: child.visible=false
 var b=game.b
 b.belt.mixed=true
 b.belt.most=b.cap()
 for n in [64,300]:
  b.recruits=n
  b.belt.set_maxed(n==300)
  for frame in 96:
   var scale:float=[.75,1.0,1.25,2.0][frame/24]
   view.size=Vector2i(540*scale,960*scale)
   view.canvas_transform=Transform2D.IDENTITY.scaled(Vector2.ONE*scale)
   b.time=12.0+frame*.068
   game.x=[76.0,270.0,464.0][(frame/8)%3]
   b.belt.advance(b.time,n)
   game.battlefield.sync(b,game.x,game.formation)
   var first:=PackedByteArray()
   for original in [frame%2==0,frame%2!=0]:
    game.original=original
    game.queue_redraw()
    await RenderingServer.frame_post_draw
    if frame%24>=4: print("CPU ",JSON.stringify([n,original,game.cost]))
    var pixels:=view.get_texture().get_image()
    if pixels.get_used_rect().size.x==0:
     print("CPU FAIL empty ",frame)
     return
    if first.is_empty(): first=pixels.get_data()
    elif first!=pixels.get_data():
     print("CPU FAIL mismatch ",frame," ",n)
     return
 print("CPU DONE")
