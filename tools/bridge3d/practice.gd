extends SceneTree
const Game=preload("res://src/main.gd")
var game

func _init(): call_deferred("run")

func tap(pos:Vector2):
 for down in [true,false]:
  var event:=InputEventScreenTouch.new()
  event.position=pos
  event.pressed=down
  game._input(event)

func check_start(pilot:int):
 assert(game.playing and not game.paused and not game.menu.visible)
 assert(game.b.stage==1 and game.b.hero==pilot and game.b.level==2)
 assert(game.b.recruits==120 and game.b.charge==1 and game.b.health==5)
 assert(game.b.practice_seed>=0 and game.choosing_gate() and game.history.is_empty())
 assert(game.b.powers.offers.size()==3 and game.b.time==0)
 assert(game.b.ranks.is_empty() and game.b.score()==0)
 game.check_milestone()
 assert(game.mark==100 and game.marked_at<0)

func run():
 game=Game.new()
 root.add_child(game)
 game.set_physics_process(false)
 game.set_process(false)
 if not game.battlefield:
  print("Run practice tests in the staged 3D build.")
  quit(2)
  return
 tap(game.menu.chip(2).get_center())
 tap(game.menu.PRACTICE.get_center())
 check_start(0)
 tap(game.PAUSE.get_center())
 tap(game.EXIT_RUN.get_center())
 tap(game.menu.CHOOSE.get_center())
 tap(Vector2(390,400))
 tap(game.PRACTICE_BUTTON.get_center())
 check_start(1)
 tap(game.PAUSE.get_center())
 var muted:bool=game.sound.muted
 tap(game.SOUND_BUTTON.get_center())
 assert(game.paused and game.sound.muted!=muted)
 tap(game.RESUME.get_center())
 var original_seed:int=game.b.practice_seed
 var original_cards=game.b.powers.offers.duplicate()
 var choice:int=game.b.powers.offers[1]
 for i in 620: game._physics_process(1.0/60)
 assert(game.b.picked==choice and game.b.alive()>0)
 var args=OS.get_cmdline_user_args()
 if args.size()==1:
  var file:=FileAccess.open(args[0],FileAccess.WRITE)
  file.store_string(JSON.stringify({"build":"breakwater-03","hero":"NYX","state":game.feedback.describe(game),"tick":game.history.size(),"inputs":game.history.get_string_from_ascii()},"",true,true))
  file.close()
 tap(game.PAUSE.get_center())
 tap(game.REPEAT_GATES.get_center())
 check_start(1)
 assert(game.b.practice_seed==original_seed and game.b.powers.offers==original_cards)
 assert(game.b.powers.count(choice)==0)
 tap(game.gate_card(0).get_center())
 for i in 620: game._physics_process(1.0/60)
 assert(game.b.picked==original_cards[0] and game.b.powers.count(choice)==0)
 tap(game.PAUSE.get_center())
 tap(game.PAUSE_PRACTICE.get_center())
 check_start(1)
 # Force a record-eligible victory. Practice can't update personal bests.
 game.history.resize(4800)
 game.b.advance_stage()
 assert(game.b.stage==2 and game.b.ranks.size()==1)
 game.b.time=game.b.boss_at+1
 game.b.boss=1
 game.b.volley=0
 game._physics_process(1.0/60)
 assert(game.b.result=="Bridge secured" and game.records.best[1]==0)
 game.finish_time=-1
 tap(game.DEPLOY.get_center())
 check_start(1)
 tap(game.PAUSE.get_center())
 tap(game.EXIT_RUN.get_center())
 tap(game.menu.START.get_center())
 assert(game.b.practice_seed==-1 and game.b.stage==0 and game.b.recruits==0)
 tap(game.PAUSE.get_center())
 tap(game.PAUSE_PRACTICE.get_center())
 check_start(0)
 print("Passed both commanders, difficulty, gates, pause, retry, records and regular deploy.")
 game.free()
 # Let the audio mixer release stopped Ogg playbacks before shutdown.
 await create_timer(0.6).timeout
 quit()
