extends SceneTree
const Game=preload("res://src/main.gd")

func _init():
 call_deferred("check")

func check():
 check_records()
 var arrival=Game.Battle.new()
 assert(arrival.boss_entry==Game.Records.UNKNOWN)
 arrival.time=Game.Battle.BOSS_AT
 arrival.recruits=256
 arrival.rails=2
 arrival.tick(1.0/60)
 arrival.recruits=255
 arrival.rails=3
 arrival.tick(1.0/60)
 assert(arrival.boss_entry==Vector2i(256,2))
 # The displayed target should beat an unobstructed boss without skills.
 for pilot in 2:
  for size in [74,Game.BOSS_GOAL]:
   var b=Game.Battle.new(pilot)
   b.time=Game.Battle.BOSS_AT
   b.recruits=size
   for frame in 1600:
    b.tick(1.0/60)
    if b.result!="": break
   assert(b.result==("Bridge secured" if size==Game.BOSS_GOAL else "Boss broke through"))
 var playable=preload("res://src/main.tscn").instantiate()
 assert(playable.save_records)
 root.add_child(playable)
 assert(not playable.records.path.is_empty())
 playable.free()
 var game=Game.new()
 root.add_child(game)
 assert(game.records.path.is_empty())
 game.menu.deploy.emit()
 var run=game.b
 run.result="Vega fell"
 assert("center" in game.run_tip())
 run.kills=20
 assert("cache" in game.run_tip())
 run.cache_number=1
 assert("warning" in game.run_tip())
 run.result="Boss broke through"
 assert("boss" in game.run_tip())
 run.charge=1
 assert("Overdrive" in game.run_tip())
 run.cache_number=2
 run.recruits=74
 assert("200 recruits" in game.run_tip())
 run.recruits=200
 assert("Overdrive" in game.run_tip())
 run.result="Bridge secured"
 assert("challenge" in game.run_tip())
 for point in [Vector2(270,880),Vector2(115,172),Vector2(270,450)]:
  game.steer(point,true)
  assert(game.b==run and game.playing)
 game.steer(Vector2(400,430),true)
 assert(game.selected==1 and not game.playing)
 game.steer(game.DEPLOY.get_center(),true)
 assert(game.playing and game.b.hero==1)
 game.b.result="Vega fell"
 game.b.charge=1
 assert("Repulse" in game.run_tip())
 game.b.result="Boss broke through"
 assert("Repulse at MAX" in game.run_tip())
 game.b.charge=0
 game.b.push_time=Game.Battle.BOSS_AT+2
 game.b.boss_push=66
 assert("Repulse at MAX" in game.run_tip())
 game.b.boss_push=Game.Battle.PUSH_LIMIT
 assert("MAX" not in game.run_tip())
 game.steer(game.DEPLOY.get_center(),true)
 assert(game.playing and game.b.hero==1 and game.b.result=="")
 game.menu.hide()
 while game.b.stage+1<game.b.stages: game.b.advance_stage()
 game.b.time=game.b.boss_at+8
 game.b.boss=1
 game.b.boss_y=375
 game._physics_process(1.0/60)
 assert(game.finish_time==0 and game.b.result=="Bridge secured")
 var tap=InputEventScreenTouch.new()
 tap.pressed=true
 tap.position=game.DEPLOY.get_center()
 game._input(tap)
 assert(game.finish_time==0)
 game.feedback.capturing=true
 game._process(.6)
 game.feedback.capturing=false
 game.feedback.modal.show()
 game._process(.6)
 game.feedback.modal.hide()
 assert(game.finish_time==0)
 game._process(.45)
 game._physics_process(1.0/60)
 assert(game.history.size()==1 and game.finish_time>0)
 game._input(tap)
 assert(game.finish_time<0 and game.b.result=="Bridge secured")
 game._input(tap)
 assert(game.history.is_empty() and game.b.result=="")
 while game.b.stage+1<game.b.stages: game.b.advance_stage()
 game.b.time=game.b.boss_at+8
 game.b.boss=1
 game._physics_process(1.0/60)
 game._process(game.VICTORY_TIME)
 assert(game.finish_time<0 and game.b.result=="Bridge secured")
 game.records.record(1,4921)
 for boss in [false,true]:
  game.steer(game.DEPLOY.get_center(),true)
  game.b.time=85
  game.b.lane=2
  game.b.boss=211
  game.b.boss_y=709.9 if boss else 460
  if boss: game.b.strike_left=.01
  game.b.health=1
  game.b.volley=1
  if not boss:
   game.b.passed=4
   game.b.threats.append(709.9)
  game._physics_process(1.0/60)
  assert(game.finish_time==0 and game.b.result==("Boss broke through" if boss else "Vega fell"))
  assert(("211 HP" if boss else "5 drones") in game.loss_detail())
  assert("center" in game.run_tip())
  game._input(tap)
  game.feedback.capturing=true
  game._process(.5)
  game.feedback.capturing=false
  assert(game.finish_time==0 and game.history.size()==1)
  if boss:
   game._process(1.7 if game.in_3d() else .4)
   game._input(tap)
  else: game._process(game.last_stand.TIME if game.in_3d() else game.BREACH_TIME)
  assert(game.finish_time<0 and game.history.size()==1)
  assert(game.records.best==[0,4921])
 print("Passed result tips, tap boundaries, commander switch and retry.")
 game.free()
 # Let the audio mixer release stopped Ogg playbacks before shutdown.
 await create_timer(0.6).timeout
 quit()

func check_records():
 var path:="user://records-test-%d.json"%Time.get_ticks_usec()
 var scores=Game.Records.new(path)
 assert(scores.caption(0)=="NO CLEAR YET")
 scores.record(0,5101,Vector2i(214,0))
 assert(scores.previous_entry==Game.Records.UNKNOWN)
 assert(scores.comparison=="FIRST CLEAR" and scores.caption(0)=="BEST   85.02 s")
 scores.record(1,4921,Vector2i(256,6))
 assert(scores.previous_entry==Game.Records.UNKNOWN)
 scores.record(0,5100,Vector2i(256,2))
 assert(scores.previous_entry==Vector2i(214,0))
 assert(scores.comparison=="NEW BEST   /   0.02 s FASTER")
 scores.record(1,4921,Vector2i(255,4))
 assert(scores.comparison=="MATCHED BEST")
 scores.record(0,5160,Vector2i(199,0))
 assert(scores.comparison=="1.00 s BEHIND BEST")
 var reloaded=Game.Records.new(path)
 assert(reloaded.best==[5100,4921])
 assert(reloaded.entries==[Vector2i(256,2),Vector2i(256,6)])
 for invalid in ['[257,0]','[256,7]','[5.5,0]','["bad",0]','[1]']:
  var broken=FileAccess.open(path,FileAccess.WRITE)
  broken.store_string('{"VEGA":5100,"VEGA_entry":%s}'%invalid)
  broken.close()
  var loaded=Game.Records.new(path)
  assert(loaded.best[0]==5100 and loaded.entries[0]==Game.Records.UNKNOWN)
 var file=FileAccess.open(path,FileAccess.WRITE)
 file.store_string('{"VEGA":"bad","NYX":4921}')
 file.close()
 var legacy=Game.Records.new(path)
 assert(legacy.best==[0,4921] and legacy.entries[1]==Game.Records.UNKNOWN)
 assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(path))==OK)
