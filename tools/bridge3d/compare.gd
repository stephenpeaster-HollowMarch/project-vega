extends SceneTree
const Game=preload("res://src/main.gd")

func _init():
 call_deferred("compare")

func compare():
 var game=Game.new()
 root.add_child(game)
 game.menu.deploy.emit()
 game.set_physics_process(false)
 game.b.recruits=256
 for i in 2048: game.b.threats.append(695.0-i*.28)
 for lane in 3:
  game.b.lane=lane
  game.x=Game.Formation.advance(270,lane,1)
  for tick in 20:
   game.formation.follow(game.x,game.b.recruits)
   game.battlefield.follow(game.x,1.0/60)
  game.b.boss=1000 if lane==2 else 0
  game.b.boss_y=275
  game.queue_redraw()
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  var image=root.get_texture().get_image()
  if image.is_empty() or image.get_pixel(10,10)==image.get_pixel(270,312):
   quit(1)
   return
  if lane==1 and not distinct_ranks(image):
   push_error("Lost crest separation inside the packed center lane")
   quit(1)
   return
  var context=HashingContext.new()
  context.start(HashingContext.HASH_SHA256)
  context.update(image.get_data())
  print("frame ",lane," ",context.finish().hex_encode())
  if lane==0:
   # Compare identical camera poses. Only the sea should move in
   # these two background crops. Repainting at frozen time must match.
   var sea:=Rect2i(5,392,55,120)
   var coast:=Rect2i(5,142,55,56)
   var moving=await redraw_at(game,1.25)
   var frozen=await redraw_at(game,1.25)
   if image.get_region(sea).get_data()==moving.get_region(sea).get_data() or image.get_region(coast).get_data()!=moving.get_region(coast).get_data() or moving.get_region(sea).get_data()!=frozen.get_region(sea).get_data():
    push_error("Coastal motion or freeze check failed")
    quit(1)
    return
   game.b.time=0
 # A hit at the edge of range must remain visible after the tracer expires, move
 # with the gate, and freeze identically on repeated draws.
 game.menu.deploy.emit()
 game.guiding=false
 game.b.threats.append(game.Battle.ENGAGE_Y)
 game.b.shoot()
 game.reactions.capture(game.b,270,game.formation)
 game.b.flash=0
 for x in [270,464]:
  game.battlefield.follow(x,1.)
  game.x=x
  var point=game.battlefield.enemy_screen(game.b.enemy_x(0,true),game.Battle.ENGAGE_Y)
  var area=Rect2i(Vector2i(point)-Vector2i(24,24),Vector2i(48,48))
  var lit=await redraw_at(game,.09)
  var batch=game.battlefield.fragments
  var left=batch.get_instance_transform(0)
  var right=batch.get_instance_transform(1)
  if batch.visible_instance_count!=2 or left.origin.x>=right.origin.x or left.origin.y<=0:
   push_error("Armor did not split above the impact")
   quit(1)
   return
  var held=await redraw_at(game,.09)
  if not left.is_equal_approx(batch.get_instance_transform(0)):
   push_error("Armor drifted during frozen redraw")
   quit(1)
   return
  var saved=game.reactions.hits
  game.reactions.hits=PackedVector4Array()
  var clear=await redraw_at(game,.09)
  game.reactions.hits=saved
  if lit.get_region(area).get_data()!=held.get_region(area).get_data() or lit.get_region(area).get_data()==clear.get_region(area).get_data():
   push_error("Missing or unstable projected hit")
   quit(1)
   return
 quit()

# Sample inside the crowd, away from the road, leading edge and HUD.
# Check two-pixel differences along the march axis at 540x960. A uniform
# scarlet mass can still pass a pixel match between both mesh variants.
func distinct_ranks(image:Image)->bool:
 var edges:=0
 for y in range(360,500):
  for x in range(200,340):
   if absf(image.get_pixel(x,y).r-image.get_pixel(x,y+2).r)>.22:
    edges+=1
 return edges>140*140*.10

func redraw_at(game,seconds:float)->Image:
 game.b.time=seconds
 game.queue_redraw()
 await RenderingServer.frame_post_draw
 return root.get_texture().get_image()
