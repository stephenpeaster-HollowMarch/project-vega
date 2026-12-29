extends SceneTree
const Game=preload("res://src/main.gd")
const Battle=preload("res://src/battle.gd")

func _init():
 call_deferred("check")

func check():
 # These prompts and double-cache timings belong to the original guided mode.
 ProjectSettings.set_setting("bullet_belles/bridge_3d",false)
 for pilot in 2:
  for interval in [15,30,60,90]:
   follow_prompts(pilot,interval)
   double_cache(pilot,interval)
 var b=Battle.new(Battle.Hero.NYX)
 assert(is_inf(b.seconds_to_line()))
 b.threats.assign([709.0,542.0])
 b.head=1
 assert(b.seconds_to_line()==2)
 b.boss=10
 b.boss_y=677
 assert(b.seconds_to_line()==1)
 assert(b.boss_eta()==1)
 b.charge=1
 b.activate()
 assert(b.seconds_to_line()>2)
 assert(b.boss_eta()>5)
 var wave=Battle.new()
 wave.time=Battle.BOSS_AT-5.01
 assert(wave.boss_countdown()==0 and is_inf(wave.boss_eta()))
 wave.tick(1.0/60)
 assert(wave.boss_countdown()==5)
 for i in 299: wave.tick(1.0/60)
 assert(wave.boss_countdown()==1 and wave.boss==0)
 wave.tick(1.0/60)
 assert(wave.boss_countdown()==0 and wave.boss>0 and wave.boss_eta()>18)
 b.lane=0
 b.small_hp=1
 b.shoot()
 assert(b.small_max==5 and b.small_hp==5)
 b.lane=2
 b.cache_hp=1
 b.shoot()
 assert(b.cache_max==b.cache_hp and b.cache_max>72)
 var game=Game.new()
 root.add_child(game)
 game.menu.deploy.emit()
 for test in [[0,0,"33 TOTAL"],[1,0,"Recruit first"],[1,24,"48 TOTAL"],[0,250,"+6 TO MAX"],[1,240,"+16 TO MAX"]]:
  game.b.cache_number=test[0]
  game.b.recruits=test[1]
  assert(game.cache_caption()==test[2])
  var predicted=game.b.cache_total()
  game.b.lane=2
  game.b.cache_hp=1
  game.b.shoot()
  assert(game.b.recruits==predicted and game.b.gained==predicted-test[1])
 game.b=Battle.new()
 assert(game.guide_lane()==0)
 game.b.lane=0
 assert(game.guide_lane()==-1)
 game.b.recruits=4
 assert(game.guide_lane()==1)
 game.b.lane=1
 assert(game.guide_lane()==-1)
 game.defended_at=4.0
 game.b.time=5.0
 assert(game.guide_lane()==2)
 game.b.threats.assign([542.0])
 assert(game.guide_lane()==-1)
 game.b.lane=2
 assert(game.guide_lane()==1)
 game.b.threats.clear()
 game.b.lane=1
 game.b.time=16
 assert(game.guide_lane()==-1)
 game.menu.deploy.emit()
 assert(game.guide_lane()==-1)
 game._physics_process(1.0/60)
 var tap:=InputEventScreenTouch.new()
 tap.pressed=true
 tap.position=Vector2(50,25)
 game._input(tap)
 var time=game.b.time
 for i in 60: game._physics_process(1.0/60)
 assert(game.paused and game.b.time==time and game.history.size()==1)
 tap.position=Vector2(270,470)
 game._input(tap)
 assert(not game.paused and game.b.lane==1)
 game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
 assert(game.paused)
 var key:=InputEventKey.new()
 key.keycode=KEY_ESCAPE
 key.pressed=true
 game._input(key)
 assert(not game.paused)
 print("Passed line timing, target health and pause tests.")
 game.free()
 await create_timer(0.6).timeout
 quit()

func follow_prompts(pilot:int,interval:int):
 var game=Game.new()
 root.add_child(game)
 game.menu.hide()
 game.select(pilot)
 game.steer(game.DEPLOY.get_center(),true)
 var changes:=[]
 var tap:=InputEventScreenTouch.new()
 tap.pressed=true
 for frame in 1560:
  if frame>0 and frame%interval==0:
   var lane=game.guide_lane()
   if lane>=0:
    changes.append(lane)
    tap.position=Vector2(90+lane*180,410)
    game._input(tap)
  game._physics_process(1.0/60)
 assert(changes==[0,1,2,1] and not game.guiding)
 assert(game.b.kills>0 and game.b.health==5 and game.b.recruits>=37)
 assert(game.history.size()==1560 and game.b.cache_number==1)
 assert(game.b.charge==1)
 tap.position=Vector2(270,910)
 game._input(tap)
 game._physics_process(1.0/60)
 assert(game.b.boost>0 and game.b.lane==1 and game.history[-1]==52)
 game.queue_free()

func double_cache(pilot:int,interval:int):
 var game=Game.new()
 root.add_child(game)
 game.menu.hide()
 game.select(pilot)
 game.steer(game.DEPLOY.get_center(),true)
 var b=game.b
 var chipped:=false
 var returned:=false
 var finishing:=false
 for frame in 1800:
  if frame>0 and frame%interval==0:
   var lane=game.guide_lane()
   if not game.guiding and b.cache_number==1:
    var advice=b.cache_window()
    lane=1 if advice==Battle.CacheWindow.DEFEND else 2
    if advice==Battle.CacheWindow.CHIP: chipped=true
    if lane==1 and b.cache_hp<b.cache_max: returned=true
    if advice==Battle.CacheWindow.FINISH: finishing=true
   if lane>=0: game.steer(Vector2(90+lane*180,410),true)
  game._physics_process(1.0/60)
  if game.learned_double: break
 assert(chipped and returned and finishing)
 assert(game.learned_double and b.cache_number==2 and b.recruits>=74 and b.passed==0)
 assert(game.guide_lane()==1)
 game.steer(Vector2(270,410),true)
 game._physics_process(1.0/60)
 assert(game.guide_lane()==-1 and not game.returning_from_double)
 game.queue_free()
