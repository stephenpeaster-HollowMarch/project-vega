extends SceneTree
# The music list on the cabinet and in the pause menu, and wave 2's own track.
# The tracks lie in music/, BELLE_MUSIC says where.
const Tunes:=preload("res://src/tunes.gd")
func _init(): run.call_deferred()
func here(s,id:String):
 for i in 60:
  if s.track==id: return
  await process_frame
 assert(false,"never came: "+id)
func press(game,row:int):
 var e:=InputEventMouseButton.new()
 e.button_index=MOUSE_BUTTON_LEFT
 e.pressed=true
 e.position=game.break_menu.place(row).get_center()
 game.break_menu.handle(e,false)
func run():
 var ids:=[]
 for tune in Tunes.LIST:
  assert(tune[1].length()<=16 and not tune[0] in ids and tune[2]>0)
  ids.append(tune[0])
  var bytes:=FileAccess.get_file_as_bytes(OS.get_environment("BELLE_MUSIC")+"/"+tune[0]+".ogg")
  assert(AudioStreamOggVorbis.load_from_buffer(bytes).get_length()>tune[2]+20,tune[0])
 for name in Tunes.BOSS_SONGS+Tunes.INSTEAD.keys(): assert(name in ids)
 assert(Tunes.BOSS_SONGS[0]!=Tunes.BOSS_SONGS[1] and Tunes.BOSS_SONGS[1]!=Tunes.BOSS_SONGS[2])
 var s=load("res://src/sound.gd").new()
 root.add_child(s)
 await process_frame
 assert(s.players.is_empty())
 s.music("menu")
 await here(s,"menu")
 # The old track goes on until the new one is here.
 s.music("battle")
 assert(s.track=="menu")
 await here(s,"battle")
 s.music("swarm")
 assert(s.track=="battle")
 await here(s,"swarm")
 assert(s.players.swarm.playing and s.players.swarm.stream.loop and s.players.swarm.stream.loop_offset>60)
 s.at_hand=["swarm"]
 s.music("boss")
 await here(s,"boss")
 # His pick plays in every wave and at the boss, never in the menu or a power.
 s.pick("game","rock")
 await here(s,"rock")
 for part in ["battle","swarm","boss"]:
  s.music(part)
  assert(s.track=="rock")
 s.music("overdrive")
 await here(s,"overdrive")
 s.music("menu")
 await here(s,"menu")
 s.pick("menu","lullaby")
 await here(s,"lullaby")
 # What nobody wants any more leaves the memory, what comes next stays.
 s.pick("game","")
 s.pick("menu","")
 await here(s,"menu")
 for i in 400: s._process(.02)
 assert(not s.players.has("rock") and not s.players.has("lullaby") and s.players.has("swarm"))
 # Two that fall silent in the same frame both leave.
 for id in ["rock","lullaby"]: s.stand(id,s.players.menu.stream)
 for id in ["rock","lullaby"]:
  s.players[id].play()
  s.players[id].volume_db=-59
 s._process(.05)
 assert(not s.players.has("rock") and not s.players.has("lullaby"))
 # Level 3: rock on the road, hot while a power runs, silence, then the boss version.
 var b=load("res://src/battle.gd").new()
 b.stage=2
 b.time=100.0
 b.boss_at=130.0
 assert(Tunes.fight(b,false)=="rock" and Tunes.fight(b,true)=="battle")
 b.boost=5.0
 assert(Tunes.fight(b,false)=="rockhot" and Tunes.fight(b,true)=="overdrive")
 b.boost=0.0
 # He comes out in silence and slowly, then the fight breaks in with his music.
 b.fierce=true
 b.time=127.0
 assert(Tunes.fight(b,false)=="rock" and Tunes.fight(b,true)=="boss" and not Tunes.looms(b))
 b.time=129.0
 assert(Tunes.fight(b,false)=="" and not Tunes.looms(b))
 b.time=130.0
 b.boss=50
 assert(Tunes.fight(b,false)=="" and Tunes.looms(b))
 b.time=131.2
 assert(Tunes.fight(b,false)=="rockboss" and not Tunes.looms(b))
 b.time=130.0
 # The same for the other two (Stephen, 150): silence, then the song of the boss.
 for stage in 2:
  b.stage=stage
  b.time=127.0
  assert(Tunes.fight(b,false)==["battle","swarm"][stage] and Tunes.fight(b,true)=="boss")
  b.time=130.0
  assert(Tunes.fight(b,false)=="" and Tunes.looms(b) and Tunes.fight(b,true)=="boss")
  b.time=131.2
  assert(Tunes.fight(b,false)==Tunes.BOSS_SONGS[stage] and not Tunes.looms(b))
  b.time=130.0
  b.go_soon=true # the test menu jumps right into a phase
  assert(Tunes.fight(b,false)==Tunes.BOSS_SONGS[stage] and not Tunes.looms(b))
  b.go_soon=false
 for steps in Tunes.STEPS: assert(steps[-1]<(Tunes.SLOW_TO-Tunes.SLOW_FROM)*Tunes.SLOWNESS-1.0,"no time left to roar")
 for name in Tunes.RISES: assert(ResourceLoader.exists("res://assets/audio/%s.ogg"%name))
 s.at_hand=Tunes.ROCK.keys()
 for id in Tunes.ROCK:
  s.need(id)
  for i in 60: if not s.players.has(id): await process_frame
  assert(s.players.has(id))
 s.music("rock")
 s.players.rock.play(40.0)
 await process_frame
 s.music("rockhot")
 assert(s.track=="rockhot" and absf(s.players.rockhot.get_playback_position()-40)<.5)
 s.music("rockboss")
 assert(absf(s.players.rockboss.get_playback_position()*1.08-40)<.6)
 for i in 400: s._process(.02)
 assert(s.players.has("rock") and s.players.has("rockhot"))
 s.music("")
 for i in 200: s._process(.02)
 s.music("rockboss")
 assert(s.players.rockboss.volume_db>-20)
 s.at_hand=[]
 # A file that does not come: the game goes on with its own.
 s.lost["swarm"]=true
 s.players.erase("swarm")
 s.music("swarm")
 await here(s,"battle")
 s.queue_free()
 # On the cabinet, with a finger and with the stick.
 var a=load("res://src/arcade.gd").new()
 var on:=["menu"]
 a.tune=func(): return on[0]
 a.tuned.connect(func(id): on[0]=id)
 root.add_child(a)
 a.open_menu(0,1)
 for i in 60: a._process(.05)
 assert(a.Key.TUNE in a.keys())
 a.use(a.Key.TUNE)
 assert(a.list_open and a.leaf==0)
 a.nudge(Vector2i.DOWN)
 assert(on[0]=="softnight")
 a.nudge(Vector2i.UP)
 a.nudge(Vector2i.UP)
 assert(on[0]=="oldboss" and a.leaf==a.leaves()-1)
 a.nudge(Vector2i.RIGHT)
 assert(a.leaf==0)
 for i in a.leaves(): for k in a.AT_ONCE: assert(Rect2(0,0,416,548).encloses(a.tune_box(k)) and not a.tune_box(k).intersects(a.foot_box(0)))
 var key:=InputEventKey.new()
 key.keycode=KEY_ENTER
 key.pressed=true
 a.handle(key)
 assert(not a.list_open and a.coin_at<0)
 a.queue_free()
 # In the pause menu.
 var game=load("res://src/main.tscn").instantiate()
 game.save_records=false
 root.add_child(game)
 await process_frame
 var p=game.break_menu
 p.go("sound")
 press(game,2)
 assert(p.page=="tracks" and p.rows()[0]=="AUTO" and p.rows().size()==8)
 for i in p.rows().size(): assert(p.place(i).end.y<930)
 press(game,2)
 assert(game.sound.picked.game=="swarm")
 press(game,6)
 press(game,6)
 assert(p.leaf==2 and p.rows().size()==8)
 press(game,0)
 var chosen:String=game.sound.picked.game
 assert(chosen==p.ids()[12])
 press(game,7)
 assert(p.page=="sound" and p.row==2)
 press(game,2)
 assert(p.leaf==2)
 press(game,6)
 assert(p.leaf==3 and p.rows().size()==3)
 press(game,1)
 press(game,0)
 assert(p.leaf==0 and game.sound.picked.game=="")
 print("Music list passed")
 quit()
