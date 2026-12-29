extends SceneTree
# Run from an empty project with the split Web output directory as argument.
func _init(): call_deferred("run")
func run():
 var path:=OS.get_cmdline_user_args()[0]
 assert(ProjectSettings.load_resource_pack(path.path_join("index.pck")))
 ProjectSettings.set_setting("bullet_belles/bridge_3d",true)
 var game=load("res://src/main.gd").new()
 root.add_child(game)
 game.set_process(false)
 game.set_physics_process(false)
 game.menu.deploy.emit()
 var bridge=game.battlefield
 var loader=game.wave_loader
 assert(not bridge.queen and not bridge.thresher and loader.mounted==0)
 assert(bridge.walkers.size()==3 and bridge.runners.size()==4)
 for i in 6: bridge.sync(game.b,game.x,game.formation)
 var packs:=[]
 for filename in DirAccess.get_files_at(path):
  if filename.begins_with("wave") and filename.ends_with(".pck"):
   packs.append(path.path_join(filename))
   loader.hashes.append(filename.get_basename().split("-")[1])
 assert(packs.size()==2)
 for wave in [1,2]:
  game.b.stage=wave
  loader.active=wave
  var before:int=game.history.size()
  game._physics_process(1.0/60)
  loader.finish(0,200,PackedStringArray(),PackedByteArray([1,2,3]))
  assert(loader.failed and game.waiting_for_wave() and game.history.size()==before)
  var tap:=InputEventScreenTouch.new()
  tap.position=game.RESUME.get_center()
  tap.pressed=true
  game._input(tap)
  assert(not loader.failed)
  loader.active=wave
  var payload:=FileAccess.get_file_as_bytes(packs[wave-1])
  var started:=Time.get_ticks_usec()
  loader.finish(0,200,PackedStringArray(),payload)
  print("Wave %d verify, mount and install %.2f ms" % [wave+1,(Time.get_ticks_usec()-started)/1000.0])
  assert(not loader.failed and not game.waiting_for_wave() and loader.mounted==wave)
  assert(bridge.walkers.size()==3 and bridge.runners.size()==4)
  assert((bridge.thresher!=null)==(wave==2))
  if wave==1: loader.active=2 # Simulate the next prefetch in flight.
  game._physics_process(1.0/60)
  assert(game.history.size()==before+1)
  bridge.sync(game.b,game.x,game.formation)
  print("Loaded wave ",wave+1," after bad download, simulation resumed.")
 game.free()
 # Let the audio mixer release stopped Ogg playbacks before shutdown.
 await create_timer(0.6).timeout
 quit()
