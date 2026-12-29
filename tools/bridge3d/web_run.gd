extends Node
# Test-only main scene in a disposable export. Run fixed steps in batches,
# yielding for real HTTP requests, WebGL draws and both stage boundaries.
func _ready():
 call_deferred("run")

func run():
 var game=preload("res://src/main.gd").new()
 add_child(game)
 var driver=preload("res://run_driver.gd").new()
 driver.start(game)
 var loader=game.wave_loader
 var frozen:=-1
 var retries:=0
 var stage:=0
 while game.b.result=="" and game.history.size()<20000:
  if game.waiting_for_wave():
   if frozen<0: frozen=game.history.size()
   if loader.failed:
    retries+=1
    driver.press(game,game.RESUME.get_center())
   game._physics_process(1.0/60)
   if game.waiting_for_wave() and game.history.size()!=frozen:
    print("WEB_FAIL advanced while loading")
    return
  else:
   frozen=-1
   for i in 320:
    driver.step(game)
    if game.b.stage!=stage:
     stage=game.b.stage
     print("WEB_STAGE ",stage+1," tick ",game.history.size())
     break
    if game.b.result!="": break
  if loader.mounted>game.b.stage:
   print("WEB_FAIL premature installation")
   return
  await get_tree().process_frame
 if game.b.result!="Bridge secured" or loader.mounted!=2 or driver.targeted<2 or not game.lesson.done:
  print("WEB_FAIL ",game.b.result," at ",game.history.size())
  return
 print("WEB_WIN ",game.history.size()," recruits ",game.b.recruits," retries ",retries)
