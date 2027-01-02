extends Node2D
# The harder fight of boss 1 (168, 170, 174) waits for its new drawings: getting up from the
# knee and the sword sweep are generated anew, never cut together (175). Then: true.
const KEEN_ON:=true
static var SOLID_ON:=not OS.has_environment("FILMS") # boss 1 as a solid, painted body (185, his yes January 1)
const Records=preload("res://src/records.gd")
# Only the playable scene writes records. Test and benchmark instances are in memory.
@export var save_records:=false
var records:Records
const Battle = preload("res://src/battle.gd")
const GOLD = Color("ffbe62")
const BLUE = Color("66dfff")
const RED = Color("ff5366")
const INK = Color("101c2d")
const Crowd = preload("res://src/crowd.gd")
var reds = Crowd.new(5,RED,1024)
var blues = Crowd.new(3.3,BLUE,256)
var b = Battle.new()
const Portrait = preload("res://src/portrait.gd")
var portrait = Portrait.new()
const Reactions = preload("res://src/reactions.gd")
var reactions = Reactions.new()
var playing := false
var first_deploy:=true
var learned_double:=false
var returning_from_double:=false
var guiding:=false
var defended_at:=-1.0
var feedback = preload("res://src/feedback.gd").new()
var history := PackedByteArray()
var pending_skill := false
var pending_orbital:=false
var quality=preload("res://src/quality.gd").new()
var recorder=preload("res://src/recorder.gd").new()
var speed_test=preload("res://src/speed_test.gd").new()
var sound=preload("res://src/sound.gd").new()
var slams=preload("res://src/slams.gd").new()
var last_stand=preload("res://src/last_stand.gd").new()
var knock=preload("res://src/knock.gd").new()
# The pause list, from the top.
const Crt:=preload("res://src/crt.gd")
const Edge:=preload("res://src/edge.gd")
var cutscene:=preload("res://src/cutscene.gd").new()
var duel_view:=preload("res://src/duel_view.gd").new()
const ENDING:=true # the new end of a level (147)
var jackpot:=preload("res://src/jackpot.gd").new()
var arms:=preload("res://src/arms.gd").new()
var film_due:=false
var dev_finish:=false # the test menu wants to see him fall
var glass_edge:=Edge.new()
var break_menu:=preload("res://src/pause_menu.gd").new(self)
# Every fifty soldiers the count slams onto the road once per run.
const MARK_STEP:=50
const MARK_FIRST:=100
const MARK_TIME:=1.15
const MARK_FALL:=.15
var mark:=0
var marked_at:=-10.0

# A full squad gets the same slam with a word instead of a number.
var was_full:=false
# Once a wave. Losing a few and filling up again is nothing to ring bells for.
var full_stage:=0
func check_max():
 var full:bool=b.recruits>=b.cap()
 if full and not was_full and (b.time-marked_at>MARK_TIME*.5 or b.time-marked_at<.05):
  was_full=true
  mark=b.cap()
  marked_at=b.time
  sound.milestone(300,selected)
 elif not b.fierce and b.recruits<b.cap()-20 or b.stage!=full_stage: was_full=false
 full_stage=b.stage

var was_beaten:=false
func check_milestone():
 var reached:int=b.recruits/MARK_STEP*MARK_STEP
 if reached<MARK_FIRST or reached<=mark: return
 mark=reached
 marked_at=b.time
 sound.milestone(reached,selected)

# The number stood right over her head and hid her hop, the raised weapon above all (found January 1). Higher up both are seen.
# Live since January 1, 7:46 PM, his yes.
static var mark_high:=true
func draw_milestone():
 var up:=140.0 if mark_high else 0.0
 var age:float=b.time-marked_at
 if age<0 or age>=MARK_TIME: return
 var fall:=clampf(age/MARK_FALL,0,1)
 var land:=clampf((age-MARK_FALL)/.42,0,1)
 var leave:=smoothstep(MARK_TIME-.22,MARK_TIME,age)
 var fade:=1-leave
 var center:=Vector2(270,390-up)
 # It drops from above the lens, hits hard, squashes and settles.
 var size:=lerpf(3.4,1.0,fall*fall)*(1+.13*sin(land*PI*2.4)*(1-land)*(1 if fall>=1 else 0))*(1+.5*leave)
 var lift:=-250*(1-fall*fall)
 if fall>=1:
  var hit:=1-land
  if hit>0:
   draw_rect(Tall.whole(),Color(1,.86,.5,.42*pow(hit,3)))
   reactions.glow(self,center,Vector2(760,430)*(.5+.6*land),Color("ff9a2e",.8*hit))
   for k in 2: draw_arc(center+Vector2(0,34),60+(300+110*k)*sqrt(land),0,TAU,56,Color("ffd76a" if k==0 else "ff7a2e",hit),(13-5*k)*hit+1,true)
   for k in 26:
    var dir:=Vector2.from_angle(k*2.39996)*Vector2(1,.72)
    var spot:=center+dir*(70+(210+k%7*26)*sqrt(land))+Vector2(0,150*land*land)
    draw_line(spot-dir*(26*hit+3),spot,Color("fff1b8" if k%3==0 else "ffab3d",hit),5*hit+1.5,true)
 var text:="MAX" if mark>=b.cap() else str(mark)
 var font_size:=176
 var width:=display_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
 draw_set_transform(center+Vector2(0,lift),-.045*(1-land),Vector2.ONE*size)
 var base:=Vector2(-width*.5,62)
 draw_string_outline(display_font,base+Vector2(0,9),text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,34,Color("7a1c08",fade))
 draw_string_outline(display_font,base,text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,30,Color(INK,fade))
 draw_string_outline(display_font,base,text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,12,Color("ff8a1f",fade))
 draw_string(display_font,base,text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color("fff0b0",fade))
 draw_set_transform(Vector2.ZERO)
 # The strap line punches in just behind the number.
 var strap:=smoothstep(MARK_FALL+.05,MARK_FALL+.17,age)*fade
 if strap>0:
  var half:=128*strap
  var box:=PackedVector2Array([Vector2(270-half+14,478-up),Vector2(270+half,478-up),Vector2(270+half-14,520-up),Vector2(270-half,520-up)])
  draw_colored_polygon(box,Color("ff7a1f",strap))
  label(270,508-up,"TROOPS",30,Color(INK,strap))
  if mark>=b.cap() and b.boss<=0:
   draw_rect(Rect2(270-150*strap,526-up,300*strap,30),Color(INK,.92*strap))
   label(270,547-up,"LANES NOW PAY SCORE",18,Color(GOLD,strap))
var lesson=preload("res://src/lesson.gd").new()
var freeze_view=preload("res://src/freeze_view.gd").new()
var pending_mark:=-1
var pending_boss:=false # a tap on the boss, kept until he is out
var pending_spot:=-1
var pending_hornet:=-1
var pending_hire:=-1
var barracks_view:=preload("res://src/barracks_view.gd").new()
var pending_hurry:=false # a tap on the chest
var pending_volley:=-1 # which kind of special soldiers fires together
var pending_release:=false
var pending_pick:=-1 # a tapped power-up, by its place on the belts
# The last change of target, for the call-out, and where the finger was.
var switched_at:=-10.0
var switched_back:=false
var tapped_at:=Vector2(270,400)
const Tall:=preload("res://src/tall.gd")
var arcade=preload("res://src/arcade.gd").new()
var dark_world=preload("res://src/dark_world.gd").new()
var embers=preload("res://src/embers.gd").new()
var attacks=preload("res://src/attacks.gd").new()
var well=preload("res://src/well.gd").new()
# The frame around the field. It is only drawn again when something on it changes.
var hud:=Node2D.new()
var call_out:=preload("res://src/ready_call.gd").new()
var hud_state:=[]
var triumph=preload("res://src/triumph.gd").new()
var knockout=preload("res://src/knockout.gd").new()
# Where the boss stood when it fell, and how wide, on the screen.
var ko_at:=Vector2(270,330)
var ko_wide:=110.0
var taps:=PackedByteArray()
const ORBITAL_BUTTON:=Rect2(6,806,132,48)
const COMMENT = Rect2(377,4,154,49)

var menu = preload("res://src/title.gd").new()
const HOME = Rect2(9,4,130,49)

var battlefield
var steering_touch := -1
# Every finger that began on the playfield, newest last, at its latest position.
var fingers:Dictionary={}
# Words say tap or click to match the way it is being played.
var touch_seen:=DisplayServer.is_touchscreen_available()
var mouse_steering:=false
# After a pickup tap, or when an older finger regains control, ignore
# movement around this point. A resting thumb must not cancel the choice.
const WOBBLE:=16.0
var hold_point:=Vector2.INF
var steer_keys:Dictionary={}
var run_goals:=PackedByteArray()
var row_goals:=PackedByteArray()
var drag_live:=false
var drag_from:=0.0
var drag_row:=731.0
const DRAG_SLACK:=14.0
var paused := false
const PAUSE = Rect2(8,3,102,51)

# Everything a fresh run needs, for the deploy button and the test menu.
func begin_run():
 fetch_stage(true)
 cabinet_shown=false
 film_due=false
 dev_finish=false
 knockout.filmed=false
 knockout.told=false
 feedback.pace.clear()
 dev_used=false
 dev_raiders=0
 finish_time=-1
 b = Battle.new(selected,battlefield!=null)
 b.set_level(level)
 b.second_wind=b.fierce
 b.hive=b.fierce
 b.yard=b.fierce
 b.shop=b.fierce
 b.guns=b.fierce
 b.drops=b.fierce
 b.fair=b.fierce
 b.bites=b.fierce
 b.swift=b.fierce
 b.payout=b.fierce
 b.brews=b.fierce
 b.wears=b.fierce
 b.rally=b.fierce
 b.walks_in=b.fierce
 b.warded=b.fierce
 b.elites=b.fierce
 b.showy=b.fierce
 b.keen=b.fierce and KEEN_ON
 b.solid=b.keen and SOLID_ON
 b.fairer=b.fierce
 b.straight=b.fierce and ENDING
 b.patient=b.straight
 b.sparing=b.fierce
 b.orderly=b.fierce
 b.punctual=b.fierce
 b.taps_boss=b.fierce
 b.slow=b.fierce
 b.late_gates=b.fierce
 b.one_ward=b.fierce
 b.grabs=b.fierce
 b.duels=b.fierce
 b.mild=b.fierce
 b.squadrons=b.fierce
 b.hires=b.fierce
 b.step_back=b.fierce
 b.unbeaten=dev.no_defeat
 b.invincible=dev.invincible
 if battlefield: battlefield.follow(270,10)
 x = 270
 formation=Formation.new()
 portrait = Portrait.new()
 reactions = Reactions.new()
 reactions.gunfire.embers=embers
 defended_at=-1.0
 jolted_at=-10.0
 mark=0
 marked_at=-10.0
 slams.reset()
 knock.reset()
 was_full=false
 sound.reset(b)
 reactions.gunfire.density=quality.sparks()
 sound.play("ui_move",-4)
 returning_from_double=false
 guiding=first_deploy
 first_deploy=false
 playing = true
 history.clear()
 level_changes.clear()
 continues.clear()
 up_for=-1.0
 if battlefield:
  battlefield.eager=false
  battlefield.held_back=0.0
 run_goals.clear()
 row_goals.clear()
 formation.row=Formation.HOME
 formation.goal_row=Formation.HOME
 taps.clear()
 pending_pick=-1
 pending_mark=-1
 pending_boss=false
 lesson.cancel()
 steer_keys.clear()
 feedback.reset_samples()
 pending_skill=false
 pending_orbital=false
 queue_redraw()

# --- test menu -------------------------------------------------------------
var dev=preload("res://src/dev_menu.gd").new()
# A run that used the menu sets no records.
var dev_used:=false
var dev_raiders:=0

func open_dev():
 release_steering()
 feedback.last=0
 dev.font=display_font
 dev.open()
 queue_redraw()

# The shot and the shell coming down, before he decides.
func dev_choice(what:String,value:int):
 if what=="ask":
  sound.play("ui_pick",-4)
  return
 sound.play("ui_move" if what in ["close","comment"] else "powerup",-4)
 if what in ["close","comment"]: dev.hide()
 feedback.last=0
 if what=="comment":
  feedback.open(self)
  return
 if what=="close": return
 dev_used=true
 # At the very start she has no weapon yet and nobody comes. Skip that part.
 if what in ["spawn","fill"] and b.opening!=b.Opening.NONE: b.opening=b.Opening.NONE
 match what:
  "speed":
   dev.hide()
   speed_test.begin(self)
  "unbeaten":
   dev.no_defeat=not dev.no_defeat
   b.unbeaten=dev.no_defeat
   if dev.no_defeat: b.health=maxi(1,b.health)
  "invincible":
   dev.invincible=not dev.invincible
   b.invincible=dev.invincible
   if dev.invincible: b.health=5
  "fill":
   b.recruits=b.cap()
   b.health=5
   b.charge=1
  "wave","boss": dev_jump(value,what=="boss")
  "fall":
   # Straight to the end of a losing run, to look at the screens after it.
   b.health=0
   b.result="Vega fell"
   finish_time=0
  "spawn": dev_spawn(value)
  "chest": dev_chest(value)
  "recruit":
   # Right behind the chest, with a full purse.
   dev_chest(0)
   b.hires=true
   b.stage_from=b.cleared_at+b.GATE_REST+b.rest()
   b.boss_at=b.stage_from+b.wave_length()
   b.skip(b.rest_before()-(b.time-b.cleared_at)-.3)
   b.coins=300
   b.new_row()
  "film":
   dev_jump(0,true)
   b.boss_locked=true
   b.second_wind=false
   dev_finish=true
  "duel":
   dev_jump(0,true)
   b.duels=true
   b.boss_at=b.time+.02
   b.go_soon=true
   b.boss_locked=true
   b.duel_soon=true
   b.bout_round=value
  "bare":
   dev_jump(0,true)
   b.boss_at=b.time+.02
   b.go_soon=true
   b.bare_soon=true
   b.boss_locked=true
  "sword":
   dev_jump(0,true)
   b.boss_at=b.time+.02
   b.go_soon=true
   b.boss_locked=true
  "hive","yard":
   dev_jump(1 if what=="hive" else 2,true)
   b.preview=true
   b.boss_locked=true
   b.only_move=value
  "move":
   dev_jump(0,true)
   b.preview=true
   b.boss_locked=true
   b.only_move=value
 queue_redraw()

func dev_jump(stage:int,to_boss:bool):
 var squad:=maxi(b.recruits,[1,60,120][stage] if not to_boss else [60,120,180][stage])
 begin_run()
 lesson.done=true
 dev_used=true
 for i in stage: b.advance_stage()
 b.recruits=squad
 b.health=5
 b.powers.offers.clear()
 # No knockout or celebration for a boss that was skipped.
 b.cleared_at=-60.0
 b.stage_from=b.time
 b.boss_at=b.time+(1.5 if to_boss else b.wave_length() if stage>0 else b.boss_at-b.time)
 if to_boss: b.obstacle_stage=stage
 knock.stops=true
 sound.reset(b)

# The payout right away, as if the Dreadnought had just fallen.
func dev_chest(rank:int):
 dev_jump(0,true)
 b.showy=true
 b.straight=ENDING
 b.patient=ENDING
 b.recruits=maxi(b.recruits,60)
 b.threats.clear()
 b.head=0
 b.advance_stage()
 b.ranks[-1]=rank
 b.banked=[48210,41870,34450,21980][rank]
 b.wave_score=b.banked
 b.coins=b.PURSE[rank]
 b.coins_won=b.coins
 b.cleared_at=b.time-1.2
 b.stage_from=b.cleared_at+b.GATE_REST+b.rest()+(b.rows()-1)*b.ROW_TIME
 b.boss_at=b.stage_from+b.wave_length()
 b.foes.begin(b.stage_from,b.tune.pace)
 b.belt.traps_from=b.stage_from
 jackpot.cut=0
 jackpot.high=39000

func dev_spawn(what:int):
 var now:float=b.time
 match what:
  0:
   if b.boss>0:
    for i in 60: b.threats.append(115)
   else: dev_raiders=80
  1,2:
   b.dev_foes=true
   var rate:float=b.shot_damage()/b.shot_interval()
   b.foes.enlist(b.Foes.Kind.WALKER if what==1 else b.Foes.Kind.RUNNER,now,roundi(rate*(1.9 if what==1 else .30)),115.0,-1 if what==1 else randi()%3)
  3,4:
   b.obstacle.begin(2 if what==4 else mini(b.stage,1),now,randi())
  12: b.coins=maxi(b.coins,90); b.gate_no=0; b.powers.draw(randi()); b.powers.fair(b.coins,b.stage); b.cleared_at=now-b.rest(); b.stage_from=now+b.GATE_REST; b.boss_at=maxf(b.boss_at,b.stage_from+10)
  13,14,15: b.cores.clear(); b.cores.drop(b,what-13,270,230)
  16,17: b.heavies.join(b,what-16)
  18:
   # They belong to the second army: there they fly in at once.
   if b.stage!=1 or b.boss>0: dev_jump(1,false)
   b.squadrons=true
   b.squadron.wave=b.stage
   b.squadron.flights=0
   b.squadron.due=b.time+1.0
   b.stage_from=minf(b.stage_from,b.time)
  _: dev_pickup(what)

func dev_pickup(what:int):
 # The next one to come into view on the right belt, or the left one.
 for place in [[2,250,420],[0,250,420],[2,120,560],[0,120,560]]:
  var lane:int=place[0]
  var best=null
  var row:=0
  for i in b.belt.tracks[lane].size():
   var item=b.belt.tracks[lane][i]
   if item.y>place[1] and item.y<place[2] and (best==null or item.y<best.y):
    best=item
    row=i
  if best==null: continue
  best.trap=what in [5,6]
  best.deadly=what==6
  best.gem=what==11
  best.blocked=false
  best.effect={5:10,6:10,7:18,8:b.Conveyor.DOUBLE,9:b.Conveyor.HEAL,10:b.Conveyor.POWER,11:24}[what]
  best.broken_at=-10.0
  best.hit_at=-10.0
  b.belt.price(best,lane,row,b.recruits)
  b.sync_targets()
  return

func set_break(value:bool):
 paused=value
 break_menu.open()
 still.visible=value
 still.queue_redraw()
 release_steering()
 feedback.last=0
 queue_redraw()

func release_steering():
 steer_keys.clear()
 fingers.clear()
 steering_touch=-1
 mouse_steering=false
 hold_point=Vector2.INF

func lift_finger(index:int):
 fingers.erase(index)
 if index!=steering_touch: return
 tap_to_move()
 steering_touch=-1
 hold_point=Vector2.INF
 if not fingers.is_empty():
  steering_touch=fingers.keys()[-1]
  hold_point=fingers[steering_touch]

func _notification(what):
 # Releases are never delivered to an unfocused window, even behind Comment.
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT: release_steering()
 # Never keep playing music behind another app or tab.
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT: AudioServer.set_bus_mute(0,true)
 if what==NOTIFICATION_APPLICATION_FOCUS_IN and sound: AudioServer.set_bus_mute(0,sound.muted)
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT and playing and b.result=="" and not paused and not dev.visible and not feedback.modal.visible and not feedback.capturing:
  set_break(true)


func in_3d() -> bool:
 return battlefield != null and battlefield.visible

var display_font:=FontVariation.new()
# Follows the window: how much taller it is than the layout.
func fit_screen():
 Tall.measure(get_viewport())
 position.y=Tall.spare
 for layer in [arcade,feedback]: layer.offset.y=Tall.spare
 for part in [freeze_view.words,last_stand.words]: part.position.y=Tall.spare
 queue_redraw()
 glass_edge.queue_redraw()
 hud.queue_redraw()

func _ready():
 recorder.mark("ready")
 get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP_WIDTH
 get_viewport().size_changed.connect(fit_screen)
 display_font.base_font=ThemeDB.fallback_font
 display_font.variation_embolden=.65
 display_font.variation_transform=Transform2D(Vector2.RIGHT,Vector2(.14,1),Vector2.ZERO)
 if save_records and FileAccess.file_exists("user://level.txt"): level=clampi(int(FileAccess.get_file_as_string("user://level.txt")),0,2)
 records=Records.new(record_path(),level)
 menu.level=level
 var bridge:bool=ProjectSettings.get_setting("bullet_belles/bridge_3d",false)
 # On the page the arcade cabinet comes first, the bridge follows behind it.
 if bridge and OS.has_feature("web") and save_records: stage_parts=JSON.parse_string(FileAccess.get_file_as_string("res://stage/parts.json"))
 elif bridge: build_stage()

 add_child(menu)
 menu.deploy.connect(func(): menu.hide(); select(0); steer(Vector2(270,700),true))
 menu.leveled.connect(choose_level)
 menu.commanders.connect(func(): menu.hide(); select(0))
 add_child(dev)
 dev.chosen.connect(dev_choice)
 add_child(feedback)
 add_child(sound)
 lesson.ready_to_run(save_records)
 last_stand.font=display_font
 add_child(last_stand)
 freeze_view.write=draw_lesson
 add_child(freeze_view)
 add_child(dark_world)
 add_child(attacks)
 add_child(well)
 well.bolts.soft=arcade.soft
 add_child(well.bolts)
 reactions.gunfire.embers=embers
 add_child(embers)
 hud.draw.connect(draw_hud)
 add_child(cutscene)
 cutscene.sound=sound
 add_child(duel_view)
 duel_view.sound=sound
 add_child(glass_edge)
 add_child(hud)
 add_child(call_out)
 still.draw.connect(draw_pause)
 still.hide()
 add_child(still)
 move_child(dev,-1)
 get_tree().physics_frame.connect(wake)
 RenderingServer.frame_post_draw.connect(note_work)
 if save_records and FileAccess.file_exists("user://volume.txt"):
  var kept:=FileAccess.get_file_as_string("user://volume.txt").split_floats(" ")
  if kept.size()==2: sound.set_levels(clampf(kept[0],0,1),clampf(kept[1],0,1))
 if save_records and FileAccess.file_exists("user://tunes.txt"):
  var tunes:=FileAccess.get_file_as_string("user://tunes.txt").split(" ")
  for i in mini(2,tunes.size()):
   if not sound.Tunes.row(tunes[i]).is_empty(): sound.picked[["menu","game"][i]]=tunes[i]
 if save_records and FileAccess.file_exists("user://films.txt"): films=FileAccess.get_file_as_string("user://films.txt")!="0"
 if save_records and FileAccess.file_exists("user://shake.txt"): shake_step=clampi(int(FileAccess.get_file_as_string("user://shake.txt")),0,2)
 arcade.table=arcade.Scores.new("user://scores.json" if save_records else "")
 arcade.sound=func(n,v:=0.0,p:=1.0): sound.play(n,v,p)
 arcade.again.connect(play_again)
 arcade.leveled.connect(choose_level)
 arcade.tuned.connect(func(id): pick_tune("menu",id))
 arcade.tune=func(): return sound.wish("menu")
 arcade.settings.game=self
 arcade.fight_tune=func(): return sound.picked.game
 arcade.fight_tuned.connect(func(id): pick_tune("game",id))
 arcade.tune_late=func(): return not sound.asked.is_empty()
 arcade.hush=func(): sound.cut_off(["vega_pick","nyx_pick"])
 # A phone hides its own bars as well. The browser allows it only on a tap.
 if OS.has_feature("web"):
  var page=JavaScriptBridge.get_interface("belleScreen")
  if page: arcade.slapped.connect(func(): page.full())
 arcade.leave.connect(go_to_menu)
 arcade.comment.connect(func(): feedback.open(self))
 add_child(arcade)
 move_child(feedback,-1)
 cabinet_menu=bridge and save_records
 if cabinet_menu: arcade.open_menu(0,level)
 sound.music("menu")
 fit_screen()
 recorder.mark("built")
 RenderingServer.frame_post_draw.connect(func():
  recorder.mark("drawn")
  stage_from=Engine.get_process_frames()+3,CONNECT_ONE_SHOT)

# The bridge is 1.5 to 3 seconds of loading, and nobody sees it behind the
# cabinet. So its files come one after the other while the menu already stands,
# a few in each picture. Whoever presses start earlier gets the rest at once.
var stage_parts:=[]
var stage_held:=[] # keeps them in memory until the bridge has taken them
var stage_from:=-1
const STAGE_SLICE:=9000 # microseconds of loading in one picture
func fetch_stage(all:=false):
 if stage_parts.is_empty() or not all and (stage_from<0 or Engine.get_process_frames()<stage_from): return
 var began:=Time.get_ticks_usec()
 # A slow device has long pictures anyway, so it takes a bigger bite of each.
 var slice:=maxf(STAGE_SLICE,minf(get_process_delta_time(),.2)*5e5)
 while stage_held.size()<stage_parts.size():
  stage_held.append(load(stage_parts[stage_held.size()]))
  if not all and Time.get_ticks_usec()-began>slice: return
 stage_parts.clear()
 build_stage()
 stage_held.clear()

func build_stage():
 battlefield=load("res://stage/bridge.gd").new()
 add_child(battlefield)
 move_child(battlefield,0)
 quality.apply(get_viewport())
 recorder.mark("stage")

# The ticks at which she got up again, so a recording can be played back.
var continues:=[]
# The camera dives back into the glass, she lies where she fell and gets up. Only then does the battle go on.
var up_for:=-1.0
const LIES:=.55
# Her help comes running while she gets up, and as soon as she stands all of them cheer, before the battle goes on (191).
const THERE:=.10
const CHEERS:=1.92
func gets_up()->float: return (battlefield.film if b.hero==Battle.Hero.VEGA else battlefield.nyx_film).up_time()
func rising_at(seconds:float)->float:
 var film=battlefield.film if b.hero==Battle.Hero.VEGA else battlefield.nyx_film
 if film.drawn(): return maxf(.001,film.FALL_TIME*(1-maxf(0,seconds)/film.up_time()))
 return maxf(.001,film.FALL_TIME*film.up_frame(maxf(0,seconds))/float(film.clips.fall.frames.size()-1)+.0005)
func get_up():
 menu.hide()
 # EASY, MEDIUM and HARD stand on that screen: whoever picks another one goes on with it.
 if b.level!=level: change_level(level)
 b.get_up()
 continues.append(history.size())
 # Her help comes running, nobody stands there from the first moment.
 if battlefield:
  battlefield.coming.clear()
  battlefield.rising.clear()
  battlefield.rejoiced=-1.0
  battlefield.warming_rise=true
  battlefield.eager=true
  battlefield.held_back=Battle.MARCH_SPEED*(LIES+gets_up()+CHEERS)
  var many:int=mini(b.recruits,battlefield.ALLIES_SHOWN)
  for i in many: battlefield.rising[i]=b.time+battlefield.lingered+LIES+gets_up()+THERE-battlefield.LANDS-battlefield.COMES-.10*(1-i/float(many)) # the last one is there when she stands
  battlefield.squad_seen=b.recruits
  battlefield.fallen.clear()
  battlefield.wrecks.settle()
  battlefield.brass.clear() # the shells of her last shots have long rolled away
 # Shots, flashes and the "-1 LIFE" of the last blow do not hang in the air while she gets up.
 knock.reset()
 embers.clear()
 reactions=Reactions.new()
 reactions.gunfire.embers=embers
 reactions.gunfire.density=quality.sparks()
 # The last shot before she fell is not a new one: it came from a squad that is no longer there.
 reactions.last_shot=b.shot_number
 reactions.gunfire.last_shot=b.shot_number
 finish_time=-1
 up_for=0.0
 cabinet_shown=false
 release_steering()
 # Taps from before she fell are forgotten, and she stays where she is.
 for what in ["pick","mark","spot","volley","hornet","hire"]: set("pending_"+what,-1)
 for what in ["boss","skill","orbital","hurry","release"]: set("pending_"+what,false)
 formation.goal=x
 formation.goal_row=formation.row
 sound.seen.result=""
 jolted_at=b.time
 queue_redraw()

func play_again():
 if arcade.resumes and playing and b.result!="" and b.result!="Bridge secured": return get_up()
 menu.hide()
 # While the camera dives into the glass there is time to fetch and unpack it.
 sound.need(sound.wish("battle"))
 select(arcade.hero)
 steer(Vector2(270,700),true)
 # No enemies until she has her weapon and has had a moment with the belts.
 # She starts far back, so the first thing to do is run.
 b.open_run(in_3d())
 if in_3d():
  formation.row=Formation.ROW_LOW
  formation.goal_row=Formation.ROW_LOW

func go_to_menu():
 var who:=selected
 select(0)
 menu.show()
 sound.music("menu")
 if cabinet_menu: arcade.open_menu(who,level,true)

# The game starts on the cabinet. Without the 3D stage the old menu stays.
var cabinet_menu:=false

# Out of coins, or the bridge is won: over to the cabinet, once for each run.
var cabinet_shown:=true
func show_cabinet():
 if cabinet_shown or not in_3d() or not b.fierce or not playing or b.result=="" or finish_time>=0: return
 cabinet_shown=true
 arcade.level=level
 arcade.open(selected,b.score(),b.result=="Bridge secured",not dev_used)

# How strongly the picture shakes: full, low or not at all.
var shake_step:=0
func next_shake():
 sound.play("ui_move",-3)
 shake_step=(shake_step+1)%3
 if save_records: FileAccess.open("user://shake.txt",FileAccess.WRITE).store_string(str(shake_step))
 queue_redraw()

# His own track, for the cabinet or for the fights. Empty: the game chooses.
func pick_tune(place:String,id:String):
 sound.pick(place,id)
 if save_records: FileAccess.open("user://tunes.txt",FileAccess.WRITE).store_string(sound.picked.menu+" "+sound.picked.game)

func set_volume(for_music:bool,value:float):
 if for_music: sound.set_levels(value,sound.effect_level)
 else: sound.set_levels(sound.music_level,value)
 if save_records: FileAccess.open("user://volume.txt",FileAccess.WRITE).store_string("%.2f %.2f"%[sound.music_level,sound.effect_level])

# The films between the waves can be left out.
var films:=true
func toggle_films():
 sound.play("ui_move",-3)
 films=not films
 if save_records: FileAccess.open("user://films.txt",FileAccess.WRITE).store_string(str(int(films)))

# A new difficulty in the middle of a run counts at once. The recording keeps
# when it changed, so the run can still be played back.
var level_changes:=[]
var first_level:=1
func change_level(value:int):
 choose_level(value)
 if not playing: return
 if level_changes.is_empty(): first_level=b.level
 b.change_level(level)
 level_changes.append([history.size(),level])

const VICTORY_TIME:=6.8
const BREACH_TIME:=1.1
var finish_time:=-1.0

# How long scripts and draw calls took in the last frame.
var woke_us:=0
var woke_frame:=-1
var busy_us:=0
func wake():
 if woke_frame==Engine.get_process_frames(): return
 woke_frame=Engine.get_process_frames()
 woke_us=Time.get_ticks_usec()
func note_work(): busy_us=Time.get_ticks_usec()-woke_us if woke_us>0 else 0

var prime_wait:=0.0
var piece_wait:=.30 # the first piece at once
func _process(_dt):
 fetch_stage()
 if paused: still.queue_redraw()
 # The menu redraws its own canvas. Advance the hidden 3D warmup too.
 if menu.visible and battlefield and battlefield.warm_frames>=0: queue_redraw()
 if finish_time>=0 and not dev.visible and not feedback.modal.visible and not feedback.capturing:
  finish_time+=_dt
  var duration:float=VICTORY_TIME if b.result=="Bridge secured" else (last_stand.TIME if in_3d() else BREACH_TIME)
  if finish_time>=duration: finish_time=-1
  queue_redraw()
 if battlefield and (up_for>=0 or finish_time>=0) and not paused and not dev.visible and not feedback.modal.visible: battlefield.idle+=_dt
 if up_for>=0 and not paused and not dev.visible and not feedback.modal.visible:
  var was:=up_for
  up_for+=_dt
  battlefield.lingered+=_dt
  battlefield.held_back=Battle.MARCH_SPEED*maxf(0,LIES+gets_up()+CHEERS-up_for)
  if was<LIES+gets_up()+THERE and up_for>=LIES+gets_up()+THERE:
   battlefield.rejoice()
   sound.hooray()
  if up_for>=LIES+gets_up()+CHEERS:
   up_for=-1.0
  queue_redraw()
 cutscene.wait(paused or dev.visible or feedback.modal.visible)
 cutscene.advance(_dt)
 duel_view.wait(paused or dev.visible or feedback.modal.visible)
 duel_view.advance(b if playing else null,_dt)
 press_time+=_dt
 show_cabinet()
 # Her countdown waits while a comment is being written.
 arcade.set_process(not feedback.modal.visible and not feedback.capturing)
 sound.hall=arcade.show in [arcade.Show.MENU,arcade.Show.BOARD,arcade.Show.CONTINUE]
 # The first sound of every run is ready before anybody can press anything.
 if in_3d() and not sound.streams.has("ui_move"): sound.sample("ui_move")
 # While the cabinet stands still, Vega's pictures come in one by one, and then the world around the gate.
 if arcade.show==arcade.Show.MENU and arcade.press_at<0 and in_3d():
  # In between, one sound at a time, or it would be unpacked in the middle of a fight.
  prime_wait+=_dt
  if prime_wait>.15 and OS.has_feature("web"):
   prime_wait=0
   sound.prime(arcade.hero)
  piece_wait+=_dt
  if piece_wait>.30 and battlefield.warm_frames<0:
   piece_wait=0
   var hers:RefCounted=battlefield.film if arcade.hero==0 else battlefield.nyx_film
   if (hers==null or not hers.fetch_piece()) and battlefield.alive: battlefield.wake_world()
 # While the countdown runs, the drawings of her getting up come in the same way.
 if arcade.goes_on and arcade.show==arcade.Show.CONTINUE and in_3d():
  battlefield.warming_rise=true
  piece_wait+=_dt
  if piece_wait>.12:
   piece_wait=0
   if not (battlefield.film if arcade.hero==0 else battlefield.nyx_film).fetch_rise():
    battlefield.bind_party(true)
 elif battlefield and battlefield.warming_rise and up_for<0:
  # The countdown expired, or she finished getting up. A dive starts get_up synchronously.
  battlefield.warming_rise=false
  for each in [battlefield.film,battlefield.nyx_film]: each.drop_rise()
  battlefield.bind_party(battlefield.cheering)
 if playing and b.result=="" and not paused and not dev.visible and not feedback.modal.visible and not feedback.capturing:
  feedback.frame(b)
  if recorder.wanted() and in_3d(): recorder.frame(self)
  if in_3d() and not speed_test.on and quality.frame(_dt,busy_us/1e6):
   quality.apply(get_viewport())
   reactions.gunfire.density=quality.sparks()
   if quality.still or quality.step>=quality.STILL: battlefield.still_world()
 else:
  recorder.rest()
  # A fight that is over is a calm moment to hand the rest over.
  if recorder.many>120 and recorder.test=="" and recorder.wanted(): recorder.hand_over(self)

var selected := 0
var level:int=Battle.Level.MEDIUM
const LEVEL_TINT:=[Color("7ee6a1"),GOLD,RED]
static func level_chip(i:int,top:float)->Rect2: return Rect2(31+162*i,top,154,46)

func choose_level(value:int):
 level=clampi(value,0,2)
 menu.level=level
 menu.queue_redraw()
 records=Records.new(record_path(),level)
 if save_records:
  var file:=FileAccess.open("user://level.txt",FileAccess.WRITE)
  if file: file.store_string(str(level))
 if not playing: b.set_level(level)
 queue_redraw()

func record_path()->String: return "user://three-wave-times.json" if save_records else ""

const PILOTS = Records.PILOTS
const SKILLS = ["OVERDRIVE", "BLACK HOLE"]
const VIOLET = Color("d6acff")

func select(index: int):
 fetch_stage(true)
 finish_time=-1
 selected = index
 b = Battle.new(selected,battlefield!=null)
 b.set_level(level)
 b.second_wind=b.fierce
 b.hive=b.fierce
 b.yard=b.fierce
 b.shop=b.fierce
 b.guns=b.fierce
 b.drops=b.fierce
 b.fair=b.fierce
 b.bites=b.fierce
 b.swift=b.fierce
 b.payout=b.fierce
 b.brews=b.fierce
 b.wears=b.fierce
 b.rally=b.fierce
 b.walks_in=b.fierce
 b.warded=b.fierce
 b.elites=b.fierce
 b.showy=b.fierce
 b.keen=b.fierce and KEEN_ON
 b.solid=b.keen and SOLID_ON
 b.fairer=b.fierce
 b.straight=b.fierce and ENDING
 b.patient=b.straight
 b.sparing=b.fierce
 b.orderly=b.fierce
 b.punctual=b.fierce
 b.taps_boss=b.fierce
 b.slow=b.fierce
 b.late_gates=b.fierce
 b.one_ward=b.fierce
 b.grabs=b.fierce
 b.duels=b.fierce
 b.mild=b.fierce
 b.squadrons=b.fierce
 b.hires=b.fierce
 b.step_back=b.fierce
 b.unbeaten=dev.no_defeat
 b.invincible=dev.invincible
 playing = false
 x = 270
 queue_redraw()

const Tunes=preload("res://src/tunes.gd")
var loom:=0
const Formation=preload("res://src/formation.gd")
var formation=Formation.new()
var x := 270.0

func _physics_process(dt):
 if playing and b.result=="" and not paused and not dev.visible and not feedback.modal.visible and not feedback.capturing:
  # The lesson and hit-stop skip battle ticks, so recordings are unaffected.
  if lesson.skips():
   if lesson.advance(dt): sound.play("blip",-9,1.0,.04)
   queue_redraw()
   return
  if up_for>=0: return
  if knock.hold>0:
   knock.hold-=1
   queue_redraw()
   return
  # The last boss comes out: the battle ticks once in three pictures, he himself
  # moves on in between. Skipped ticks leave recordings unaffected.
  if Tunes.looms(b):
   loom=(loom+1)%Tunes.SLOWNESS
   if battlefield: battlefield.between=loom/60.0/Tunes.SLOWNESS
   if loom!=0:
    queue_redraw()
    return
  elif battlefield: battlefield.between=0.0
  # The last blow has landed, now the film. It is presentation only: the
  # battle just waits, so recordings are unaffected.
  if films and b.fierce and b.stage==0 and b.boss>0: cutscene.fetch(selected)
  if dev_finish and b.boss>0 and (not films or cutscene.has(selected) or b.time-b.boss_at>8): b.boss=1
  if film_due and b.time-b.cleared_at>=.15:
   film_due=false
   if films and cutscene.has(selected):
    knockout.filmed=true
    release_steering()
    cutscene.start(selected)
  if cutscene.holds(): return
  speed_test.tick(self)
  if battlefield:
   if not steer_keys.is_empty():
    var climb:=int(steer_keys.has(KEY_DOWN) or steer_keys.has(KEY_S))-int(steer_keys.has(KEY_UP) or steer_keys.has(KEY_W))
    if climb!=0: formation.goal_row=clampf(formation.row+climb*12,Formation.ROW_TOP,Formation.ROW_LOW)
    elif not drag_live: formation.goal_row=formation.row
    var direction:=int(steer_keys.has(KEY_RIGHT) or steer_keys.has(KEY_D))-int(steer_keys.has(KEY_LEFT) or steer_keys.has(KEY_A))
    formation.goal=roundf(clampf(x+direction*Formation.RUN_SPEED*dt,Formation.MIN_X,Formation.MAX_X))
    b.lane=0 if formation.goal<138 else 2 if formation.goal>402 else 1
   if b.at_chest():
    # The chest is the show: she runs to the middle and stays there, the picture stands straight (Stephen, 199).
    release_steering()
    formation.goal=270
    formation.goal_row=Formation.HOME
    b.lane=1
   if b.aiming():
    # She takes her stand in the middle, right in front of him.
    release_steering()
    formation.goal=270
    formation.goal_row=clampf(formation.row,700,760)
    b.lane=1
   var goal:=roundi(formation.goal)
   run_goals.append(goal&255)
   run_goals.append(goal>>8)
   row_goals.append(roundi(formation.goal_row)-600)
  # Tapped while the boss walks in: kept, and fired as soon as he stands (205).
  if pending_skill and b.charge<1: pending_skill=false
  var fires:=pending_skill and not b.boss_enters()
  history.append(48+b.lane+(3 if fires else 0)+(12 if pending_orbital else 0))
  if fires: b.activate()
  if pending_orbital: b.orbital()
  if fires: pending_skill=false
  pending_orbital=false
  if b.hazards: b.stand_x=x
  if dev_raiders>0:
   dev_raiders-=1
   b.wave+=1
  if battlefield: b.stand_y=formation.row
  if battlefield:
   b.goal_x=clampf(formation.goal,Formation.MIN_X,Formation.MAX_X)
   # A tap is stored as the place in the line of active enemies, from one.
   var place:=0
   for k in b.foes.active.size():
    if b.foes.active[k].id==pending_mark: place=k+1
   if place==0 and pending_pick>=0: place=pending_pick+1
   var picked:=place>Battle.PICK and place<=Battle.RELEASE
   if place==0 and pending_release: place=Battle.RELEASE+1
   if pending_spot>=0: place=Battle.PLACES+pending_spot+1
   if pending_volley>=0: place=b.heavies.TAP+pending_volley+1
   if pending_hornet>=0: place=b.squadron.TAP+pending_hornet+1
   if pending_hire>=0: place=b.barracks.TAP+pending_hire+1
   pending_hire=-1
   pending_hornet=-1
   if pending_hurry: place=Battle.HURRY+1
   if pending_boss and b.boss>0 and place==0:
    place=Battle.BOSS_TAP+1
    pending_boss=false
   pending_hurry=false
   pending_spot=-1
   pending_volley=-1
   pending_mark=-1
   pending_release=false
   pending_pick=-1
   taps.append(place)
   if place>Battle.PLACES and place<=Battle.RELEASE:
    var had:int=b.cracks
    b.mark(place-1)
    if b.cracks>had: shoot_spot()
   elif place==Battle.HURRY+1: b.mark(place-1)
   elif place==Battle.BOSS_TAP+1:
    b.mark(place-1)
    boss_locked_at=b.time
    sound.play("lock",-1,.85)
   elif place==b.heavies.TAP+1 or place==b.heavies.TAP+2: b.mark(place-1)
   elif b.hires and place>b.barracks.TAP and place<=b.barracks.TAP+3:
    var had:Array=b.barracks.bought.duplicate()
    b.mark(place-1)
    if b.barracks.bought!=had:
     sound.play("cheering",-5,1.1)
     sound.play("lock",-3,1.4)
    elif place==b.barracks.TAP+3: sound.play("ui_move",-6,.9)
    else: sound.play("ui_back",-6,.8)
   elif b.squadrons and place>b.squadron.TAP and place<=b.squadron.TAP+5: b.mark(place-1)
   elif place>0:
    b.mark(place-1)
    var chosen=b.marked_foe()
    switched_back=b.marked<0 and not picked
    # Runners come often: no big words for them.
    if not picked and (chosen==null or Battle.hangs_back(chosen)): switched_at=b.time
    if picked: sound.play("ui_pick",-9,1.25)
    elif switched_back:
     sound.play("lock",-1,.72)
     sound.play("gate",-13,1.5)
    else: sound.play("lock",-3)
  var old_health = b.health
  var old_cache = b.cache_number
  b.tick(dt)
  sound.listen(b)
  if in_3d() and b.fierce and not lesson.done and lesson.phase==lesson.OFF: watch_for_lesson()
  check_milestone()
  if in_3d(): check_max()
  if in_3d():
   slams.tick(b)
   if b.casualties>0 or b.wounds>0: throw_soldiers()
   if in_3d() and b.fierce and b.boss>0: fling_soldiers()
  if b.wounds: jolted_at=b.time
  if in_3d() and b.fierce and knock.stops and b.stage>0 and b.time-b.cleared_at<.001:
   knock.hold=knockout.HOLD
   knockout.filmed=false
   battlefield.get_ready(selected)
   jackpot.cut=0
   jackpot.high=0
   for row in arcade.table.rows: if row[2]: jackpot.high=maxi(jackpot.high,row[1])
   film_due=b.stage==1
   dev_finish=false
  if b.time-b.cleared_at>=4.14 and b.time-b.cleared_at<4.16 and b.stage>0: jolted_at=b.time
  if b.result!="":
   if b.result=="Bridge secured" and not dev_used: records.record(selected,history.size(),b.boss_entry)
   finish_time=0
   release_steering()
  if b.opened and (b.belt.last_hit.effect==Battle.Conveyor.DOUBLE if b.belt else old_cache==1) and b.gained>0 and not learned_double:
   learned_double=true
   returning_from_double=true
  if b.lane==1: returning_from_double=false
  if guiding:
   if b.time>=16: guiding=false
   elif b.fired_lane==1 and b.impact_count>0 and b.flash>0 and b.firing_squad>0:
    if defended_at<0: defended_at=b.time
    if b.cache_number>0: guiding=false
  portrait.update(b,old_health,old_cache)
  reactions.tick(b)
  x = formation.run(x,dt) if battlefield else Formation.advance(x,b.lane,dt)
  if battlefield:
   formation.goal_row=roundf(formation.goal_row)
   formation.step(dt,b.nearest_row())
   if b.entering():
    # From below the picture up to her mark, slower as she arrives.
    var in_step:=clampf(b.prologue/Battle.WALK_IN,0,1)
    formation.row=lerpf(985,ENTRANCE_ROW,1-pow(1-in_step,1.7))
    formation.goal_row=ENTRANCE_ROW
   formation.row=b.pulled(formation.row)
  if battlefield:
   battlefield.follow(x,dt)
  if b.recruits<b.cap():
   formation.belt_stop=-1
  elif formation.belt_stop<0:
   formation.belt_stop=b.time
  formation.follow(x,b.recruits)
  reactions.capture(b,x,formation)
  if battlefield: reactions.gunfire.capture(b,x,battlefield)
  # He is beaten: her gun falls silent at once, or the last blow would hold its
  # muzzle flash on the screen.
  var beaten:bool=b.hushed() or b.result!="" or b.stage>0 and b.time-b.cleared_at<1
  if beaten and not was_beaten: embers.clear()
  was_beaten=beaten
  queue_redraw()

# The lesson waits for the first shell to land while its walker still stands.
func watch_for_lesson():
 if b.boss>0: return
 var landed:=false
 for event in b.foes.blasts:
  # Let the hit and its numbers play out first.
  if event.kind==0 and b.time-event.at>1.05: landed=true
 if not landed: return
 for foe in b.foes.active:
  if Battle.hangs_back(foe) and foe.y>=200:
   lesson.begin(foe.id,touch_seen)
   sound.freeze()
   return

# The instant a boss blow lands, whoever stands there goes flying.
func fling_soldiers():
 mow()
 var blasts:=[]
 var each:=3
 var spot:=func(x:float,y:float,reach:float,wait:=0.0): blasts.append([battlefield.on_glass(battlefield.actor_world(x,y)),reach,wait])
 if b.special and b.special_on:
  for shot in b.special.shots:
   if shot.blown==b.time:
    each=7
    spot.call(shot.center.x,shot.center.y,230.0)
  if b.special.kind=="twins" and b.special.phase==1 and b.special.ticks_left%13==0:
   # Whoever a roaming beam runs into goes up.
   each=1 if b.special_at!=b.time else 3
   for zone in b.special.zones: spot.call(zone.center.x,zone.center.y+8,105.0 if each==1 else 170.0)
  elif b.special_at==b.time and b.special.kind!="volley":
   for zone in b.special.zones:
    if b.special.kind=="plunge":
     each=5
     for k in 3: spot.call(zone.center.x+(k-1)*70,zone.center.y,230.0,absf(k-1)*.03)
    elif zone.has("center"): spot.call(zone.center.x,zone.center.y,150.0)
    elif b.special.kind=="laser":
     # They go up one after another as the beam runs by.
     each=1
     for k in 16: spot.call(lerpf(20,520,(k+.5)/16) if not b.special.keen else lerpf(b.special.hunt_from,b.special.hunt_to,(k+.5)/16),770,210.0,(k+.5)/16*b.special.ticks_left/60.0)
    elif b.special.kind=="sweep":
     # He mows them from one side to the other.
     each=1
     for k in 14: spot.call(lerpf(24,516,(k+.5)/14),735,170.0,b.mows().x+b.mows().y*(k+.5)/14)
    elif b.special.kind=="blades":
     each=2
     for k in 4: spot.call(zone.rect.get_center().x,660+k*42.0,150.0,k*.14)
    elif b.special.kind=="blast":
     each=2
     for k in 8: spot.call(zone.rect.position.x+zone.rect.size.x*(k%4+.5)/4,690+40*(k/4),160.0,k*.04)
    elif b.special.kind=="ram":
     each=6
     for k in 3: spot.call(zone.rect.get_center().x+(k-1)*60,725,240.0,absf(k-1)*.04)
    elif b.special.kind in ["chop","charge"]:
     var middle:float=zone.rect.get_center().x
     if battlefield.sword.lands:
      # Down the lane under the blade, or outward from his feet, nearest first.
      each=3
      for k in 5:
       if b.special.kind=="chop": spot.call(middle,690+k*32.0,150.0,.12+k*.03)
       else: spot.call(middle+(k-2)*44,700+absi(k-2)*24.0,150.0,.07+absi(k-2)*.04)
      continue
     each=1 if b.special.kind=="charge" else 2
     for k in 3: spot.call(zone.rect.get_center().x,700+k*36.0,200.0,k*.03)
    elif zone.has("rect"): spot.call(zone.rect.get_center().x,745,240.0)
 elif b.last_strike==b.time:
  match b.stage:
   Battle.Boss.DREADNOUGHT:
    each=9
    spot.call(b.last_mark,b.mark_y,250.0)
   Battle.Boss.HIVE_QUEEN:
    each=4
    for k in 3: spot.call([92.0,270.0,448.0][b.strike_lane]+(k-1)*70,745,190.0,k*.05)
   Battle.Boss.THRESHER:
    each=2
    for k in 9:
     var x:=30+k*60.0
     if absf(x-b.gap_x)>b.GAP_HALF+20: spot.call(x,745,150.0,absf(x-b.gap_x)*.0006)
 if blasts.is_empty(): return
 var old:int=knock.bodies.size()
 knock.fling(blasts,b.time,battlefield.ally_spots(b.recruits),each)
 if knock.bodies.size()!=old: hide_thrown()

func hide_thrown():
 for body in knock.bodies:
  # Those from the blow before are still in this list. They must not count as back any sooner for that.
  battlefield.fallen[body.slot]=maxf(battlefield.fallen.get(body.slot,-INF),body.at+battlefield.REFILL+.75)
  if not body.place.is_finite():
   body.place=battlefield.ally_place(body.slot)
   if body.slot<battlefield.veil.size(): body.faint=battlefield.veil[body.slot]

const RISES:=2.26 # seconds after the lost duel
func mow():
 knock.mowing=b.swords() and b.special and b.special.kind=="sweep" and b.special_on
 knock.mow_from=b.mows().x
 if battlefield: knock.her=battlefield.on_glass(battlefield.hero.position)
 knock.mow_time=b.mows().y
func throw_soldiers():
 var before:int=b.recruits+b.casualties
 mow()
 knock.dodged=b.evaded_at==b.time or knock.dodged and b.time-knock.at<knock.MERGE
 var hit:Vector2=battlefield.on_glass(battlefield.actor_world(clampf(b.hit_x,40,500),745))
 if b.trap_hit==b.time and b.wounds==0: knock.stung_at=b.time
 knock.strike(b.casualties,b.casualties/float(maxi(1,before)),b.time,battlefield.ally_spots(before),hit,b.wounds>0)
 knock.hero_at=Vector2(battlefield.actor_x(x,formation.row),formation.row-171)
 hide_thrown()

# Trauma-style shake: squared falloff from the hits that matter. Strikes and
# the boss are heavy, a breach is a jolt, Overdrive only hums.
func shake_at(seconds:float)->Vector2:
 var trauma:=0.0
 for event in b.foes.blasts:
  var ago:float=seconds-event.at
  if ago>=0 and ago<.5: trauma=maxf(trauma,(.85 if event.hurt and knock.direct else .28)*(1-ago/.5))
 var strike:float=seconds-b.orbital_at-Battle.ORBITAL_TIME
 if strike>=0 and strike<.7: trauma=maxf(trauma,1-strike/.7)
 if b.showy and b.chest_age()>=b.CHEST_LANDS:
  # It lands, it jolts, it bursts open.
  var chest:float=b.chest_age()
  for hit in [[b.CHEST_LANDS,.95,.45],[b.CHEST_OPENS+.05,.25,.2],[b.CHEST_OPENS+.33,.35,.2],[b.CHEST_OPENS+.62,.5,.25],[jackpot.lid_at(b),.9,.5],[jackpot.stop_at(b)+.18,.7,.4]]:
   if chest>=hit[0] and chest<hit[0]+hit[2]: trauma=maxf(trauma,hit[1]*(1-(chest-hit[0])/hit[2]))
 if b.shop and not b.showy and b.stage>0 and not b.ranks.is_empty():
  # The gold rattles the bridge, then it goes off.
  var show:float=jackpot.shown(b)
  if show>=jackpot.HIT and show<jackpot.BURST: trauma=maxf(trauma,.55*jackpot.power(b)*(show-jackpot.HIT)/(jackpot.BURST-jackpot.HIT))
  elif show>=jackpot.BURST and show<jackpot.BURST+.8: trauma=maxf(trauma,(.25+.7*jackpot.power(b))*(1-(show-jackpot.BURST)/.8))
 var slam:float=seconds-marked_at-MARK_FALL
 trauma=maxf(trauma,maxf(slams.force(seconds),knock.force(seconds)))
 # He comes down on his knee, and he stamps when he gets up.
 if b.beaten_back():
  var knee:float=b.time-b.ward_at
  trauma=maxf(trauma,.9*(1-knee/.5))
  if knee>=RISES: trauma=maxf(trauma,.55*(1-(knee-RISES)/.4))
 # A trap she shot shakes the picture a little (Stephen, December 31).
 var sting:float=seconds-knock.stung_at
 if sting>=0 and sting<.42: trauma=maxf(trauma,.72*(1-sting/.42))
 if slam>=0 and slam<.45: trauma=maxf(trauma,.95*(1-slam/.45))
 for hit in [[b.last_strike,.55,1.0 if b.last_dodge!=b.last_strike else .35],[b.boss_at+.72 if b.boss>0 and (not b.fierce or b.go_soon) else -10.0,.6,.85],[jolted_at,.28,.42]]:
  var age:float=seconds-hit[0]
  if age>=0 and age<hit[1]: trauma=maxf(trauma,hit[2]*(1-age/hit[1]))
 if Tunes.looms(b):
  # The bridge feels each step, and the roar.
  var steps:Array=Tunes.STEPS[b.stage]
  var looked:float=Tunes.looked(b,seconds-b.time)
  for n in steps.size():
   var fell:float=looked-steps[n]
   if fell>=0 and fell<.5 and b.stage!=Battle.Boss.HIVE_QUEEN: trauma=maxf(trauma,(.34+.09*n)*(1-fell/.5))
  var roar:float=looked-steps[-1]-.3
  if roar>0: trauma=maxf(trauma,.42*smoothstep(0,.4,roar))
 if in_3d() and battlefield.sword.lands and b.special and b.swords() and b.special.kind in ["chop","charge"]:
  var hit:float=seconds-b.special_at
  if hit>=0 and hit<.5: trauma=maxf(trauma,1-hit/.5)
 if b.special and b.sky():
  # Her landing cracks the bridge, the drones make it hum.
  var hit:float=seconds-b.special_at
  if b.special.kind=="plunge" and hit>=0 and hit<1.1: trauma=maxf(trauma,1-hit/1.1)
  if b.special.kind=="rain" and hit>=0 and hit<.5: trauma=maxf(trauma,.5*(1-hit/.5))
  if b.special.kind=="stings" and b.special_on and b.special.phase==1: trauma=maxf(trauma,.36)
 if b.special and b.works():
  # The saws rattle, the furnace roars, his ram shakes everything.
  var hit:float=seconds-b.special_at
  if b.special.kind=="blades" and hit>=-.3 and hit<1.1: trauma=maxf(trauma,.45*(1-maxf(0,hit)/1.1))
  if b.special.kind=="blast" and b.special_on and b.special.phase==1: trauma=maxf(trauma,maxf(.34,.8*(1-hit/.5)))
  if b.special.kind=="ram" and hit>=0 and hit<1.0: trauma=maxf(trauma,1-hit)
 if b.special and b.fierce and b.stage==0:
  # His shells jolt the bridge as they land, the beam makes it tremble.
  var since:float=seconds-b.special_at
  if b.special.kind=="missiles" and since>=0 and since<.8: trauma=maxf(trauma,.95*(1-since/.8))
  if b.special.kind=="twins" and b.special_on and b.special.phase==1: trauma=maxf(trauma,maxf(.22,.65*(1-since/.4)))
  if b.special.kind=="laser" and b.special_on and b.special.phase==1: trauma=maxf(trauma,maxf(.42,.95*(1-since/.5)))
  for shot in b.special.shots:
   var ago:float=seconds-shot.blown
   if shot.blown>0 and ago>=0 and ago<.55: trauma=maxf(trauma,.80*(1-ago/.55))
 var crossed:float=b.time-b.picked_at
 if crossed>=0 and crossed<.5: trauma=maxf(trauma,.8*(1-crossed/.5))
 if finish_time>=0 and b.result=="Bridge secured": trauma=maxf(trauma,knockout.shake(finish_time) if b.fierce else 1-finish_time/.8)
 if b.hero==Battle.Hero.VEGA and b.boost>0: trauma=maxf(trauma,.24)
 if b.brewing(): trauma=maxf(trauma,.30*pow((b.time-b.brew_at)/b.WELL_BREW,3))
 if b.well_open(): trauma=maxf(trauma,maxf(.30*well.opening(b),.45*exp(-(b.time-b.well_at)*9)))
 if b.time-b.blast_at>=0 and b.time-b.blast_at<.7: trauma=maxf(trauma,1-(b.time-b.blast_at)/.7)
 var cleared:float=seconds-b.cleared_at
 if b.fierce and b.stage>0 and cleared<3: trauma=maxf(trauma,knockout.shake(cleared))
 elif cleared>=0 and cleared<.9: trauma=maxf(trauma,1-cleared/.9)
 # Her fall stops the game clock, and with it every fade above. The picture
 # calms down by itself while she sinks to the ground.
 if b.result!="" and b.result!="Bridge secured": trauma*=1-smoothstep(.15,CALM_AFTER,finish_time if finish_time>=0 else CALM_AFTER)
 var clock:=seconds+maxf(0,finish_time)
 return Vector2(sin(clock*71)+.5*sin(clock*113+1),cos(clock*83)+.5*sin(clock*127))*8*trauma*trauma*[1.0,.4,0.0][shake_step]

const CALM_AFTER:=1.1
var jolted_at:=-10.0

const DEPLOY=Rect2(31,662,478,76)

# A preparation target, not a requirement. A clear lane gives ~18 seconds
# of boss fire, enough for 200 allies with either commander and no skill.
const BOSS_GOAL:=200

func loss_detail()->String:
 if b.result=="Boss broke through": return "%s   %d HP left"%[Battle.BOSS_NAMES[b.stage].capitalize(),int(b.boss)]
 return "%d drones crossed   /   0 HP left"%b.passed

func run_tip()->String:
 if b.result=="Bridge secured":
  if b.full() and b.rails<Battle.MAX_RAILS:
   return "Charge both sides for +30% boss damage."
  return "Try the other commander for a new challenge."
 if b.result=="Boss broke through" and b.aim_lane()!=1:
  return "Hold center to fire at the boss."
 if b.result=="Boss broke through" and b.hero==Battle.Hero.NYX:
  if b.charge>=1 or (b.push_time>=b.boss_at and b.boss_push<Battle.PUSH_LIMIT):
   return "Save the Black Hole for when the boss is close."
 if b.result=="Boss broke through" and b.cache_number>=2 and b.recruits<BOSS_GOAL:
  return "Aim for %d recruits before the boss."%BOSS_GOAL
 if b.charge>=1:
  return "Use %s when the line is under pressure."%SKILLS[selected].capitalize()
 if b.result=="Boss broke through":
  return "Face the boss in the center lane."
 if b.lane!=1: return "Return to center before the line breaks."
 if not b.kills:
  return "Move to the center when enemies approach."
 if not b.cache_number:
  return "Build a squad on the left, then shoot the cache."
 return "Switch to center at the two-second warning."

# Her shot at a weak spot, and one from each side of the squad. The world runs
# slowly, so the rounds get a short way in battle time.
func shoot_spot():
 var to:Vector2=battlefield.spot_on_glass(b.last_spot)
 var from:=[battlefield.muzzle_world(x,b.hero)]
 for k in mini(b.recruits,4): if not battlefield.absent(k): from.append(battlefield.ally_muzzle_world(k))
 for k in from.size():
  reactions.gunfire.serial+=1
  var nyx:bool=b.hero==Battle.Hero.NYX
  embers.fire(battlefield.on_glass(from[k]),to,b.time+k*.002,.013,reactions.gunfire.serial,(embers.Style.LEAD_PLASMA if nyx else embers.Style.LEAD) if k==0 else (embers.Style.PLASMA if nyx else embers.Style.SQUAD),1.1,Color("c77dff") if nyx else Color("ffc93c"),false)

const ENTRANCE_ROW:=752.0
func steer(pos: Vector2, pressed: bool):
 # While she walks in and says her line, she is not listening yet.
 if b and b.entering(): return
 # Time stands almost still: every tap is a shot at a weak spot.
 if b and b.aiming() and playing:
  if pressed:
   if b.duels:
    # A tap beside a target costs nothing.
    pending_spot=maxi(pending_spot,duel_view.spot_at(pos))
    return
   var spot:int=battlefield.spot_at(b,pos)
   if spot>=0: pending_spot=spot
   else: sound.play("ui_back",-12,1.5)
  return
 if pressed:
  drag_from=pos.y
  drag_row=formation.goal_row
 if not playing or b.result != "":
  if pressed:
   if battlefield and not playing:
    for i in 3:
     if level_chip(i,752).has_point(pos):
      choose_level(i)
      return
   if not DEPLOY.has_point(pos):
    for i in 2:
     if Rect2(31+248*i,305,230,345).has_point(pos): select(i)
    return
   begin_run()
  return
 # The ability strip only reacts to a press. A drag that began on the
 # playfield keeps steering when the thumb slides over it.
 # A tap on the racing score sets it off at once.
 if pressed and b.showy and b.chest_age()>(3.5 if b.straight else 3.2) and b.chest_age()<jackpot.stop_at(b) and pos.y>90 and pos.y<590 and absf(pos.x-270)<190:
  pending_hurry=true
  return
 if pressed and b.shop and not b.showy and b.stage>0 and pos.y>190 and pos.y<400 and jackpot.shown(b)>jackpot.RUN+.3 and jackpot.shown(b)<jackpot.BURST:
  jackpot.skip(b)
  return
 if in_3d() and b.barracks.open(b):
  if pressed: pending_hire=barracks_view.hit(b,pos)
  hold_point=pos
  return
 if in_3d() and pressed and b.elites and barracks_view.volley_at(b,pos)>=0:
  if b.heavies.ready(barracks_view.volley_at(b,pos)): pending_volley=barracks_view.volley_at(b,pos)
  hold_point=pos
  return
 if in_3d() and pressed and b.squadrons:
  var i:=hornet_at(pos)
  if i>=0:
   pending_hornet=i
   hold_point=pos
   return
 if in_3d() and pressed:
  var foe=walker_at(pos)
  if foe:
   pending_mark=foe.id
   tapped_at=battlefield.foe_screen(foe)
   hold_point=pos
   # She runs onto his lane by herself.
   if not Battle.hangs_back(foe):
    steer_keys.clear()
    formation.goal=roundf(clampf(Battle.Foes.lane_at(foe.x),Formation.MIN_X,Formation.MAX_X))
    b.lane=1
    drag_live=false
   if lesson.phase!=lesson.OFF:
    lesson.finish(save_records)
    sound.thaw()
   return
 if in_3d() and pressed and on_the_boss(pos):
  pending_boss=true
  tapped_at=battlefield.boss_focus
  hold_point=pos
  return
 if in_3d() and pressed and b.marked>=0 and lesson.phase==lesson.OFF and front_tap(pos):
  # The tap calls everyone back. On a pickup it also sends fire there.
  pending_release=true
  tapped_at=pos
  if pickup_lane_at(pos)<0:
   hold_point=pos
   return
 # While time is frozen, only the answer to the lesson counts.
 if lesson.phase==lesson.FROZEN:
  if pressed and lesson.typed<lesson.letters: lesson.clock=1e3
  return
 if pressed and in_3d() and b.powers.strikes>0 and ORBITAL_BUTTON.has_point(pos):
  pending_orbital=true
  return
 if pressed and pos.y>=866:
  pending_skill=true
  return
 if pressed: hold_point=Vector2.INF
 elif hold_point.is_finite():
  if pos.distance_to(hold_point)<WOBBLE: return
  hold_point=Vector2.INF
 if battlefield:
  steer_keys.clear()
  # Up and down follows the drag itself, so any resting height works.
  drag_live=not pressed
  if not pressed and b.fierce:
   var pull:=pos.y-drag_from
   formation.goal_row=roundf(clampf(drag_row+signf(pull)*maxf(0,absf(pull)-DRAG_SLACK),Formation.ROW_TOP,Formation.ROW_LOW))
  var aim_x:float=pos.x
  # The lower screen is a fixed steering surface even as the camera travels.
  formation.goal=roundf(clampf(aim_x,Formation.MIN_X,Formation.MAX_X))
 if in_3d():
  if choosing_gate():
   var gate:=gate_at(pos) if pressed or pos.y<216 else -1
   if gate>=0:
    b.lane=gate
    formation.goal=270+(gate-1)*Formation.REACH
    hold_point=pos
    return
  var side:=pickup_lane_at(pos) if pressed and pos.y<625 and not choosing_gate() else -1
  if side>=0:
   if tapped_row>=0:
    pending_pick=Battle.PICK+side/2*Battle.PICK_ROW+tapped_row
    tapped_at=pos
   formation.goal=Formation.MIN_X if side==0 else Formation.MAX_X
   b.lane=side
   hold_point=pos
   return
  b.lane=0 if pos.x<138 else 2 if pos.x>402 else 1
 else: b.lane = 0 if pos.x<140 else 2 if pos.x>400 else 1

func _input(e):
 if Tall.spare>0 and not e is InputEventKey: e=e.xformed_by(Transform2D(0,Vector2(0,-Tall.spare)))
 take(e)

func take(e):
 # The speed test plays by itself. Only a tap on the bar at the top ends it.
 if speed_test.on:
  if e is InputEventScreenTouch and e.pressed and e.position.y<60: speed_test.finish(self)
  return
 if e is InputEventKey and not e.pressed:
  steer_keys.erase(e.keycode)
 if e is InputEventScreenTouch: touch_seen=true
 if e is InputEventScreenTouch and not e.pressed: lift_finger(e.index)
 if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed and e.device!=InputEvent.DEVICE_ID_EMULATION:
  if mouse_steering: tap_to_move()
  mouse_steering=false
 if feedback.capturing: return
 if dev.visible:
  dev.handle(e)
  get_viewport().set_input_as_handled()
  return
 if feedback.modal.visible:
  if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
   feedback.escape()
   get_viewport().set_input_as_handled()
  return
 var click = e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT)
 # Godot mirrors the first finger as a mouse. Drop its motion as well as its
 # clicks, or a finger resting on the ability button also steers.
 if (click or e is InputEventMouseMotion) and e.device==InputEvent.DEVICE_ID_EMULATION: return
 if cutscene.on() and not paused:
  if click and e.pressed or e is InputEventKey and e.pressed and not e.echo: cutscene.tap()
  get_viewport().set_input_as_handled()
  return
 if arcade.handle(e):
  get_viewport().set_input_as_handled()
  return
 if menu.visible:
  if click and e.pressed: sound.play("ui_move",-4)
  menu.handle(e)
  return
 if click and e.pressed and fighting() and not b.aiming() and b.charge>=1 and lesson.phase!=lesson.FROZEN and call_out.box().grow(9).has_point(e.position):
  pending_skill=true
  get_viewport().set_input_as_handled()
  return
 # The bars sit at the real edges of the screen while she fights.
 if Tall.spare>0 and playing and b.result=="" and not paused and not dev.visible and (click or e is InputEventScreenTouch): e.position=Tall.fit(e.position)
 var pause_key=e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE,KEY_P]
 if paused:
  break_menu.handle(e,pause_key)
  return
 if playing and b.result=="" and (pause_key or (click and e.pressed and PAUSE.has_point(e.position))):
  sound.play("ui_back",-4,1.2)
  set_break(true)
  return
 if finish_time>=0:
  if (click and e.pressed and COMMENT.has_point(e.position)) or (e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_C):
   feedback.open(self)
  elif finish_time>(1.6 if in_3d() and b.result!="Bridge secured" else .3) and ((click and e.pressed) or (e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER,KEY_SPACE,KEY_ESCAPE])):
   finish_time=-1
   queue_redraw()
  get_viewport().set_input_as_handled()
  return
 if (not playing or b.result!="") and ((click and e.pressed and HOME.has_point(e.position)) or (e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE)):
  go_to_menu()
  return
 var note_area:=Rect2(417,0,123,55) if in_3d() and b.result=="" else COMMENT
 if playing and ((click and e.pressed and note_area.has_point(e.position)) or (e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_C)):
  get_viewport().set_input_as_handled()
  if in_3d() and b.result=="" and not e is InputEventKey: open_dev()
  else: feedback.open(self)
  return
 if (e is InputEventMouseMotion or e is InputEventScreenDrag) and e.position.y<95: return
 if e is InputEventScreenTouch:
  if e.pressed:
   if playing and b.result=="" and e.position.y<95: return
   var on_button:bool=in_3d() and playing and b.result=="" and b.powers.strikes>0 and ORBITAL_BUTTON.has_point(e.position)
   if e.position.y<866 and not on_button:
    fingers.erase(e.index)
    fingers[e.index]=e.position
    steering_touch=e.index
    pressed_at(e.position)
   steer(e.position,true)
 elif e is InputEventScreenDrag:
  if fingers.has(e.index): fingers[e.index]=e.position
  if e.index==steering_touch and press_at.is_finite(): press_far=maxf(press_far,e.position.distance_to(press_at))
  if e.index==steering_touch: steer(e.position,false)
 elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
  if playing and b.result=="" and e.position.y<95: return
  pressed_at(e.position)
  mouse_steering=e.position.y<866 and not (in_3d() and b.powers.strikes>0 and ORBITAL_BUTTON.has_point(e.position))
  steer(e.position,true)
 elif e is InputEventMouseMotion and mouse_steering:
  if press_at.is_finite(): press_far=maxf(press_far,e.position.distance_to(press_at))
  steer(e.position,false)
 elif e is InputEventKey and e.pressed and not e.echo:
  if not playing or b.result != "":
   if e.keycode in [KEY_LEFT,KEY_A,KEY_1]: select(0)
   elif e.keycode in [KEY_RIGHT,KEY_D,KEY_2]: select(1)
   elif e.keycode in [KEY_ENTER,KEY_SPACE]: steer(Vector2(270,680),true)
   return
  if battlefield and e.keycode in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D,KEY_UP,KEY_W,KEY_DOWN,KEY_S]:
   steer_keys[e.keycode]=true
   return
  match e.keycode:
   KEY_SPACE: pending_skill=true
   KEY_F: pending_orbital=b.powers.strikes>0
   KEY_LEFT, KEY_A: b.lane=maxi(0,b.lane-1)
   KEY_RIGHT, KEY_D: b.lane=mini(2,b.lane+1)

func label(cx, y, text, size=20, color=Color.WHITE): label_on(self,cx,y,text,size,color)

func label_on(canvas:CanvasItem,cx, y, text, size=20, color=Color.WHITE):
 canvas.draw_string(display_font if in_3d() and size>=17 else ThemeDB.fallback_font,Vector2(cx-260,y),str(text),HORIZONTAL_ALIGNMENT_CENTER,520,size,color)

func dot(p, r, color):
 draw_circle(p+Vector2(0,3),r+1,INK)
 draw_circle(p,r,color)
 draw_circle(p-Vector2(r*.25,r*.35),r*.45,color.lightened(.35))

func flat_bridge():
 draw_rect(Tall.whole(),INK)
 for i in 3:
  var left:int=[0,140,400][i]
  var width:=260 if i==1 else 140
  draw_rect(Rect2(left+5,95,width-10,764),Color("29455b") if i==b.aim_lane() else Color("192f44"))
  for j in 16:
   draw_line(Vector2(left+6,110+j*47),Vector2(left+width-6,110+j*47),Color("ffffff0e"),2)

func cache_caption()->String:
 if b.belt and b.belt.focus[2]:
  match b.belt.focus[2].effect:
   Battle.Conveyor.HEAL: return "Repair"
   Battle.Conveyor.POWER: return "Skill charge"
 var total:int=b.cache_total()
 if not total: return "Recruit first"
 if total>=b.cap(): return "+%d TO MAX"%(total-b.recruits)
 return "%d TOTAL"%total

func reward_panel(item,point:Vector2)->Rect2:
 var width:=110 if item.effect==Battle.Conveyor.POWER or item.gem else 94 if item.blocked else 70
 var px:=clampf(point.x,width*.5+3,537-width*.5)
 var top:float=item.y-81+24*(1-battlefield.supply_scale(item.y))
 if b.fierce: top=item.y-battlefield.good_height(item,0 if point.x<battlefield.screen_x(270,item.y) else 2,item.y)-30
 return Rect2(px-width*.5,top,width,25)

func behind_boss(px:float,row:float)->bool:
 return b.boss>0 and row<battlefield.boss_row and absf(px-battlefield.boss_focus.x)<battlefield.boss_reach+18

func rail_panel(cx:int)->Rect2:
 # Dock bonus controls beside the boss bar, above the cannon wind-up.
 if in_3d() and b.boss>0:
  return Rect2(6 if cx<270 else 420,96,114,66)
 return Rect2(cx-56,273,112,88)

# A reward floats above the row where the lane is drawn. At the mouth of
# the funnel that vertical difference can put its label over the center.
var tapped_row:=-1 # which one the last look below found
func pickup_lane_at(pos:Vector2)->int:
 tapped_row=-1
 if pos.y<95 or pos.y>680: return -1
 var lane:=0 if pos.x<battlefield.screen_x(270,pos.y) else 2
 if b.fierce and b.belt:
  # A tap on a label or on the pickup itself, whichever is nearest.
  var found:=-1
  var best:=INF
  for side in [0,2]:
   for i in b.belt.tracks[side].size():
    var item=b.belt.tracks[side][i]
    if item.hp<=0 or item.y<220 or item.y>=672: continue
    var spot:Vector2=battlefield.supply_target(side,item.y)
    if spot.x<0 or spot.x>540: continue
    var tall:float=battlefield.good_height(item,side,item.y)
    var body:=Rect2(spot.x-maxf(26,tall*.34),item.y-tall-6,2*maxf(26,tall*.34),tall+30)
    if not body.has_point(pos) and not reward_panel(item,spot).grow(5).has_point(pos): continue
    var away:=pos.distance_to(Vector2(spot.x,item.y-tall*.5))
    if away<best:
     best=away
     found=side
     tapped_row=i
  return found
 if b.full():
  for side in [0,2]:
   if rail_panel(74+196*side).has_point(pos): return side
  for row in battlefield.belt_rows:
   if row<230 or absf(pos.y-row-5)>19: continue
   var arrow_x:float=battlefield.screen_x(battlefield.supply_x(lane,row),row)
   if not behind_boss(arrow_x,row) and absf(pos.x-arrow_x)<24: return lane
  return -1
 if pos.y<150 or not b.belt: return -1
 for item in b.belt.tracks[lane]:
  if item.hp<=0 or item.y<220 or item.y>=672 or pos.y<item.y-87 or pos.y>item.y+30: continue
  var point:Vector2=battlefield.supply_target(lane,item.y)
  if point.x<0 or point.x>540: continue
  var panel:=reward_panel(item,point)
  if b.belt.focus[lane]==item:
   if panel.grow(5).has_point(pos): return lane
   if absf(pos.x-panel.get_center().x)<=36 and pos.y>=item.y-2: return lane
  elif absf(pos.x-panel.get_center().x)<=panel.size.x*.5 and absf(pos.y-point.y)<17:
   return lane
  if absf(pos.x-point.x)<=30 and absf(pos.y-point.y)<=30: return lane
 return -1

# Every pickup says what it holds the same way: a number that floats in the
# light its lid throws up, and a bar at its foot that drains under fire.
func draw_holograms(lane:int):
 var shown:=[]
 for item in b.belt.tracks[lane]:
  if item.y>1000 or item.y<220: continue
  var p:Vector2=battlefield.supply_target(lane,item.y)
  if p.x<0 or p.x>540: continue
  if b.boss>0 and absf(p.x-battlefield.boss_focus.x)<battlefield.boss_reach and item.y<battlefield.boss_row: continue
  var tint:Color=battlefield.holo_tint(item,lane)
  if item.hp<=0:
   var age:float=b.time-item.broken_at
   if age<.44 and not item.trap: pickup_burst(p,tint,age,lane)
   continue
  var opacity:float=smoothstep(220,240,item.y)*(1.0-smoothstep(600,672,item.y))*smoothstep(0,26,minf(p.x,540-p.x))
  if opacity>0: shown.append([item,p,tint,opacity])
 for row in shown:
  var item=row[0]
  if item.hp>=item.maximum and item!=b.belt.focus[lane]: continue
  var k:float=battlefield.holo_unit(item.y)
  var wide:=maxf(26,3.0*k)
  var tall:=maxf(4,.36*k)
  var left:float=float(item.hp)/item.maximum
  var struck:float=clampf(1-(b.time-item.hit_at)/.12,0,1)
  battlefield.signs.bar(battlefield.good_foot(lane,item.y),k,.35,Vector2(wide,tall)/k,left,struck,Color(row[2],row[3]))
 for row in shown:
  var item=row[0]
  var k:float=battlefield.holo_unit(item.y)
  var text:String=item.caption()
  var size:=clampi(roundi(2.25*k),17,42)
  var width:=display_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
  var room:=6.0*k
  if width>room:
   size=maxi(13,int(size*room/width))
   width=display_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
  var y:float=item.y-battlefield.good_height(item,lane,item.y)-battlefield.HOLO_AT*k+size*.36
  var px:float=clampf(row[1].x,width*.5+3,537-width*.5)
  var spot:=Vector2(px-width*.5,y)
  draw_string_outline(display_font,spot,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,maxi(5,int(size*.30)),Color(row[2].darkened(.78),row[3]))
  draw_string(display_font,spot,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(row[2].lerp(Color.WHITE,.72),row[3]))
  if item.special>=0: barracks_view.rider(self,item.special,Vector2(px+width*.5+size*.85,spot.y-size*.36),size*.72,row[3],b.time)

func draw_pickups(lane:int):
 if not b.belt: return
 if b.fierce:
  draw_holograms(lane)
  return
 for item in b.belt.tracks[lane]:
  if item.y>1000 or item.y<220: continue
  var p:Vector2=battlefield.supply_target(lane,item.y)
  if p.x<0 or p.x>540: continue
  # The Dreadnought stands in front of distant cargo. Keep labels off him.
  if b.boss>0 and absf(p.x-battlefield.boss_focus.x)<battlefield.boss_reach and item.y<battlefield.boss_row: continue
  var tint:=BLUE if lane==0 else GOLD
  if item.effect==Battle.Conveyor.DOUBLE: tint=VIOLET
  if item.trap: tint=RED
  if item.effect==Battle.Conveyor.HEAL and not item.trap: tint=Color("6affba")
  if item.effect==Battle.Conveyor.POWER and not item.trap: tint=Color("f5a1ff")
  if item.blocked and item.hp>0: tint=Color("aab7c8")
  var age:float=b.time-item.broken_at
  if item.hp<=0 and item.trap: continue
  if item.hp<=0:
   if age<.44: pickup_burst(p,tint,age,lane)
   continue
  if item.gem: tint=battlefield.GEM_TINTS[item.tier()]
  var selected_item:bool=item==b.belt.focus[lane] and not b.full()
  var aimed:bool=selected_item and lane==b.aim_lane()
  var light:=.5+.5*sin(b.time*5+item.y*.017)
  var center:=Vector2(p.x,item.y-5)
  reactions.glow(self,center,Vector2(114,54),Color(tint,.3+.14*light))
  draw_set_transform(center,0,Vector2(1,.43))
  var radius:float=45*battlefield.supply_scale(item.y)*(battlefield.ZOOM+(item.y-480)*battlefield.SLOPE)
  draw_arc(Vector2.ZERO,radius+3,0,TAU,24,Color(tint,.2+.12*light),8,true)
  draw_arc(Vector2.ZERO,radius+3,0,TAU,24,Color(tint,.6),2,true)
  draw_set_transform(Vector2.ZERO)
  if b.full(): continue
  if selected_item:
   for sx in [-1,1]:
    for sy in [-1,1]:
     var corner:Vector2=p+Vector2(sx,sy)*(34+light*3)*battlefield.supply_scale(item.y)
     draw_polyline(PackedVector2Array([corner-Vector2(sx*11,0),corner,corner-Vector2(0,11)]),Color.WHITE if aimed else tint,3)
   for i in 5:
    var f:=fmod(b.time*1.25+i*.2,1.0)
    var spark:=center+Vector2(sin(i*8+f*2)*32,-f*78)
    draw_line(spark,spark+Vector2(0,6),Color(tint,sin(f*PI)),2,true)
  # Separate the reward and durability so the actual model stays visible.
  var panel:=reward_panel(item,p)
  var px:=panel.get_center().x
  var top:=panel.position.y
  var width:=panel.size.x
  var text_color:=Color.WHITE if aimed else tint
  # A trap stays marked until it is past her.
  var opacity:=smoothstep(220,240,item.y)*(1.0-(smoothstep(690,730,item.y) if item.bites else smoothstep(600,672,item.y)))*smoothstep(0,30,minf(p.x,540-p.x))
  if opacity<=0: continue
  if item.trap and not b.fierce: skull(Vector2(px,item.y-56*battlefield.supply_scale(item.y)*(battlefield.ZOOM+(item.y-480)*battlefield.SLOPE)),opacity)
  if not selected_item:
   var font_size:=16 if item.effect==Battle.Conveyor.POWER or item.gem else 20
   var baseline:float=p.y+4-(40*battlefield.supply_scale(item.y)*(battlefield.ZOOM+(item.y-480)*battlefield.SLOPE)+6 if item.trap else 0)
   if b.fierce: baseline=item.y-battlefield.good_height(item,lane,item.y)-5
   var font=display_font
   draw_string_outline(font,Vector2(px-260,baseline),item.caption(),HORIZONTAL_ALIGNMENT_CENTER,520,font_size,6,Color(INK,opacity))
   draw_string(font,Vector2(px-260,baseline),item.caption(),HORIZONTAL_ALIGNMENT_CENTER,520,font_size,Color(Color.WHITE if not item.blocked else tint,opacity))
   if item.hp<item.maximum:
    draw_rect(Rect2(px-23,item.y+4,46,5),Color(INK,opacity))
    draw_rect(Rect2(px-22,item.y+5,44.0*item.hp/item.maximum,3),Color(tint,opacity))
   continue
  draw_rect(panel,Color(INK,.91*opacity))
  draw_rect(Rect2(px-width*.5,top,width,2),Color(tint,opacity))
  if aimed: draw_rect(panel.grow(1),Color.WHITE,false,2)
  label(px,top+20,item.caption(),18,Color(text_color,opacity))
  var health:=Rect2(px-32,item.y+2,64,22)
  draw_rect(health,Color(INK,.88*opacity))
  label(px,item.y+17,"%d HP"%item.hp,15,Color(Color.WHITE,opacity))
  draw_rect(Rect2(px-32,item.y+20,64,4),Color("442639",opacity))
  draw_rect(Rect2(px-32,item.y+20,64.0*item.hp/item.maximum,4),Color(tint,opacity))
  if b.time-item.hit_at<.105: reactions.gate_hit(self,panel,lane,b.time)

func skull(p:Vector2,opacity:float):
 var bone:=Color(Color.WHITE,opacity)
 draw_circle(p,11,bone,true,-1,true)
 draw_rect(Rect2(p+Vector2(-6,6),Vector2(12,9)),bone)
 for side in [-1,1]: draw_circle(p+Vector2(side*4.4,1),3.2,Color(INK,opacity),true,-1,true)
 for k in [-2,2]: draw_line(p+Vector2(k,9),p+Vector2(k,15),Color(INK,opacity),1.6)

# The painted explosion, one picture per call, standing on the given spot.
func fire(ground:Vector2,size:float,age:float,mirrored:=false,tint:=Color.WHITE)->bool:
 if not in_3d() or not b.fierce: return false
 var k:int=battlefield.siege.frame_at(age)
 if k>=20: return true
 var full:=size*lerpf(.74,1,smoothstep(0,.09,age))
 if age<.16: reactions.glow(self,ground-Vector2(0,full*.3),Vector2.ONE*full*1.5,Color(1,.74,.40,.8*(1-age/.16)))
 var box:=Rect2(ground-Vector2(full*.5,full*.84),Vector2(full,full))
 if mirrored: box=Rect2(box.position+Vector2(full,0),Vector2(-full,full))
 # The smoke thins early, so the road can be read again.
 tint.a*=1-.75*smoothstep(.45,1.0,age)
 draw_texture_rect_region(battlefield.siege.art,box,Rect2((k%5)*384,(k/5)*384,384,384),tint)
 return true

# One explosion: fire, a shock ring on the deck and thrown armor.
func boom(point:Vector2,age:float,life:float,reach:float,hot:Color,chunks:Color,drop:float,seed_id:int):
 if age<0 or point.x<-120 or point.x>660: return
 if fire(point+Vector2(0,drop),minf(reach*2.9,410),age,seed_id%2==1,Color(1.25,.72,1.2) if hot.b>.7 else Color.WHITE): return
 var t:=age/life
 if t>=1: return
 var fade:=1-t
 var r:=reach*(.3+.9*sqrt(t))
 reactions.glow(self,point,Vector2.ONE*r*3.2,Color(hot,fade))
 reactions.glow(self,point,Vector2.ONE*r*1.7,Color("fff0b8",fade*fade))
 draw_set_transform(point+Vector2(0,drop),0,Vector2(1,.34))
 draw_arc(Vector2.ZERO,r*1.35,0,TAU,40,Color("ffd27a",fade),7*fade+1,true)
 draw_set_transform(Vector2.ZERO)
 for k in 13:
  var dir:=Vector2.from_angle(k*2.4+seed_id)
  var spot:=point+dir*r*(.55+.13*(k%5))+Vector2(0,150*t*t-60*t)
  draw_line(spot-dir*(5+13*fade),spot,Color(chunks if k%2 else Color("ffd27a"),fade),4*fade+1,true)

func deck_point(px:float,row:float,up:=0.0)->Vector2:
 return battlefield.on_glass(battlefield.actor_world(px,row)+Vector3.UP*up)

# Markers under the crowd's feet and in the lanes, before anything stands on them.
func shell_escape(target:float)->String:
 if target-Battle.Foes.RADIUS<Formation.MIN_X: return "MOVE RIGHT"
 if target+Battle.Foes.RADIUS>Formation.MAX_X: return "MOVE LEFT"
 return "MOVE"

func draw_threat_marks():
 # The decals live on the road. Up here a beam points each one out.
 if b.boss>0 and b.stage==Battle.Boss.DREADNOUGHT and b.strike_left>0 and b.fierce and not b.artillery():
  # Both cannons sight on the mark before they fire.
  var f:float=1-b.strike_left/b.strike_time
  var mark_at:=deck_point(b.mark_x,b.mark_y,.2)
  for side in [-1,1]:
   var from:Vector2=battlefield.on_glass(battlefield.titan.cannon(side))
   var aim:Vector2=mark_at+Vector2(side*lerpf(150,0,smoothstep(0,.45,f)),0)
   draw_line(from,aim,Color("ff1f38",.22+.2*f),10+4*sin(b.time*30),true)
   draw_line(from,aim,Color("ffb0b6",.7+.3*f),2.2,true)
   reactions.glow(self,from,Vector2.ONE*(46+50*f),Color("ff2a3c",.8))
   reactions.glow(self,aim,Vector2(80,40),Color("ff4a58",.8))
 for shell in b.foes.shells: draw_beam(shell.x,shell.y,clampf((b.time-shell.fired)/Battle.Foes.SHELL_TIME,0,1))

func draw_beam(at_x:float,row:float,f:float):
 var foot:=deck_point(at_x,row)
 var pulse:=.5+.5*sin(b.time*18)
 var tall:=lerpf(620,520,f)
 var steps:=6
 for k in steps:
  var low:=foot.y-tall*k/steps
  var high:=foot.y-tall*(k+1)/steps
  var fade:=1-(k+.5)/steps
  draw_line(Vector2(foot.x,low),Vector2(foot.x,high),Color("ff2036",fade*(.08+.18*f)),13+5*pulse,true)
  draw_line(Vector2(foot.x,low),Vector2(foot.x,high),Color("ffc2c6",fade*(.2+.45*f)),2.2,true)
 reactions.glow(self,foot,Vector2(190,80)*(.7+.5*f),Color("ff2e3e",.22+.30*f))

func draw_shell_warning():
 var imminent=null
 for shell in b.foes.shells:
  if b.on_spot(shell.x,shell.y,Battle.Foes.RADIUS) and (imminent==null or shell.lands<imminent.lands): imminent=shell
 # The mark on the road says it all. Only old recordings keep the prompt.
 if imminent!=null and not b.fierce:
  var left:=maxf(0,imminent.lands-b.time)
  var tint:=GOLD if left>.8 else RED
  var action:=shell_escape(imminent.x) if b.foes.shells.size()==1 else "MOVE"
  bevel(Rect2(143,748,254,43),tint)
  label(236,776,action,21,Color.WHITE)
  label(345,776,"%.1f s"%(ceilf(10*left)/10),19,tint)
  draw_rect(Rect2(157,785,226*left/Battle.Foes.SHELL_TIME,3),tint)

# A signal flare over the gate for every runner that sets out.
func flare(x:float,age:float):
 if age>3.4: return
 var up:=clampf(age/.5,0,1)
 var gate:Vector2=battlefield.on_glass(battlefield.foe_world(x,115))
 var sky:=gate-Vector2(0,150*(1-pow(1-up,2)))+Vector2(sin(age*2.1)*3,maxf(0,age-.6)*13)
 var fade:=1-smoothstep(1.9,3.4,age)
 for i in 9: reactions.glow(self,gate.lerp(sky,i/9.0),Vector2.ONE*(9+i*1.3),Color(1,.5,.25,.5*fade*(i/9.0)*(1-smoothstep(.5,1.6,age))))
 var pop:=clampf((age-.45)/.18,0,1)
 var burn:=.85+.15*sin(age*47)
 reactions.glow(self,sky,Vector2.ONE*(36+190*pop*burn),Color(1,.26,.12,.8*fade*maxf(.3,pop)))
 draw_circle(sky,(3+8*pop)*burn,Color(1,.20,.10,.9*fade),true,-1,true)
 draw_circle(sky,(1.5+4.5*pop)*burn,Color(1,.96,.86,fade),true,-1,true)
 reactions.glow(self,sky,Vector2.ONE*(18+30*pop*burn),Color(1,.95,.82,fade))
 for i in 7:
  var fall:=fmod(age*1.3+i*.37,1.0)
  if pop>=1: draw_circle(sky+Vector2(sin(i*2.4+age)*9*fall,64*fall),1.7*(1-fall),Color(1,.75,.4,fade*(1-fall)))

func draw_threats():
 for foe in b.foes.active:
  var top:Vector2=battlefield.foe_screen(foe)
  var runner:bool=foe.kind==Battle.Foes.Kind.RUNNER
  if runner:
   var beat:=.5+.5*sin(b.time*18)
   reactions.glow(self,top,Vector2.ONE*(56+foe.y*.12),Color("ff6a1e" if b.stage!=1 else "9dff3c",(.35+.35*beat)*(1.0 if b.stage==0 else .6)))
   if b.fierce: flare(foe.x,b.time-foe.born)
  var head:Vector2=battlefield.on_glass(battlefield.foe_world(foe.x,foe.y)+Vector3.UP*battlefield.foe_height(foe,true))
  if b.time-foe.born<.4: continue
  # Until he is tapped the word TAP stands here.
  if b.fierce and runner and foe.id!=b.marked: continue
  var bar:=Rect2(head.x-24,head.y-8,48,6)
  draw_rect(bar.grow(1.5),INK)
  draw_rect(Rect2(bar.position,Vector2(48.0*foe.hp/foe.maximum,6)),RED if not runner else Color("ffcf2e"))
 for shell in b.foes.shells:
  var f:=clampf((b.time-shell.fired)/Battle.Foes.SHELL_TIME,0,1)
  var from:Vector3=battlefield.foe_world(shell.from.x,shell.from.y)+Vector3.UP*8.4
  var to:Vector3=battlefield.actor_world(shell.x,shell.y)
  var last:=Vector2.INF
  for k in 9:
   var u:=f-k*.022
   if u<0: break
   var spot:Vector2=battlefield.on_glass(from.lerp(to,u)+Vector3.UP*sin(u*PI)*13.0)
   if last.is_finite(): draw_line(last,spot,Color("ff9a3c",.75*(1-k/9.0)),8-.7*k,true)
   last=spot
  var tip:Vector2=battlefield.on_glass(from.lerp(to,f)+Vector3.UP*sin(f*PI)*13.0)
  reactions.glow(self,tip,Vector2.ONE*(48+40*f),Color("ff7a1e",.9))
  draw_circle(tip,5+5*f,Color("fff3c4"),true,-1,true)
 # A big trap going off lights the whole screen. The fire is in the world (bridge.gd).
 for event in b.foes.blasts:
  var age:float=b.time-event.at
  if event.kind==5 and age<.16: draw_rect(Tall.whole(),Color(1,.35,.2,.5*(1-age/.16)))
 var since:float=b.time-b.orbital_at
 if since>=0 and since<1.15:
  var hit:float=since-Battle.ORBITAL_TIME
  var ground:Vector2=battlefield.boss_focus if b.boss>0 else battlefield.enemy_screen(270,430)
  if hit<0:
   var f:=since/Battle.ORBITAL_TIME
   draw_line(Vector2(ground.x,0),ground,Color("ff6df0",.5+.4*f),2+3*f,true)
   draw_arc(ground,130*(1-f)+16,0,TAU,48,Color("ff6df0"),3,true)
  else:
   var fade:=1-hit/.6
   if fade>0:
    var wide:=150*fade
    draw_rect(Rect2(ground.x-wide,0,wide*2,ground.y+20),Color("ff4de6",.30*fade))
    draw_rect(Rect2(ground.x-wide*.55,0,wide*1.1,ground.y+20),Color("ff9df5",.55*fade))
    draw_rect(Rect2(ground.x-wide*.2,0,wide*.4,ground.y+20),Color(Color.WHITE,.95*fade))
    boom(ground,hit,.6,190,Color("ff4de6"),Color("d23344"),30,3)

# Who a tap means: the nearest enemy that hangs back, with room for a thumb.
func walker_at(pos:Vector2):
 var found=null
 var best:=1.0
 for foe in b.foes.active:
  if not Battle.can_mark(foe): continue
  # He is fast, so he is easier to hit, and most of all just ahead of him.
  var fast:=not Battle.hangs_back(foe)
  var from:Vector2=battlefield.foe_screen(foe)+(Vector2(0,14) if fast else Vector2.ZERO)
  var reach:=82.0 if fast else 58.0
  # While she is locked onto a mortar most taps mean the front line: only a tap
  # right on another one counts, and one on the same enemy hardly at all.
  if b.fierce and b.marked>=0: reach=30.0 if foe.id==b.marked else 60.0 if fast else 46.0
  var away:=pos.distance_to(from)/reach
  if away<best:
   best=away
   found=foe
 return found

# Anywhere on the boss counts, also while he still walks out.
func on_the_boss(pos:Vector2)->bool:
 if not b.taps_boss or b.boss_locked or pending_boss or b.result!="" or not b.wants_tap() and not Tunes.looms(b): return false
 var at:Vector2=battlefield.boss_focus
 if at==Vector2.ZERO: return false
 var wide:=clampf(battlefield.boss_reach*1.25,74,190)
 return absf(pos.x-at.x)<wide and pos.y>90 and pos.y<at.y+wide*1.5

# A tap anywhere ahead of her, as far down as the front line reaches. The
# strip she steers with stays free.
func move_line()->float: return clampf(formation.row-128,500,662)

# TAP TO MOVE (Stephen, December 30: playtesters want it, beside holding and
# dragging, which stays as it is). A short tap on the road around her sends her
# to that spot. Lower down, where a thumb rests, it only means left and right.
const TAP_LONG:=.26
const TAP_WANDER:=15.0
const LOWEST_TAP:=826.0
var press_at:=Vector2.INF
var press_time:=0.0
var press_far:=0.0
var step_to:=Vector2.INF
var step_at:=-10.0
func pressed_at(pos:Vector2):
 press_at=pos
 press_time=0
 press_far=0
func tap_to_move():
 var pos:=press_at
 press_at=Vector2.INF
 if not pos.is_finite() or not in_3d() or not playing or b.result!="" or not b.fierce or b.bare() and b.entering() or b.aiming(): return
 if press_time>TAP_LONG or press_far>TAP_WANDER or hold_point.is_finite() or choosing_gate(): return
 # Whatever lies on the road for her: a tap on the thing itself sends her to it,
 # though it floats higher than the strip for her feet.
 for lying in ([Battle.WEAPON_SPOT] if b.bare() else [])+([b.cores.at] if b.drops and b.cores.lying else []):
  if pos.distance_to(battlefield.on_glass(battlefield.actor_world(lying.x,lying.y)+Vector3.UP*2.6))<78:
   go_to(lying)
   return
 # Without a lock nothing else wants the strip right ahead of her.
 if pos.y<(move_line() if b.marked>=0 else Formation.ROW_TOP-16) or pos.y>LOWEST_TAP: return
 go_to(pos)
func go_to(pos:Vector2):
 formation.goal=roundf(clampf(pos.x,Formation.MIN_X,Formation.MAX_X))
 formation.goal_row=roundf(clampf(pos.y,Formation.ROW_TOP,Formation.ROW_LOW))
 step_to=Vector2(formation.goal,formation.goal_row)
 step_at=b.time
 sound.play("ui_move",-14,1.5)
const SIGN:=preload("res://assets/duel/marks.png")
# The rings on large enemies: thinner and solid (Stephen, December 31). The QTE keeps its own.
const TAP_RING:=preload("res://assets/duel/target_tap.png")
const LOCKED_RING:=preload("res://assets/duel/target_locked.png")
func ring_at(ring:Texture2D,at:Vector2,wide:float,turn:float,tint:Color):
 draw_set_transform(at,turn,Vector2.ONE*wide/512)
 draw_texture_rect(ring,Rect2(-256,-256,512,512),false,tint)
 draw_set_transform(Vector2.ZERO)
func sign_at(kind:int,at:Vector2,wide:float,turn:float,tint:Color,flat:=1.0):
 draw_set_transform(at,turn,Vector2(wide/512,wide/512*flat))
 draw_texture_rect_region(SIGN,Rect2(-256,-256,512,512),Rect2(kind%2*512,kind/2*512,512,512),tint)
 draw_set_transform(Vector2.ZERO)
# The hornet squadron: the wide ring closes, gold, orange, red. Tapped in time
# her whole squad fires at it.
func hornet_at(pos:Vector2)->int:
 var s=b.squadron
 var found:=-1
 var near:=74.0
 for i in s.size():
  if not s.is_open(i,b.time): continue
  var gap:=pos.distance_to(battlefield.hornet_screen(b,i))
  if gap<near:
   near=gap
   found=i
 return found
var hornets_heard:=[]
func draw_hornets():
 var s=b.squadron
 if not b.squadrons or not s.on(b.time) or not battlefield: return
 for i in s.size():
  var age:float=b.time-s.opens(i)
  var at:Vector2=battlefield.hornet_screen(b,i)
  if s.shot[i]>=0:
   var h:float=b.time-s.shot[i]
   var k:=int(h*26)
   if k<16: draw_texture_rect_region(battlefield.BURST,Rect2(at-Vector2.ONE*lerpf(80,118,clampf(h/.2,0,1)),Vector2.ONE*2*lerpf(80,118,clampf(h/.2,0,1))),Rect2(k%4*256,k/4*256,256,256),Color(1,1,1,1-smoothstep(.45,.62,h)))
   if h<.24: sign_at(3,at,lerpf(70,170,clampf(h/.09,0,1)),h*.7+i,Color(1,1,1,1-smoothstep(.08,.24,h)))
  elif s.bombs[i]>=0:
   var h:float=b.time-s.bombs[i]
   if h<.22: sign_at(0,at,82*(1+h),0,Color(1,.26,.22,1-h/.22))
  elif age>=0:
   var left:float=s.left(i,b.time)
   var tint:=Color.WHITE if left>.5 else Color(1,.62,.30) if left>.25 else Color(1,.26,.22)
   tint.a=smoothstep(0,.07,age)
   sign_at(0,at,82*(1+2.2*pow(1-clampf(age/.22,0,1),2)),sin(b.time*3)*.2,tint)
   if age>.14: sign_at(1,at,82*(.60+1.25*left),0,tint)
 # What it does is heard, once each.
 var now:=[s.began]
 for i in s.size(): now.append(4 if s.landed[i] else 3 if s.bombs[i]>=0 else 2 if s.shot[i]>=0 else 1 if b.time>=s.opens(i) else 0)
 if hornets_heard.size()!=now.size() or hornets_heard[0]!=now[0]: hornets_heard=[s.began]+range(s.size()).map(func(_i): return 0)
 for i in range(1,now.size()):
  if now[i]==hornets_heard[i]: continue
  match now[i]:
   1: sound.play("lock",-7,1.15+.08*i)
   2:
    sound.play("cannons",-5,1.25)
    sound.play("crunch",-3,1.1)
   3: sound.play("tick",-2,.5)
   4: sound.play("boom",-1,.95)
 hornets_heard=now

# A ring on the road where she is going, gone when she is there.
func draw_step():
 var age:float=b.time-step_at
 if age<0 or age>.55 or not step_to.is_finite(): return
 var at:Vector2=battlefield.on_glass(battlefield.actor_world(step_to.x,step_to.y))
 sign_at(1,at,lerpf(120,62,smoothstep(0,.16,age)),0,Color(.45,.85,1,.9*(1-smoothstep(.25,.55,age))),.36)

func front_tap(pos:Vector2)->bool:
 # The whole road down to her head is the front line, the rest is for her feet.
 if b.fierce: return pos.y>95 and pos.y<move_line()
 var front:=470.0
 if b.head<b.threats.size(): front=maxf(front,battlefield.enemy_screen(270,b.threats[b.head]).y+45)
 return pos.y>100 and pos.y<minf(front,640)

# The furnace covers a slanted piece of the road that no strip can show.
func draw_furnace():
 if b.boss<=0 or not b.special_on or b.special.kind!="furnace" or b.special.phase!=b.special.Phase.WARNING: return
 var f:float=b.special.warning()
 var shape:=PackedVector2Array()
 for point in b.special.zones[0].polygon:
  # Down past the feet of the last row.
  shape.append(battlefield.on_glass(battlefield.actor_world(point.x,point.y+(24 if point.y>700 else -60))))
 draw_colored_polygon(shape,Color(1,.12,.14,.22+.20*f+.06*sin(b.time*18)))
 shape.append(shape[0])
 draw_polyline(shape,Color("ff8f86"),4,true)

var danger_call:=preload("res://src/danger_call.gd").new()
# Raiders got past her. The edges of the screen burn and the count of lost
# soldiers grows in the middle for as long as the line is open.
func draw_line_alarm():
 var age:float=b.time-b.breach_at
 if b.breach_count==0 or age<0 or age>1.25: return
 var fade:=1-smoothstep(.75,1.25,age)
 # It lights up once and then holds steady for as long as they keep coming.
 # Starting over with each raider would strobe the whole screen in red.
 var jolt:=1-clampf((b.time-b.breach_from)/.22,0,1)
 for edge in [[Vector2(-10,480),Vector2(230,1300)],[Vector2(550,480),Vector2(230,1300)]]:
  reactions.glow(self,edge[0],edge[1],Color("e0303a",(.60+.25*jolt)*fade))
 # In a power-up lane DANGER and its arrows take the place of the number.
 if in_3d() and danger_call.way(b)!=0:
  danger_call.draw(self,b,battlefield,x)
  return
 var text:="−%d"%b.breach_count
 var size:=int(lerpf(96,150,clampf(b.breach_count/30.0,0,1)))
 var wide:=display_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 draw_set_transform(Vector2(270,400),0,Vector2.ONE*(1+.22*jolt))
 draw_string_outline(display_font,Vector2(-wide*.5,size*.36),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,26,Color("3a0410",fade))
 draw_string(display_font,Vector2(-wide*.5,size*.36),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(Color("ff4a3e").lerp(Color.WHITE,jolt),fade))
 var line:="TROOPS LOST" if b.recruits>0 else "YOU ARE HIT"
 var long:=display_font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x
 draw_string_outline(display_font,Vector2(-long*.5,size*.36+38),line,HORIZONTAL_ALIGNMENT_LEFT,-1,26,10,Color("3a0410",fade))
 draw_string(display_font,Vector2(-long*.5,size*.36+38),line,HORIZONTAL_ALIGNMENT_LEFT,-1,26,Color(Color("ffd9d2"),fade))
 draw_set_transform(Vector2.ZERO)

# Names the obstacle, says where to go, and grades how it went.
func draw_obstacle():
 var h=b.obstacle
 for note in [[b.obstacle_passed,"CLEAN PASS  +%d"%Battle.PASS_POINTS,Color("7ee6a1")],[b.obstacle_hit,"CRUSHED" if b.obstacle.train else "BURNED",RED]]:
  var since:float=b.time-note[0]
  if since<0 or since>1.2: continue
  var gone:=1-smoothstep(.9,1.2,since)
  var wide:=display_font.get_string_size(note[1],HORIZONTAL_ALIGNMENT_LEFT,-1,34).x
  draw_set_transform(Vector2(270,300),0,Vector2.ONE*lerpf(1.8,1,smoothstep(0,.13,since)))
  draw_string_outline(display_font,Vector2(-wide*.5,12),note[1],HORIZONTAL_ALIGNMENT_LEFT,-1,34,13,Color(INK,gone))
  draw_string(display_font,Vector2(-wide*.5,12),note[1],HORIZONTAL_ALIGNMENT_LEFT,-1,34,Color(note[2],gone))
  draw_set_transform(Vector2.ZERO)

# Tells the player that a tap was heard and where everyone fires now.
const SWITCH_TIME:=1.05
func draw_switch():
 if on_stage(): return
 var age:float=b.time-switched_at
 if age<0 or age>=SWITCH_TIME: return
 var tint:=Color("4fe3ff") if switched_back or b.fierce else preload("res://src/palette.gd").AIM if preload("res://src/palette.gd").strict else Color("ff4f3e")
 var fade:=1-smoothstep(SWITCH_TIME-.25,SWITCH_TIME,age)
 # A ripple under the finger.
 for k in 2:
  var t:=(age-k*.09)/.45
  if t<0 or t>=1: continue
  draw_arc(tapped_at,14+86*sqrt(t),0,TAU,48,Color(tint,1-t),9*(1-t)+1,true)
  draw_arc(tapped_at,14+86*sqrt(t),0,TAU,48,Color(Color.WHITE,1-t),3*(1-t)+1,true)
 if switched_back:
  # Brackets snap onto the front row and a line of light runs along it.
  var row:float=clampf(battlefield.enemy_screen(270,b.threats[b.head]).y if b.head<b.threats.size() else 400.0,260,620)
  var half:float=battlefield.half_width(row)*.86
  var middle:float=battlefield.screen_x(270,row)
  var snap:=1+.55*pow(1-clampf(age/.16,0,1),2)
  var tall:=62.0
  for side in [-1,1]:
   for up in [-1,1]:
    var corner:=Vector2(middle+side*half*snap,row+up*tall*.5*snap)
    for pass_id in 2: draw_polyline(PackedVector2Array([corner-Vector2(side*30,0),corner,corner-Vector2(0,up*20)]),Color(INK,.8*fade) if pass_id==0 else Color(tint,fade),9.0 if pass_id==0 else 4.5,true)
  var sweep:=clampf(age/.38,0,1)
  if sweep<1:
   var at_x:=lerpf(middle-half,middle+half,sweep)
   reactions.glow(self,Vector2(at_x,row),Vector2(190,120),Color(tint,.9*(1-sweep*.5)))
   draw_line(Vector2(maxf(middle-half,at_x-150),row),Vector2(at_x,row),Color(Color.WHITE,1-sweep*.6),4,true)
 var pop:=lerpf(1.9,1.0,smoothstep(0,.13,age))
 var text:="FRONT LINE" if switched_back else "TARGET LOCKED"
 var width:=display_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,38).x
 draw_set_transform(Vector2(270,176),0,Vector2.ONE*pop)
 draw_string_outline(display_font,Vector2(-width*.5,13),text,HORIZONTAL_ALIGNMENT_LEFT,-1,38,14,Color(INK,fade))
 draw_string(display_font,Vector2(-width*.5,13),text,HORIZONTAL_ALIGNMENT_LEFT,-1,38,Color(tint.lerp(Color.WHITE,.25),fade))
 draw_set_transform(Vector2.ZERO)

# Back-line enemies wear a target ring. Marked ones wear a lock.
# A boss is making his entrance: nothing is written over him.
func on_stage()->bool: return battlefield!=null and battlefield.looming>.12

func draw_marks():
 if on_stage(): return
 if b.fierce:
  draw_signs()
  return
 for foe in b.foes.active:
  if not Battle.can_mark(foe): continue
  var fast:=not Battle.hangs_back(foe)
  var at:Vector2=battlefield.foe_screen(foe)
  var locked:bool=foe.id==b.marked
  var beat:float=.5+.5*sin(b.time*(12 if locked else 5))
  var tint:=(preload("res://src/palette.gd").AIM if preload("res://src/palette.gd").strict else Color("ff4f3e")) if locked else Color("fff3d0") if preload("res://src/palette.gd").strict else Color("ffd23e")
  var r:float=(34.0 if not fast else lerpf(24,54,clampf((foe.y-115)/545.0,0,1)))+(3*beat if locked else 5*beat)
  reactions.glow(self,at,Vector2.ONE*r*3.2,Color(tint,.30+.2*beat))
  for pass_id in 2:
   var ink:=Color(INK,.8) if pass_id==0 else tint
   var wide:=8.0 if pass_id==0 else 4.0
   for k in 4:
    var turn:float=k*PI/2+b.time*(2.4 if locked else .7)
    draw_arc(at,r,turn-.42,turn+.42,10,ink,wide,true)
    if locked: draw_line(at+Vector2.from_angle(k*PI/2)*r*.55,at+Vector2.from_angle(k*PI/2)*r*1.25,ink,wide*.8,true)
  if locked:
   # A thin beam from her barrel shows where everyone is firing.
   var from:Vector2=battlefield.muzzle(x,b.hero)
   draw_line(from,at,Color(tint,.16),11,true)
   draw_line(from,at,Color(tint,.55),2.5,true)
  if locked and not fast:
   var row:float=clampf(battlefield.enemy_screen(270,b.threats[b.head]).y if b.head<b.threats.size() else 380.0,300,430)
   label(270,row,"TAP FRONT LINE TO SWITCH BACK" if touch_seen else "CLICK FRONT LINE TO SWITCH BACK",15,Color("9fe8ff",.75+.25*beat))
  elif not locked and foe.y>(200 if not fast else 130): label(at.x,at.y-r-9,"TAP" if touch_seen else "CLICK",15,tint)

# TAP pulses with light until he is tapped. Then the frame snaps shut in the blue
# of her side, LOCKED stands there and nothing asks for another tap (Stephen,
# December 30: his wife kept tapping).
const AIM_BLUE:=Color("52d6ff")
var locked_id:=-1
var locked_at:=-10.0
var boss_locked_at:=-10.0
# The same sign as on the other large enemies, as big as he is.
func sign_boss():
 var at:Vector2=battlefield.boss_focus
 var r:=clampf(battlefield.boss_reach*.56,36,90)
 if b.wants_tap():
  var beat:float=pow(.5+.5*sin(b.time*12.5),1.6)
  var lit:float=pow(.5+.5*sin(b.time*12.5+.5),1.6)
  # The light stays behind the ring and never fogs him.
  reactions.glow(self,at,Vector2.ONE*r*(4.2+1.4*lit),Color(1,.80,.28,.10+.16*lit))
  ring_at(TAP_RING,at,r*2.45*(1+.12*beat),0,Color.WHITE.lerp(Color(1.12,1.1,1.0),lit))
  big_word("TAP" if touch_seen else "CLICK",at+Vector2(0,r*1.45+24),30.0*(1+.16*beat),Color("ffe27a").lerp(Color.WHITE,lit*.7))
  return
 var age:float=b.time-boss_locked_at
 if age<0 or age>1.3 or b.boss<=0: return
 # The frame snaps shut on him and goes: he stays the target for the whole fight.
 var snap:=1-pow(1-clampf(age/.16,0,1),3)
 var fade:=1-smoothstep(.9,1.3,age)
 reactions.glow(self,at,Vector2.ONE*r*4.2,Color(AIM_BLUE,(.12+.45*(1-clampf(age/.3,0,1)))*fade))
 ring_at(LOCKED_RING,at,r*lerpf(4.6,2.4,snap),PI/4*snap,Color(1,1,1,fade))
 if age<.32: sign_at(1,at,r*lerpf(1.6,5.0,age/.32),0,Color(1,1,1,1-age/.32))
 big_word("LOCKED",at+Vector2(0,r*1.45+24),lerpf(40,28,snap),Color(AIM_BLUE.lerp(Color.WHITE,1-clampf(age/.35,0,1)),fade))

func draw_signs():
 if b.taps_boss: sign_boss()
 if b.marked!=locked_id:
  locked_id=b.marked
  locked_at=b.time
 for foe in b.foes.active:
  if not Battle.can_mark(foe): continue
  var fast:=not Battle.hangs_back(foe)
  var at:Vector2=battlefield.foe_screen(foe)
  var r:float=lerpf(26,56,clampf((foe.y-115)/545.0,0,1)) if fast else 36.0
  if foe.id!=b.marked:
   # Two beats a second, the light a little ahead of the size.
   var beat:float=pow(.5+.5*sin(b.time*12.5),1.6)
   var lit:float=pow(.5+.5*sin(b.time*12.5+.5),1.6)
   reactions.glow(self,at,Vector2.ONE*r*(4.2+1.4*lit),Color(1,.80,.28,.12+.20*lit))
   ring_at(TAP_RING,at,r*2.6*(1+.20*beat),0,Color.WHITE.lerp(Color(1.12,1.1,1.0),lit))
   if foe.y>(200 if not fast else 130): big_word("TAP" if touch_seen else "CLICK",at+Vector2(0,-r*1.55-9 if fast else r*1.5+20),(20.0 if fast else 18.0)*(1+.16*beat),Color("ffe27a").lerp(Color.WHITE,lit*.7))
   continue
  var age:float=b.time-locked_at
  var snap:=1-pow(1-clampf(age/.16,0,1),3)
  reactions.glow(self,at,Vector2.ONE*r*4.2,Color(AIM_BLUE,.14+.45*(1-clampf(age/.3,0,1))))
  # A thin beam from her barrel shows where everyone is firing.
  var from:Vector2=battlefield.muzzle(x,b.hero)
  draw_line(from,at,Color(AIM_BLUE,.16),11,true)
  draw_line(from,at,Color(AIM_BLUE,.5),2.5,true)
  ring_at(LOCKED_RING,at,r*lerpf(4.6,2.4,snap),PI/4*snap,Color.WHITE)
  if age<.32: sign_at(1,at,r*lerpf(1.6,5.0,age/.32),0,Color(1,1,1,1-age/.32))
  if foe.y>(200 if not fast else 130): big_word("LOCKED",at+Vector2(0,-r*1.45-9 if fast else r*1.45+18),lerpf(28,19,snap),AIM_BLUE.lerp(Color.WHITE,1-clampf(age/.35,0,1)))
  if not fast:
   # Right above her head, where the crowd never hides it.
   var spot:=Vector2(clampf(battlefield.actor_x(x,formation.row),150,390),clampf(formation.row-246,380,520))
   big_word("TAP HERE: FRONT LINE" if touch_seen else "CLICK HERE: FRONT LINE",spot,19+1.5*sin(b.time*6),AIM_BLUE.lerp(Color.WHITE,.45+.3*sin(b.time*6)))

func big_word(text:String,at:Vector2,size:float,tint:Color):
 var tall:=roundi(size)
 var wide:=display_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,tall).x
 draw_string_outline(display_font,at-Vector2(wide*.5,0),text,HORIZONTAL_ALIGNMENT_LEFT,-1,tall,7,INK)
 draw_string(display_font,at-Vector2(wide*.5,0),text,HORIZONTAL_ALIGNMENT_LEFT,-1,tall,tint)

# Time stands still and the words type themselves in, left to right.
# The grade and the words sit on their own layer above everything else.
func show_lesson():
 var foe=null
 for one in b.foes.active:
  if one.id==lesson.foe_id: foe=one
 battlefield.lit_foe=lesson.foe_id if lesson.strength()>0 else -1
 battlefield.lit_power=lesson.strength()*(.6+.4*sin(lesson.clock*5))
 freeze_view.show_at(lesson.strength(),battlefield.foe_screen(foe) if foe else Vector2(270,240),lesson.clock)

func draw_ring(canvas,at:Vector2,r:float,tint:Color,wide:float): canvas.draw_arc(at,r,0,TAU,56,tint,wide,true)

func draw_lesson(canvas):
 var power:float=lesson.strength()
 if power<=0: return
 var foe=null
 for one in b.foes.active:
  if one.id==lesson.foe_id: foe=one
 var at:Vector2=battlefield.foe_screen(foe) if foe else Vector2(270,240)
 # The walker keeps its colour and glows. A ring closes in on it.
 var beat:float=.5+.5*sin((lesson.clock+lesson.frames*.02)*5)
 reactions.glow(canvas,at,Vector2.ONE*(190+40*beat),Color("ffb03a",.55*power))
 for k in 2: draw_ring(canvas,at,lerpf(210,56,power)+k*14+6*beat,Color("ffd23e" if k==0 else "ff7a2e",power*(1-.45*k)),6-2*k)
 for k in 26:
  var spot:=Vector2(fposmod(k*173.0,540),fposmod(k*97.0,960))
  var size:=1.5+2.5*absf(sin(k*3.1))
  for n in 3: canvas.draw_line(spot-Vector2.from_angle(n*PI/3)*size,spot+Vector2.from_angle(n*PI/3)*size,Color(.8,.95,1,.55*power),1.2,true)
 if lesson.phase!=lesson.FROZEN: return
 var open:float=smoothstep(0,.22,lesson.clock)
 var panel:=Rect2(270-236*open,404,472*open,190)
 canvas.draw_rect(panel,Color(INK,.95))
 for edge in [panel.position.y,panel.end.y-3]: canvas.draw_rect(Rect2(panel.position.x,edge,panel.size.x,3),Color("9fe8ff"))
 var lines:PackedStringArray=lesson.shown()
 var rows:=[446,484,528,564]
 var sizes:=[30,19,23,19]
 var tints:=[Color("ff7a4a"),Color.WHITE,Color("ffd23e"),Color("bcd6ea")]
 for i in lines.size():
  # Set from the full line, so letters never shift as they appear.
  var wide:=display_font.get_string_size(lesson.lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,sizes[i]).x
  canvas.draw_string(display_font,Vector2(270-wide*.5,rows[i]),lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,sizes[i],tints[i])
 # A hand shows where, once the words are out.
 var bounce:float=8*absf(sin(lesson.clock*4))
 var tip:=at+Vector2(10,30+bounce)
 for pass_id in 2:
  var ink:=INK if pass_id==0 else Color.WHITE
  var grow:=5.0 if pass_id==0 else 0.0
  canvas.draw_line(tip,tip+Vector2(7,30),ink,13+grow,true)
  canvas.draw_circle(tip,6.5+grow*.5,ink,true,-1,true)
  canvas.draw_circle(tip+Vector2(12,42),17+grow*.5,ink,true,-1,true)

func power_icon(power:int,center:Vector2,size:float,tint:=Color.WHITE,gray:=false):
 draw_texture_rect_region(battlefield.icons if not gray else battlefield.icons_gray,Rect2(center-Vector2.ONE*size*.5,Vector2.ONE*size),Rect2(128*power,0,128,128),tint)

func choosing_gate()->bool:
 return not b.powers.offers.is_empty() and b.since_row()>=Battle.GATE_FROM

static func gate_card(index:int)->Rect2:
 return Rect2(4+179*index,144,174,68)

func gate_at(pos:Vector2)->int:
 # The cards stay fixed even when the selected lane moves off camera.
 for i in 3:
  if gate_card(i).grow(2).has_point(pos): return i
 if pos.y<216: return -1
 # Intersect the touch ray with the moving gate plane. The center gate
 # is wider than the belts, and its screen position follows the camera.
 var cam:Camera3D=battlefield.cam
 var z:float=battlefield.world(270,battlefield.gate_row(b)).z
 var ray:=cam.project_ray_normal(pos)
 if ray.z>=-.001: return -1
 var origin:=cam.project_ray_origin(pos)
 var point:=origin+ray*((z-origin.z)/ray.z)
 if point.y<0 or point.y>battlefield.GATE_HIGH+.5: return -1
 if absf(point.x)>battlefield.ROAD_HALF+battlefield.BELT_WIDTH: return -1
 if absf(point.x)<=battlefield.ROAD_HALF: return 1
 return 0 if point.x<0 else 2

func draw_gates():
 var since:float=b.time-b.picked_at
 if since>=0 and since<triumph.TIME:
  var info:Dictionary=Battle.Powers.LIST[b.picked]
  triumph.draw_card(self,since,info.tint,display_font,info.name,info.hint,power_slot(b.picked),func(at,size,ink): power_icon(b.picked,at,size,ink))
 if not choosing_gate(): return
 var row:float=battlefield.gate_seen
 var spread:float=battlefield.pixels(row)
 for i in 3:
  var info:Dictionary=Battle.Powers.LIST[b.powers.offers[i]]
  var foot:=Vector3((i-1)*(battlefield.ROAD_HALF+battlefield.BELT_WIDTH*.5),0,battlefield.world(270,row).z)
  var middle:Vector2=battlefield.on_glass(foot+Vector3.UP*5.4)
  if middle.x<-90 or middle.x>630: continue
  # Its picture and its price come on with its glass.
  var lit:float=battlefield.gate_lit[i]
  # It goes out before it would hide her.
  lit*=1-smoothstep(.86,.97,b.gate_progress())
  if lit<=0: continue
  var pop:=lit*(1+.35*sin(PI*lit))
  var chosen:bool=i==b.lane
  var size:=clampf(spread*(6.4 if i==1 else 5.2),44,150)
  if b.shop:
   var pays:bool=b.can_pay(i)
   power_icon(b.powers.offers[i],middle,pop*size*(1.08+.05*sin(b.time*7) if chosen and pays else 1.0),Color(1,1,1,1.0 if chosen else .8),not pays)
   if chosen: label(middle.x,middle.y+size*.5+18,info.name,int(clampf(spread*.8,13,20)),info.tint.lerp(Color.WHITE,.35) if pays else Color("b9bcc6"))
   # The price floats above the gate and never leaves the screen.
   var top:Vector2=battlefield.on_glass(foot+Vector3.UP*(battlefield.GATE_HIGH+2.3))
   var at:=Vector2(clampf(top.x,70,470) if i!=1 else top.x,maxf(top.y,176))
   jackpot.price(self,at,b.price(i),pop*clampf(spread*3.3,38,74)*(1.12 if chosen else 1.0),pays,b.time+i*.7)
   continue
  power_icon(b.powers.offers[i],middle,pop*size*(1.08+.05*sin(b.time*7) if chosen else 1.0),Color(1,1,1,1.0 if chosen else .72))
 if b.shop: return
 # Names sit in one fixed strip, so they stay readable while the gates move.
 draw_rect(Rect2(0,104,540,112),Color(INK,.96))
 var left:=maxf(0,Battle.GATE_AT-b.since_clear())
 label(270,131,"TAP A POWER OR STEER",21)
 label(480,131,"%.1f s"%(ceilf(left*10)/10),19,GOLD)
 draw_rect(Rect2(0,214,540*(1-b.gate_progress()),4),GOLD)
 for i in 3:
  var info:Dictionary=Battle.Powers.LIST[b.powers.offers[i]]
  var chosen:bool=i==b.lane
  var box:=gate_card(i)
  if chosen:
   var tip:=Vector2(box.get_center().x,229)
   draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(-10,-11),tip+Vector2(10,-11)]),info.tint)
  draw_rect(box,Color(info.tint,.32 if chosen else .08))
  draw_rect(box,Color(info.tint,1.0 if chosen else .45),false,3 if chosen else 1)
  label(box.get_center().x,173,info.name,19 if info.name.length()<12 else 16,info.tint if chosen else Color(info.tint,.8))
  label(box.get_center().x,199,info.hint,15,Color.WHITE if chosen else Color(1,1,1,.75))

func draw_buttons():
 if b.powers.strikes>0:
  var pink:=Color("ff6df0")
  bevel(ORBITAL_BUTTON,pink)
  power_icon(Battle.Powers.ORBITAL,ORBITAL_BUTTON.position+Vector2(29,24),44)
  label(ORBITAL_BUTTON.get_center().x+20,ORBITAL_BUTTON.position.y+21,"ORBITAL",15,pink)
  label(ORBITAL_BUTTON.get_center().x+20,ORBITAL_BUTTON.position.y+41,"×%d"%b.powers.strikes,19)
 # Powers owned so far, small and out of the way.
 var slot:=0
 for power in b.powers.owned.size():
  if not b.powers.count(power): continue
  # The newest one is still on its way up.
  if power==b.picked and b.time-b.picked_at<triumph.LANDED and b.powers.count(power)==1:
   slot+=1
   continue
  draw_circle(Vector2(26+slot*40,92),18,Color(INK,.82),true,-1,true)
  draw_arc(Vector2(26+slot*40,92),18,0,TAU,28,Battle.Powers.LIST[power].tint,2,true)
  power_icon(power,Vector2(26+slot*40,92),32)
  slot+=1

func power_slot(wanted:int)->Vector2:
 var slot:=0
 for power in wanted: slot+=1 if b.powers.count(power) else 0
 return Vector2(26+slot*40,92)

func pickup_burst(p:Vector2,tint:Color,age:float,lane:int):
 var t:=age/.44
 var fade:=1-t
 var radius:=sqrt(t)*63
 reactions.glow(self,p,Vector2(178,178),Color(tint,fade))
 reactions.glow(self,p,Vector2(202,21),Color(Color.WHITE,fade*fade))
 draw_arc(p,12+radius,0,TAU,32,Color(tint,fade*fade),5*fade,true)
 for i in 14:
  var dir:=Vector2.RIGHT.rotated(i*2.4)
  var offset:=dir*radius*(.55+.15*(i%5))
  var end:=p+offset+Vector2.DOWN*(52*t*t if lane==2 else -42*t)
  draw_line(end-dir*14*fade,end,Color(tint,fade*.35),6,true)
  draw_line(end-dir*11*fade,end,Color(Color.WHITE if i%3==0 else tint,fade),2,true)

func target_panel(i:int):
 var cx:=74+i*196
 var tint:=BLUE if i==0 else GOLD
 var hp:int=b.small_hp if i==0 else b.cache_hp
 var maximum:int=b.small_max if i==0 else b.cache_max
 if in_3d(): draw_pickups(i)
 if b.recruits>=b.cap():
  draw_full_squad(cx,i==0)
  return
 if not in_3d():
  var panel:=Rect2(cx-68,265,136,116)
  draw_rect(panel,INK)
  reactions.gate_hit(self,panel,i,b.time)
  draw_rect(panel,tint if i==b.aim_lane() else tint.darkened(.3),false,3)
  var text:String="+1" if i==0 else b.reward()
  if b.belt: text=b.belt.focus[i].caption() if b.belt.focus[i] else "WAIT"
  label(cx,308,text,22 if text.length()>5 else 31,tint)
  label(cx,342,str(hp)+" HP",18)
  draw_rect(Rect2(cx-53,354,106,9),Color("334961"))
  draw_rect(Rect2(cx-53,354,106.0*hp/maximum,9),tint)
 if i==2:
  var total:int=b.cache_total()
  if not in_3d():
   draw_rect(Rect2(cx-68,381,136,32),INK)
   label(cx,403,cache_caption(),16,GOLD if total else RED)
  if b.belt: return
  if total and not learned_double and b.cache_number==1 and not guiding and b.time<b.boss_at-5 and b.time>=reactions.injury_until:
   draw_cache_tip(458)
  elif b.cache_number>=2 and b.time<b.boss_at-5 and b.time>=reactions.injury_until:
   draw_boss_goal()

func draw_boss_goal():
 var ready:bool=b.recruits>=BOSS_GOAL
 var tint:=BLUE if ready else GOLD
 draw_rect(Rect2(398,413,136,62),INK)
 label(466,431,"BOSS PREP",15,tint)
 label(466,454,"GOAL MET" if ready else "%d / %d"%[b.recruits,BOSS_GOAL],18)
 draw_rect(Rect2(413,462,106,6),Color("334961"))
 draw_rect(Rect2(413,462,106*minf(1,float(b.recruits)/BOSS_GOAL),6),tint)

func draw_boss_bonus(panel:Rect2,side:int,active:bool,tint:Color,pulse:float):
 var cx:=panel.get_center().x
 bevel(panel,tint)
 if active:
  var holding:bool=b.lane==side
  label(cx,116,"HOLD" if holding else ("LEFT" if side==0 else "RIGHT"),17,GOLD)
  if not holding: direction_mark(cx,110,side,38,GOLD)
  label(cx,141,"+%d%% DMG"%Battle.RAIL_PERCENT,18)
  draw_rect(Rect2(cx-43,148,86,6),Color("34445a"))
  draw_rect(Rect2(cx-43,148,86*b.rail_time/Battle.RAIL_TIME,6),GOLD)
 else:
  label(cx,116,"MAX DMG" if b.rails==Battle.MAX_RAILS else "BOSS DMG",15,BLUE)
  label(cx,141,"+%d%%"%(b.rails*Battle.RAIL_PERCENT),21,Color.WHITE.lerp(GOLD,pulse))
  for i in Battle.MAX_RAILS:
   draw_rect(Rect2(cx-43+i*14,148,12,6),BLUE if i<b.rails else Color("34445a"))

func draw_full_squad(cx:int,left:bool):
 if b.fierce and in_3d(): return # score pickups took this place
 var side:=0 if left else 2
 var active:bool=b.rail_lane==side and b.rails<Battle.MAX_RAILS
 var tint:=GOLD if active else BLUE
 # At capacity the conveyors carry damage boosts instead of recruits.
 if in_3d():
  for y in battlefield.belt_rows:
   if y<230: continue
   var px:float=battlefield.screen_x(battlefield.supply_x(side,y),y)
   if behind_boss(px,y): continue
   var power:float=smoothstep(230,245,y)*(1.0 if y<600 else .45)
   for dy in [0,10]:
    var p:=Vector2(px,y+dy)
    var arrow:=PackedVector2Array([p+Vector2(-17,-7),p,p+Vector2(17,-7)])
    draw_polyline(arrow,Color(tint,power*(.95 if active else .38)),4,true)
 var pulse:=reactions.full_strength(b.time)
 var panel:=rail_panel(cx)
 if in_3d() and b.boss>0:
  draw_boss_bonus(panel,side,active,tint,pulse)
  return
 draw_rect(panel,INK)
 draw_rect(panel,Color(tint,.28*pulse))
 draw_rect(panel,tint,false,2)
 if pulse>0: draw_rect(panel.grow(5*(1-pulse)),Color(tint,pulse),false,2)
 if active:
  var holding:bool=b.lane==side
  var warning:bool=not b.foes.shells.is_empty()
  if not holding and not warning:
   var shift:=5*sin(b.time*6)
   var direction:=-1 if left else 1
   for i in 2:
    var tip:=Vector2(cx+direction*(i*17+shift),384)
    draw_polyline(PackedVector2Array([tip+Vector2(-direction*10,-10),tip,tip+Vector2(-direction*10,10)]),GOLD,4)
  var prompt:="CHARGING" if holding else ("GO LEFT" if left else "GO RIGHT")
  label(cx,291,"BONUS" if warning else prompt,17,GOLD)
  label(cx,319,"+%d%%"%Battle.RAIL_PERCENT,27)
  label(cx,340,"Boss damage",16,GOLD)
  draw_rect(Rect2(cx-48,347,96,7),Color("34445a"))
  draw_rect(Rect2(cx-48,347,96*b.rail_time/Battle.RAIL_TIME,7),GOLD)
 elif left and b.rails==Battle.MAX_RAILS:
  label(cx,295,"FULL SQUAD",16,BLUE)
  label(cx,322,"AUTO FIRE",19)
  label(cx,348,"CENTER",17,BLUE)
 else:
  label(cx,293,"BOSS DMG",16,BLUE)
  label(cx,319,"+%d%%"%(b.rails*Battle.RAIL_PERCENT),27)
  for i in Battle.MAX_RAILS:
   draw_rect(Rect2(cx-47+i*16,325,14,7),BLUE if i<b.rails else Color("34445a"))
  label(cx,352,"MAX POWER" if b.rails==Battle.MAX_RAILS else "Auto center",16,BLUE)

func draw_cache_tip(cx:int):
 var window:int=b.cache_window()
 var defend:=window==Battle.CacheWindow.DEFEND
 var tint:=RED if defend and b.lane!=1 else BLUE if defend else GOLD
 var title:="GO CENTER" if b.lane!=1 else "HOLD CENTER"
 var hint:="Damage stays" if b.cache_hp<b.cache_max else "Clear the rush"
 if not defend:
  title="SHORT BURST" if window==Battle.CacheWindow.CHIP else "FINISH ×2"
  hint="Damage stays" if window==Battle.CacheWindow.CHIP else "Fire right"
 draw_rect(Rect2(cx-76,415,152,61),INK)
 draw_rect(Rect2(cx-76,415,152,61),tint,false,2)
 label(cx,439,title,17,tint)
 label(cx,463,hint,16)

# Contextual help once per session. Leave the center and breach warning clear.
func guide_lane()->int:
 # Nobody needs to be told to walk any more.
 if b.fierce: return -1
 if returning_from_double and playing and b.result=="" and b.lane!=1: return 1
 if not guiding or not playing or b.result!="" or b.time>=16: return -1
 # A threatened line always takes priority over a reward.
 var eta:float=b.seconds_to_line()
 if eta<=3 or b.cache_number>0:
  return 1 if b.lane!=1 else -1
 if defended_at>=0 and b.recruits>=4:
  if b.time-defended_at>=.85 and eta>(3.2 if b.engage_y>0 else 4.0) and b.lane!=2: return 2
  return -1
 if b.recruits>=4: return 1 if b.lane!=1 else -1
 if b.time<4 and b.lane==1 and not b.recruits: return 0
 return -1

# The Web export's embedded font lacks the Unicode arrows.
func direction_mark(cx:float,cy:float,side:int,offset:float,tint:Color):
 var dx:=side-1
 var tip:=Vector2(cx+dx*offset,cy)
 draw_polyline(PackedVector2Array([tip-Vector2(dx*6,7),tip,tip-Vector2(dx*6,-7)]),tint,3,true)

func draw_guide():
 var lane:=guide_lane()
 if lane<0: return
 var cx:=90 if lane==0 or (lane==1 and b.lane==0) else 450
 var tint:=BLUE if lane==0 else GOLD
 if in_3d():
  # Keep the instruction off the moving items.
  bevel(Rect2(180,464,180,38),tint)
  label(270,489,["MOVE LEFT","GO CENTER","MOVE RIGHT"][lane],18,tint)
  if lane!=1: direction_mark(270,483,lane,72,tint)
  return
 bevel(Rect2(cx-76,484,152,64),tint)
 label(cx,510,["MOVE LEFT","GO CENTER","MOVE RIGHT"][lane],17,tint)
 label(cx,534,["Build squad","Stop the rush","Get "+b.reward()][lane],17)
 var sign_x:=1 if lane==2 or (lane==1 and cx==90) else -1
 var center:=Vector2(cx+sign_x*5*sin(b.time*6),570)
 draw_polyline(PackedVector2Array([center+Vector2(-sign_x*10,-10),center+Vector2(sign_x*4,0),center+Vector2(-sign_x*10,10)]),tint,4)

func draw_front():
 draw_guide()
 var eta:float=b.seconds_to_line()
 var urgent:=eta<=1.0
 var tint:=RED if urgent else GOLD
 var y:=Battle.LINE
 if not in_3d():
  draw_line(Vector2(5,y),Vector2(535,y),tint if eta<=2.0 else RED,4 if urgent else 2)
 if b.strike_left>0:
  draw_strike()
 elif eta<=2.0 and not b.fierce:
  # Flank indicators leave the leading row visible, including during dense waves.
  for side in [-1,1]:
   var pos:=Vector2(270+side*146,y-35)
   draw_colored_polygon(PackedVector2Array([pos+Vector2(side*15,-12),pos+Vector2(side*15,12),pos]),tint)
  var cx:=450 if b.lane==0 else 90
  bevel(Rect2(cx-69,528,138,76),tint)
  label(cx,556,"BOSS" if eta==b.boss_eta() else "INCOMING",17,tint)
  label(cx,588,"%.1f s" % (ceilf(eta*10)/10.0),24)
 draw_boss_status()

func boss_screen_y()->float:
 return battlefield.boss_focus.y if in_3d() else b.boss_visual_y()

# Light the marked lane on the deck. It fills until she dives.
func draw_dive():
 var f:float=1-b.strike_left/b.strike_time
 var edges:Array=[-13.2,-7.35,7.35,13.2]
 var far:=430.0
 var near:=866.0
 var quad:=PackedVector2Array()
 for corner in [[0,far],[1,far],[1,near],[0,near]]:
  var ground:Vector3=battlefield.world(270,corner[1])
  ground.x=edges[b.strike_lane+corner[0]]
  quad.append(battlefield.on_glass(ground))
 var pulse:=.5+.5*sin(b.time*18)
 if not b.fierce: draw_colored_polygon(quad,Color(RED,.13+.20*f+.07*pulse))
 var outline:=quad.duplicate()
 outline.append(quad[0])
 if not b.fierce: draw_polyline(outline,Color(RED,.6+.4*pulse),3+3*f,true)
 var here:bool=b.lane==b.strike_lane
 if b.fierce: return
 bevel(Rect2(162,784,216,58),RED if here else Color("7ee6a1"))
 label(270,809,"SWITCH LANES" if here else "LANE CLEAR",22,RED if here else Color("7ee6a1"))
 label(270,831,"%s LANE MARKED"%["LEFT","CENTER","RIGHT"][b.strike_lane],15)
 draw_rect(Rect2(162,839,216*f,4),RED if here else Color("7ee6a1"))

# A breather between stages: what was saved, what is coming.
# The grade for the wave stamps down while she celebrates.
func draw_rank():
 var age:float=b.time-b.cleared_at-(4.0 if b.fierce else 1.35)
 if b.shop or not b.fierce or b.stage==0 or age<0 or age>2.4 or b.ranks.is_empty(): return
 var fall:=clampf(age/.14,0,1)
 var hit:=1-clampf((age-.14)/.4,0,1) if fall>=1 else 0.0
 # In the shop version the plate bursts into coins.
 var last:float=jackpot.BURST-4.0 if b.shop else 2.4
 var fade:=1-smoothstep(last-(.05 if b.shop else .3),last,age)
 var rank:int=b.ranks[-1]
 var tint:Color=[Color("ffcf2e"),Color("7ee6a1"),BLUE,Color("c3cad6")][rank]
 # Above her, so nothing covers her while she celebrates.
 var up:=-206 if in_3d() else 0
 var at:=Vector2(270,438+up)
 draw_rect(Rect2(0,346+up,540,176),Color(INK,.80*fade*fall))
 for edge in [346+up,519+up]: draw_rect(Rect2(270-270*fall,edge,540*fall,3),Color(tint,fade))
 reactions.glow(self,at,Vector2.ONE*(260+260*hit),Color(tint,(.35+.5*hit)*fade))
 if hit>0: draw_arc(at,70+190*(1-hit),0,TAU,48,Color(tint,hit),11*hit+1,true)
 label(150,424+up,"WAVE %d"%b.stage,26,Color(Color.WHITE,fade*fall))
 label(150,458+up,"RANK",26,Color(tint,fade*fall))
 label(398,424+up,"SCORE",20,Color(Color.WHITE,fade*fall))
 # It flashes, faster and faster, just before it becomes coins.
 var blink:float=.5+.5*sin(pow(maxf(0,age-.75),1.6)*46) if b.shop and age>.75 else 0.0
 label(398,458+up,b.wave_score,30+int(6*blink),Color(tint.lerp(Color.WHITE,blink),fade*fall))
 var size:=150
 var letter:String=Battle.GRADES[rank]
 var width:=display_font.get_string_size(letter,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 draw_set_transform(at,-.06,Vector2.ONE*lerpf(4.5,1,fall*fall))
 draw_string_outline(display_font,Vector2(-width*.5,54),letter,HORIZONTAL_ALIGNMENT_LEFT,-1,size,26,Color(INK,fade))
 draw_string(display_font,Vector2(-width*.5,54),letter,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(tint.lerp(Color.WHITE,hit),fade))
 draw_set_transform(Vector2.ZERO)

# Red deck with one green strip. The strip runs from the drum's gap to her row.
func draw_roll():
 var f:float=1-b.strike_left/b.strike_time
 var pulse:=.5+.5*sin(b.time*16)
 var center:float=(b.gap_x-270)*battlefield.STRAFE
 var half:float=Battle.GAP_HALF*battlefield.STRAFE+.55
 var far:float=battlefield.drum_row(b)
 if not b.fierce:
  for band in [[-13.2,center-half,RED],[center+half,13.2,RED],[center-half,center+half,Color("5dffa0")]]:
   if band[1]<=band[0]: continue
   var quad:=PackedVector2Array()
   for corner in [[band[0],far],[band[1],far],[band[1],866.0],[band[0],866.0]]:
    var ground:Vector3=battlefield.world(270,corner[1])
    ground.x=clampf(corner[0],-13.2,13.2)
    quad.append(battlefield.on_glass(ground))
   var safe:bool=band[2]!=RED
   draw_colored_polygon(quad,Color(band[2],(.24+.14*pulse) if safe else .10+.16*f))
   if safe:
    draw_line(quad[0],quad[3],Color(band[2],.9),4,true)
    draw_line(quad[1],quad[2],Color(band[2],.9),4,true)
 var off:float=b.gap_x-x
 var clear:=absf(off)<=Battle.GAP_HALF
 var tint:=Color("7ee6a1") if clear else RED
 if b.fierce: return # the panel at the top says it
 bevel(Rect2(162,784,216,58),tint)
 label(270,809,"HOLD HERE" if clear else "FIND THE GAP",22,tint)
 label(270,831,"OPEN: +50% DAMAGE" if b.rolling() else ("LINED UP" if clear else ("MOVE RIGHT" if off>0 else "MOVE LEFT")),15)
 draw_rect(Rect2(162,839,216*f,4),tint)
 if not clear:
  var side:=2 if off>0 else 0
  for k in 2: direction_mark(270,828,side,72+k*11,tint)

# A crosshair on the deck where the commander stood when it locked. Anything
# inside is a direct hit. Shrapnel reaches the squad wherever she goes.
func draw_mark(target:float,f:float,half:float):
 var pulse:=.5+.5*sin(b.time*16)
 for ring in [1.0,maxf(.08,1-f)]:
  var line:=PackedVector2Array()
  for k in 41:
   var turn:=k*TAU/40
   line.append(battlefield.on_glass(battlefield.actor_world(target,745)+Vector3(cos(turn),0,sin(turn)*.8)*half*battlefield.STRAFE*ring))
  if ring==1.0: draw_colored_polygon(line.slice(0,40),Color(RED,.12+.20*f+.07*pulse))
  draw_polyline(line,Color(RED,.65+.35*pulse),4 if ring==1.0 else 3,true)

func draw_barrage():
 var f:float=1-b.strike_left/b.strike_time
 var flash:float=maxf(0,1-(b.time-b.last_strike)/.23)
 var spot:Vector2=battlefield.on_glass(battlefield.actor_world(b.mark_x,745))
 var last:Vector2=battlefield.on_glass(battlefield.actor_world(b.last_mark,745))
 if b.strike_left>0: draw_beam(b.mark_x,745,f)
 for side in [-1,1]:
  var muzzle:Vector2=battlefield.cannon_screen(side)
  var energy:=smoothstep(.35,.98,f)
  reactions.glow(self,muzzle,Vector2.ONE*(46+energy*60+flash*110),Color("ff5316",.25+.65*energy))
  draw_circle(muzzle,4+6*energy+9*flash,Color(Color.WHITE,.3+.7*energy),true,-1,true)
  if energy>0: draw_line(muzzle,spot,Color(RED,.15+.45*energy),1.5+2*energy,true)
  if flash>0:
   draw_line(muzzle,last,Color("ff7a2e",flash),24*flash,true)
   draw_line(muzzle,last,Color.WHITE,9*flash,true)
 # The panel at the top already says it. Down here a thumb covers it.
 if b.fierce: return
 var here:bool=b.struck()
 var tint:=RED if here else Color("7ee6a1")
 bevel(Rect2(162,784,216,58),tint)
 label(270,809,"MOVE!" if here else "OUT OF THE BLAST",24 if here else 19,tint)
 label(270,831,"DIRECT HIT: −1 LIFE" if here else "YOUR SQUAD STILL TAKES FIRE",15 if here else 13)
 draw_rect(Rect2(162,839,216*f,4),tint)

func draw_strike():
 if in_3d() and b.stage==Battle.Boss.THRESHER:
  if b.strike_left>0: draw_roll()
  return
 if in_3d() and b.stage==1:
  if b.strike_left>0: draw_dive()
  return
 if b.fierce and in_3d():
  draw_barrage()
  return
 var f:float=1-b.strike_left/b.strike_time
 var player:Vector2=battlefield.strike_target(b.hero) if in_3d() else Vector2(x,710)
 var source:=Vector2(270,boss_screen_y())
 var flash:float=maxf(0,1-(b.time-b.last_strike)/.23)
 for side in [-1,1]:
  var muzzle:Vector2=battlefield.cannon_screen(side) if in_3d() else source
  if in_3d():
   var energy:=smoothstep(.08,.96,f)
   var diameter:=46+energy*54+flash*90
   reactions.glow(self,muzzle,Vector2.ONE*diameter,Color("ff5316",.35+.55*energy))
   for i in 6:
    var t:=fmod(f*2.0+i*.37,1.0)
    var ray:=Vector2.from_angle(i*TAU/6+side*f*1.7)
    var point:=muzzle+ray*(11+26*(1-t))
    draw_line(point,point+ray*(2+6*energy),Color(GOLD,energy*sin(PI*t)),2,true)
   draw_circle(muzzle,5+5*energy+8*flash,Color(Color.WHITE,.4+.6*energy),true,-1,true)
   draw_line(muzzle,player,Color(INK,.65),6+3*f,true)
  draw_line(muzzle,player,Color(RED,.45+.55*f),2+3*f,true)
  if flash>0:
   draw_line(muzzle,player,Color(RED,flash),18*flash)
   draw_line(muzzle,player,Color.WHITE,6*flash)
 if in_3d(): draw_arc(player,34+34*(1-f),0,TAU,36,Color(INK,.65),7,true)
 draw_arc(player,34+34*(1-f),0,TAU,36,RED,3,true)
 if in_3d(): return # Strike cost and timer share the top bar.
 draw_rect(Rect2(163,265,214,60),INK)
 label(270,289,"LAST STAND",20,RED)
 label(270,313,"−1 HP  /  −%d SQUAD"%b.strike_loss() if b.recruits else "−1 HP",16)
 draw_rect(Rect2(163,325,214*f,5),RED)

func draw_stomp():
 var elapsed:float=b.time-b.boss_at-battlefield.STOMP_TIME
 if elapsed<0 or elapsed>=.42: return
 var t:=elapsed/.42
 var fade:=1-t
 var center:Vector2=battlefield.on_glass(battlefield.boss.position)
 # Two low expanding arcs throw sparks away from the boots.
 for side in [-1,1]:
  var foot:=center+Vector2(side*24,9)
  var arc:=PackedVector2Array()
  for i in 17:
   var angle:=i*PI/16
   arc.append(foot+Vector2(side*cos(angle),.31*sin(angle))*(12+77*sqrt(t)))
  draw_polyline(arc,Color(GOLD,fade),1+4*fade,true)
  for i in 7:
   var speed:=42+i*8
   var offset:=Vector2(side*speed*t,68*t*t-(36+(i*29)%57)*t)
   draw_line(foot+offset*.78,foot+offset,Color(Color.WHITE if i%2 else GOLD,fade),3)

# Each cannon volley lands among the allies: shockwave, fire, thrown armor.
func draw_blasts():
 var age:float=b.time-b.last_strike
 if age<0 or b.last_loss==0: return
 if in_3d() and b.fierce:
  # The long-range set brings its own blasts.
  if b.artillery() or age>1.4: return
  for i in 5:
   var foot:Vector2=battlefield.on_glass(battlefield.ally_place((i*5)%battlefield.ALLIES_SHOWN))
   if foot.x>-80 and foot.x<620 and age>i*.05: fire(foot,190+20*(i%3),age-i*.05,i%2==1)
  return
 if age>=.7: return
 for i in 8:
  var t:=clampf((age-i*.028)/.5,0,1)
  if t<=0 or t>=1: continue
  var point:Vector2=battlefield.on_glass(battlefield.ally_place((i*5)%battlefield.ALLIES_SHOWN)+Vector3.UP*1.9)
  if point.x<-60 or point.x>600: continue
  var fade:=1-t
  var reach:=30+92*sqrt(t)
  reactions.glow(self,point,Vector2.ONE*reach*3.1,Color("ff6a1e",fade))
  reactions.glow(self,point,Vector2.ONE*reach*1.5,Color("fff0b8",fade*fade))
  draw_set_transform(point+Vector2(0,54),0,Vector2(1,.34))
  draw_arc(Vector2.ZERO,reach*1.25,0,TAU,40,Color("ffd27a",fade),7*fade+1,true)
  draw_set_transform(Vector2.ZERO)
  for k in 11:
   var dir:=Vector2.from_angle(k*2.4+i)
   var spot:=point+dir*reach*(.55+.12*(k%5))+Vector2(0,150*t*t-46*t)
   var tail:=dir*(5+13*fade)
   draw_line(spot-tail,spot,Color("3f7bff" if k%2 else "ffd27a",fade),4*fade+1,true)

func draw_boss_status():
 # Keep the center open so the boss is visible as soon as it enters.
 if b.boss_countdown()>0:
  if on_stage(): return
  draw_rect(Rect2(12,108,156,67),INK)
  label(90,134,"BOSS IN",18,GOLD)
  label(90,163,"%d s"%b.boss_countdown(),26)
  draw_rect(Rect2(372,108,156,67),INK)
  label(450,134,"WAVE %d / %d"%[b.stage+1,b.stages],17,GOLD)
  label(450,161,"Auto center" if b.full() else "Hold center",19)
  # A shrinking five-step bar counts down even with sound muted.
  for i in 5:
   draw_rect(Rect2(12+i*32,178,28,7),GOLD if i<b.boss_countdown() else Color("34445a"))
 elif b.boss>0:
  var eta:float=b.boss_eta()
  var tint:=RED if eta<=5 else GOLD
  var boss_x:float=battlefield.boss_focus.x if in_3d() else 270.0
  var hit:=reactions.hit_strength(1,b.time)
  if hit>0 and in_3d(): reactions.glow(self,Vector2(boss_x,boss_screen_y()),Vector2.ONE*(120+60*(1-hit)),Color("ffb04a",.55*hit))
  elif hit>0: draw_arc(Vector2(boss_x,boss_screen_y()),58+10*(1-hit),0,TAU,32,Color(GOLD,hit),3)
  var entrance:=clampf((b.time-b.boss_at)/1.6,0,1)
  if entrance<1 and not on_stage():
   var color:=Color(GOLD,1-entrance*entrance)
   var target:=Vector2(boss_x,boss_screen_y()+22)
   for side in [-1,1]:
    var elbow:=target+Vector2(side*(71+35*pow(1-entrance,3)),49)
    draw_polyline(PackedVector2Array([elbow-Vector2(side*22,0),elbow,elbow-Vector2(0,32)]),color,4)
  if b.strike_left>0: eta=b.strike_left
  var clock:="%.1f s"%(ceilf(eta*10)/10)
  var phase:="STRIKE IN" if b.strike_left>0 else "TO LINE"
  var bar:=Rect2(24,168,132,11)
  if in_3d() and b.fierce:
   # A name and its health. He shows the rest himself.
   # An empty bar that goes away: for all she knows, he is beaten.
   if b.is_down() and b.down_for()>1.6: return
   bevel(Rect2(69,96,402,43),BLUE.lerp(GOLD,hit))
   label(192,116,Battle.BOSS_NAMES[b.stage],17)
   label(382,116,"%d HP"%(0 if b.is_down() else int(b.boss)),17,tint)
   bar=Rect2(85,122,370,9)
  elif in_3d() and (b.recruits>=b.cap() or b.strike_left>0):
   var warning:bool=b.strike_left>0
   var danger:=RED if b.struck() else Color("7ee6a1")
   bevel(Rect2(126,96,288,66),danger if warning else BLUE.lerp(GOLD,hit))
   label(270,116,"%s   %d HP"%[Battle.BOSS_NAMES[b.stage],int(b.boss)],16)
   bar=Rect2(145,123,250,9)
   if warning:
    var cost:=("−1 LIFE" if b.struck() else "NO LIFE LOST") + ("   −%d ALLIES"%b.strike_loss() if b.strike_loss() else "")
    label(197,153,["STRIKE ","DIVE ","DRUM "][b.stage]+clock,16,danger)
    label(327,153,cost,15)
    draw_rect(Rect2(139,159,249*(1-b.strike_left/b.strike_time),3),danger)
   else:
    label(270,153,phase+"  "+clock,18,tint)
  elif in_3d():
   # Keep the two coastal arches and the boss silhouette visible.
   bevel(Rect2(69,96,402,43),BLUE.lerp(GOLD,hit))
   label(192,116,"%s   %d HP"%[Battle.BOSS_NAMES[b.stage],int(b.boss)],16)
   label(382,116,phase+"  "+clock,16,tint)
   bar=Rect2(85,122,370,9)
  else:
   for cx in [90,450]:
    draw_rect(Rect2(cx-78,106,156,84),INK)
   if hit>0: draw_rect(Rect2(12,106,156,84),Color(GOLD,hit),false,3)
   label(90,130,Battle.BOSS_NAMES[b.stage],16,RED)
   label(90,157,"%d HP"%int(b.boss),22)
   label(450,133,"STRIKE IN" if b.strike_left>0 else "BOSS TO LINE",18,tint)
   label(450,170,clock,27,tint)
  draw_rect(bar,Color("462537"))
  draw_rect(Rect2(bar.position,Vector2(bar.size.x*reactions.trailing_hp/b.boss_max,bar.size.y)),GOLD)
  # When he rises, his health fills up again before her eyes.
  var fill:float=0.0 if b.is_down() else b.boss/b.boss_max*(smoothstep(b.DOWN_TIME,b.DOWN_TIME+.9,b.down_for()) if b.swords() else 1.0)
  draw_rect(Rect2(bar.position,Vector2(maxf(1,bar.size.x*fill),bar.size.y)),RED)
  if b.hero==Battle.Hero.NYX and b.time-b.push_time<1.4 and b.boss_push>3.3 and b.time>=reactions.right_until:
   if b.interrupted_strike>0:
    bevel(Rect2(143,168,254,36),VIOLET)
    label(270,193,"INTERRUPT  +%.1f s"%(b.boss_push/b.boss_speed),19,VIOLET)
   else:
    reactions.badge(self,450,199,"+%.1f s"%(b.boss_push/b.boss_speed),VIOLET)

func bevel(rect:Rect2,tint:Color,canvas:CanvasItem=self):
 var p:=rect.position
 var q:=rect.end
 var outline:=PackedVector2Array([p+Vector2(13,0),Vector2(q.x,p.y),q-Vector2(13,0),Vector2(p.x,q.y),p+Vector2(13,0)])
 canvas.draw_colored_polygon(outline,INK)
 canvas.draw_polyline(outline,tint,2)

func fighting()->bool: return playing and b.result=="" and in_3d() and b.fierce and not paused

func sync_hud():
 call_out.sync(b,selected,fighting())
 hud.visible=playing and b.result=="" and in_3d()
 if not hud.visible: return
 var ready:bool=b.charge>=1
 var now:=[jackpot.on_hud(b),int(b.time-b.prologue),b.recruits,int(b.charge*70),int(b.boost*10)+(int((b.time-b.blast_at)*10) if b.weak() else -1 if b.well_open() else 0),b.health,portrait.expression(b),selected,int(b.time*12) if ready else 0,b.boss>0,ceili(10*b.push_distance()) if ready and selected==1 and b.boss>0 else 0]
 if now==hud_state: return
 hud_state=now
 hud.queue_redraw()

func draw_hud():
 if not hud.visible: return
 if speed_test.on: hud.draw_string(display_font,Vector2(0,112),speed_test.title(),HORIZONTAL_ALIGNMENT_CENTER,540,20,GOLD)
 sunbreak_header()
 sunbreak_controls()

func sunbreak_header():
 # The bar moves up to the edge. What is left above it takes its colour.
 hud.draw_set_transform(Vector2(0,-Tall.lift()))
 if Tall.spare>0: hud.draw_rect(Rect2(0,-Tall.spare-20,540,Tall.spare+20),Color("09142bed"))
 # Keep the time centered and free up the horizon for the approaching boss.
 var rim:=PackedVector2Array([Vector2(0,53),Vector2(186,53),Vector2(202,69),Vector2(338,69),Vector2(354,53),Vector2(540,53)])
 hud.draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(540,0),Vector2(540,53),Vector2(354,53),Vector2(338,69),Vector2(202,69),Vector2(186,53),Vector2(0,53)]),Color("09142bed"))
 hud.draw_polyline(rim,Color("1162aa80"),7)
 hud.draw_polyline(rim,BLUE,2)
 bevel(Rect2(6,5,94,42),BLUE,hud)
 for dx in [-8,8]:
  var p:=Vector2(42+dx,37)
  hud.draw_colored_polygon(PackedVector2Array([p,p+Vector2(5,-22),p+Vector2(14,-22),p+Vector2(9,0)]),Color.WHITE)
 label_on(hud,143,19,"SCORE" if b.fierce else "KILLS",14,BLUE)
 label_on(hud,143,43,jackpot.on_hud(b) if b.fierce else b.kills,23 if b.score()<100000 else 20)
 label_on(hud,270,45,"%02d:%02d"%[int(b.time-b.prologue)/60,int(b.time-b.prologue)%60],34)
 label_on(hud,374,17,"SQUAD",14,BLUE)
 label_on(hud,374,46,b.recruits,27)
 bevel(Rect2(422,5,112,42),BLUE,hud)
 label_on(hud,478,33,"DEV",20,BLUE)

func ability_icon(tint:Color,lit:bool):
 var ink:=Color.WHITE if lit else tint
 if selected==Battle.Hero.VEGA:
  for i in [-1,0,1]:
   var p:=Vector2(338-i*5,901+i*14)
   var tip:=p+Vector2(14,-4)
   hud.draw_line(p-Vector2(17,-5),tip,tint,4)
   hud.draw_line(p,tip,ink,7)
   hud.draw_circle(tip,3.5,ink)
 else:
  # Twin shock fronts pushing away from a central core.
  var p:=Vector2(339,903)
  hud.draw_circle(p,6,ink)
  for side in [-1,1]:
   for offset in [9,17]:
    var edge:=p+Vector2(side*offset,0)
    hud.draw_polyline(PackedVector2Array([edge+Vector2(0,-14),edge+Vector2(8*side,0),edge+Vector2(0,14)]),tint,3)

func sunbreak_controls():
 hud.draw_set_transform(Vector2(0,Tall.lift()))
 var ready:bool=b.charge>=1
 var active:bool=b.boost>0 or b.well_open() or b.weak()
 var tint:Color=GOLD if selected==0 else VIOLET
 var frame:=PackedVector2Array([Vector2(5,862),Vector2(94,862),Vector2(119,888),Vector2(262,888),Vector2(280,906),Vector2(248,953),Vector2(5,953),Vector2(5,862)])
 hud.draw_colored_polygon(frame,INK)
 hud.draw_polyline(frame,BLUE,2)
 portrait.paint(hud,Rect2(9,866,83,83),portrait.expression(b),selected==Battle.Hero.NYX)
 for i in 5:
  var p:=Vector2(100+i*29,933)
  hud.draw_colored_polygon(PackedVector2Array([p,p+Vector2(8,-17),p+Vector2(32,-17),p+Vector2(24,0)]),tint if i<b.health else Color("3d455c"))
 label_on(hud,180,909,PILOTS[selected],16,BLUE)
 # The button stands here, always (ready_call.gd).
 if b.fierce:
  hud.draw_set_transform(Vector2.ZERO)
  return
 var button:=PackedVector2Array([Vector2(312,865),Vector2(532,865),Vector2(532,929),Vector2(510,953),Vector2(267,953),Vector2(312,865)])
 if ready: hud.draw_polyline(button,Color(tint,.32+.14*sin(b.time*5)),10)
 hud.draw_colored_polygon(button,tint.darkened(.71) if ready or active else INK)
 hud.draw_polyline(button,tint if ready or active else BLUE,3)
 var fill:float=b.boost/(Battle.OVERDRIVE_TIME if selected==0 else Battle.REPULSE_TIME) if active else b.charge
 var desc:="READY IN %d s"%maxi(1,ceili((1-b.charge)*Battle.CHARGE_TIME/b.filling()))
 if ready:
  desc="TAP  /  SPACE"
  if selected==1 and b.boss>0 and not b.fierce:
   var distance:float=b.push_distance()
   if distance>=Battle.PUSH_LIMIT: desc="MAX DELAY  %.1f s"%(distance/b.boss_speed)
   elif b.head==b.threats.size():
    fill=distance/Battle.PUSH_LIMIT
    desc="MAX IN %.1f s"%(ceilf(10*(Battle.PUSH_LIMIT-distance)/b.boss_speed)/10)
 if active: desc="3× FIRE   %.1f s"%b.boost if selected==0 else "PUSHING BACK"
 if active and selected==1 and b.fierce:
  desc="PULLING IN" if b.well_open() else "+25%% DAMAGE   %.1f s"%maxf(0,b.WEAK_TIME-b.time+b.blast_at)
  fill=1.0 if b.well_open() else 1-(b.time-b.blast_at)/b.WEAK_TIME
 ability_icon(tint if ready or active else BLUE,ready or active)
 label_on(hud,446,897,SKILLS[selected],21,tint if ready or active else Color.WHITE)
 label_on(hud,443,922,desc,15 if desc.length()>15 else 16)
 hud.draw_rect(Rect2(310,934,194,6),Color("47516b"))
 hud.draw_rect(Rect2(310,934,194*fill,6),tint if ready or active else BLUE)
 hud.draw_set_transform(Vector2.ZERO)

# The light goes down with him, and comes back when he opens his eyes.
func hold_breath():
 var gone:float=b.down_for()
 var dim:=smoothstep(1.2,3.6,gone)*(1-smoothstep(b.RISES_AT+.2,b.DOWN_TIME-1.2,gone))
 draw_rect(Rect2(-90,-700,720,2400),Color(.03,.03,.09,.36*dim))

func _draw():
 sync_hud()
 var accent = [GOLD,VIOLET][selected]
 if in_3d():
  battlefield.signs.clear()
  battlefield.shake(shake_at(b.time+battlefield.between) if not paused else Vector2.ZERO)
  # The knockout has the first moments. She celebrates once the smoke clears.
  var won_for:float=finish_time if b.result=="Bridge secured" and finish_time>=0 else b.time-b.cleared_at if b.stage>0 and b.result=="" else -1.0
  if b.fierce:
   battlefield.cheer=-1.0
   battlefield.after=2 if b.result!="" else 0 if knockout.filmed else 1
   battlefield.proud=-1.0 if won_for<0 else won_for-.15 if knockout.filmed else won_for-knockout.DONE
  else: battlefield.cheer=won_for
  var falling:=finish_time if playing and finish_time>=0 and b.result!="" and b.result!="Bridge secured" else -1.0
  battlefield.getting_up=up_for>=0
  battlefield.waited=up_for/(LIES+gets_up()+CHEERS)
  battlefield.risen=maxf(0,up_for-LIES)
  battlefield.fallen_for=falling if up_for<0 else rising_at(up_for-LIES)
  var hopping:float=b.time-marked_at-MARK_FALL
  battlefield.hop=hopping if mark%100==0 and mark>0 else -1.0
  var lifted:float=triumph.surge(b.time-b.picked_at)
  battlefield.surge=Color(Battle.Powers.LIST[b.picked].tint,lifted*.9)
  # Nothing can touch her yet: she and her soldiers glow in the blue of her side, and it runs out.
  var spared:float=b.spared_until-b.time
  battlefield.ward=0.0
  if spared>0 and up_for<0:
   var runs_out:=smoothstep(0,.6,spared)
   battlefield.surge=Color(.35,.80,1,runs_out*(.16+.14*sin(spared*TAU*1.4)))
   battlefield.ward=runs_out*(.62+.38*sin(spared*TAU*1.4))
  battlefield.sync(b,x,formation)
  reactions.gunfire.follow(b,x,battlefield)
  if b.boss>0:
   ko_at=battlefield.boss_focus
   ko_wide=maxf(70,battlefield.boss_reach)
  var blazing:bool=playing and b.result=="" and b.hero==Battle.Hero.VEGA and b.boost>0
  dark_world.left_out=speed_test.off("screen")
  well.left_out=dark_world.left_out
  well.no_bolts=speed_test.off("sparks")
  battlefield.no_storm=well.no_bolts
  dark_world.show_at(Battle.OVERDRIVE_TIME-b.boost,b.boost if blazing else 0.0,battlefield.on_glass(battlefield.actor_world(x,formation.row)+Vector3.UP*2.4),battlefield.goods_shapes(b) if blazing else {},battlefield.marks_from() if blazing else 2000.0)
  embers.visible=playing and b.result=="" and up_for<0 and not speed_test.off("sparks") and not on_stage()
  embers.tick(b.time)
  well.show_for(b,battlefield,battlefield.on_glass(battlefield.muzzle_world(x,b.hero)),playing and b.result=="",battlefield.goods_shapes(b) if b.well_open() else {},battlefield.marks_from() if b.well_open() else 2000.0,battlefield.on_glass(battlefield.actor_world(x,formation.row)+Vector3.UP*2.4))
  attacks.show_for(b,battlefield,playing and b.result=="")
  last_stand.show_at(falling,PILOTS[selected],Vector2(battlefield.actor_x(x,formation.row),formation.row-(64 if selected==1 else 0)))
  battlefield.scatter(reactions.hits if playing and b.result=="" else PackedVector4Array(),b.time)
  battlefield.fell(b,finish_time if b.result=="Bridge secured" else -1.0)
 else:
  flat_bridge()
 if finish_time>=0:
  if b.result=="Bridge secured":
   if in_3d() and b.fierce: draw_knockout(finish_time)
   draw_victory(accent)
  elif not in_3d(): draw_breach()
  return
 if b.is_down(): hold_breath()
 for i in 3:
  if in_3d() or (b.recruits>=b.cap() and i!=1): continue
  label(70+200*i,634,["RECRUIT","DEFEND","CACHE"][i],16,BLUE if i==b.aim_lane() else Color("96a9c1"))
 if not in_3d():
  reds.enemies(self,b)
  blues.allies(self,b.recruits,formation)
 if b.boss>0:
  if in_3d():
   if b.stage==0: draw_stomp()
   draw_blasts()
  else: dot(Vector2(270,boss_screen_y()),45,RED)
  if not in_3d(): label(270,boss_screen_y()+6,"BOSS",20,INK)

 if playing and b.result=="":
  reactions.ability(self,b,x,battlefield if in_3d() else null)
  reactions.volley(self,b,battlefield if in_3d() else null)
 if playing and b.result=="" and in_3d() and b.fierce and b.stage>0: draw_knockout(b.time-b.cleared_at)
 if playing and b.result=="" and in_3d():
  draw_threat_marks()
  draw_step()
  draw_hornets()
  if not choosing_gate(): draw_marks()
  draw_switch()
  draw_line_alarm()
  draw_furnace()
  if b.fierce: draw_obstacle()
 if not in_3d() or not choosing_gate():
  target_panel(0)
  target_panel(2)
 if playing and b.result=="" and in_3d(): draw_threats()
 draw_front()
 if playing and b.result=="": reactions.paint(self,b)
 if not in_3d():
  dot(Vector2(x,714),21,accent)
  label(x,721,PILOTS[selected].left(1),20,INK)
 if not (playing and b.result=="" and in_3d()): draw_rect(Rect2(0,0,540,95),INK)
 if playing and b.result=="" and in_3d():
  if b.hero==Battle.Hero.VEGA and b.boost>0: dark_world.draw_over(self,Battle.OVERDRIVE_TIME-b.boost,b.boost,display_font)
  if b.well_open() and b.time-b.well_at>b.WELL_LAND: dark_world.draw_over(self,b.time-b.well_at-b.WELL_LAND,1.0,display_font,"BLACK HOLE",[Color("1d0338"),Color("9a3dff"),Color("f6e4ff"),Color(.80,.62,1.0,.7)],668)
  if b.drops: arms.draw(self,b,battlefield,x,battlefield.BURST)
  knock.draw_light(self,b.time)
  if b.time-b.picked_at<triumph.TIME: triumph.draw_world(self,b.time-b.picked_at,Battle.Powers.LIST[b.picked].tint,battlefield.on_glass(battlefield.actor_world(x,formation.row)),battlefield.ally_spots(b.recruits))
  knock.draw_bodies(self,b.time,battlefield.HIT_SHEET)
  knock.hero_at=Vector2(battlefield.actor_x(x,formation.row),formation.row-171)
  knock.draw_hero(self,b.time,display_font)
  battlefield.hurt_for=b.time-knock.at if knock.direct else -1.0
  draw_buttons()
  if b.elites: barracks_view.buttons(self,b)
  draw_gates()
  # Nothing hangs in front of him while his weak spots are open.
  if not b.aiming() and battlefield.near_him<.2:
   slams.draw(self,b.time,b.time-marked_at<MARK_TIME or in_3d() and danger_call.way(b)!=0)
   draw_milestone()
  draw_rank()
  if b.shop: jackpot.draw(self,b,battlefield.on_glass(battlefield.actor_world(x,battlefield.row)+Vector3.UP*2.9) if in_3d() else Vector2(270,560),choosing_gate())
  barracks_view.draw(self,b,jackpot,display_font,Tall.spare)
  if b.barracks.open(b): jackpot.purse(self,b,b.time-b.cleared_at)
  show_lesson()
  draw_shell_warning()
 else:
  if playing and b.result=="":
   draw_rect(PAUSE,Color("23445d"))
   label(59,36,"Pause",19,BLUE)
   label(242,36,"BREAKWATER / %02ds" % int(b.time-b.prologue),17,GOLD)
  else:
   label(158,34,"BREAKWATER   /   %02ds" % int(b.time-b.prologue),16,GOLD)
  label(270,79,"%s  %d/5       SQUAD  %d       KILLS  %d" % [PILOTS[selected],b.health,b.recruits,b.kills],19)
  if playing and b.result=="":
   var bar:=Rect2(107,870,420,78)
   portrait.paint(self,Rect2(12,866,86,86),portrait.expression(b),selected==Battle.Hero.NYX)
   reactions.skill_bar(self,b,bar,SKILLS[selected])
 if not playing or b.result!="":
  draw_rect(Tall.whole(),Color("0a1424f9"))
  draw_rect(HOME,Color("23445d"))
  label(74,35,"‹ Menu",20,BLUE)
  label(270,95,"01   /   OPERATION BREAKWATER",17,BLUE)
  label(270,164,"BULLET BELLES",51)
  var outcome = PILOTS[selected]+" IS DOWN" if b.result=="Vega fell" else b.result
  if b.result=="Boss broke through": outcome=PILOTS[selected]+" IS DOWN"
  label(270,213,outcome if playing else "Choose your commander",25,accent)
  label(270,250,(("%s   /   " % Battle.LEVELS[level] if battlefield else "")+"%d kills   /   %.2f s" % [b.kills,b.time]) if playing else "Hold the bridge. Defeat all three bosses." if battlefield else "Hold the bridge. Defeat the boss.",18)
  if playing and b.result=="Bridge secured":
   label(270,283,records.comparison,17,BLUE)
  for i in 2:
   var cx := 146+i*248
   var c := GOLD if i==0 else VIOLET
   var panel := Rect2(cx-115,305,230,310)
   draw_rect(panel,Color("1f3149") if selected==i else INK)
   draw_rect(panel,c if selected==i else Color("30445f"),false,3)
   var face=portrait.expression(b) if playing and selected==i else Portrait.Face.SIGNATURE
   portrait.paint(self,Rect2(cx-63,321,126,126),face,i==Battle.Hero.NYX)
   label(cx,482,PILOTS[i],28)
   label(cx,514,["Plasma cannon","Heavy railgun"][i],18)
   label(cx,562,SKILLS[i],19,c)
   label(cx,588,["3× fire for 5s","Crush the horde"][i],17)
   draw_rect(Rect2(cx-115,616,230,34),INK)
   label(cx,639,records.caption(i),17,c if records.best[i] else Color("a4b6cc"))
  draw_rect(DEPLOY,accent)
  label(270,711,("RETRY" if playing else "DEPLOY")+"   /   "+PILOTS[selected],25,INK)
  if playing:
   var won:bool=b.result=="Bridge secured"
   draw_summary(won,accent)
  else:
   if battlefield:
    for i in 3:
     var chip:=level_chip(i,752)
     var on:=i==level
     draw_rect(chip,LEVEL_TINT[i] if on else Color("1f3149"))
     draw_rect(chip,LEVEL_TINT[i],false,2)
     label(chip.get_center().x,chip.position.y+31,Battle.LEVELS[i],20,INK if on else LEVEL_TINT[i])
   label(270,832 if battlefield else 800,"Drag or use A / D to switch lanes",18 if battlefield else 20)
   label(270,860 if battlefield else 836,"Sides recruit. Center defends.",18 if battlefield else 20)
   label(270,888 if battlefield else 872,"Tap the ability bar or press Space",18,BLUE)

 if playing and (not in_3d() or b.result!=""):
  if in_3d(): bevel(COMMENT,BLUE)
  else: draw_rect(COMMENT,Color("23445d"))
  label(454,35,"Comment",20,BLUE)

# Over everything else in the run, the panels included.
var still:=Node2D.new()
func draw_pause():
 if not paused: return
 break_menu.draw(still)

# The fight is over. Advance only the presentation clock until results open.
func draw_knockout(since:float):
 var fallen:int=b.stage if b.result!="" else b.stage-1
 var tint:Color=[Color("ff3a34"),Color("a04dff"),Color("ffb21e")][clampi(fallen,0,2)]
 knockout.draw_world(self,reactions,since,ko_at,ko_wide,tint)
 knockout.draw_word(self,since,display_font,Battle.BOSS_NAMES[b.stage if b.result=="Bridge secured" else maxi(0,b.stage-1)])

func draw_victory(accent:Color):
 if not in_3d():
  reds.enemies(self,b)
  blues.allies(self,b.recruits,formation)
  dot(Vector2(x,714),21,accent)
 var y:float=boss_screen_y()
 var cx:float=battlefield.boss_focus.x if in_3d() else 270.0
 var center:=Vector2(cx,y)
 var t:=minf(1,finish_time/.82)
 if t<1 and not (in_3d() and b.fierce):
  var fade:=1-t
  draw_circle(center,92*sqrt(t),Color(GOLD,.35*fade))
  draw_arc(center,15+175*sqrt(t),0,TAU,56,Color(GOLD,fade),2+6*fade)
  draw_circle(center,55*maxf(0,1-t*3),Color.WHITE)
  for i in 24:
   var dir:=Vector2.RIGHT.rotated(TAU*i/24.0)
   var tip:=center+dir*(24+(130+i%5*23)*t)+Vector2.DOWN*95*t*t
   draw_line(tip-dir*(24*fade),tip,Color(Color.WHITE if i%3==0 else GOLD,fade),4)
 var shown_from:float=knockout.DONE+1.2 if in_3d() and b.fierce else .55
 if finish_time>shown_from:
  var fade:=clampf((finish_time-shown_from)*5,0,1)
  var banner_y:=int(446+16*(1-fade))
  draw_rect(Rect2(0,banner_y-54,540,82),Color(INK,.93*fade))
  for side in [-1,1]:
   draw_rect(Rect2(270-178*fade,banner_y-13+side*40,356*fade,2),Color(accent,fade))
  label(270,banner_y,"%s   /   VICTORY"%PILOTS[selected],32,Color(accent,fade))
 if not (playing and b.result=="" and in_3d()): draw_rect(Rect2(0,0,540,95),INK)
 label(172,56,"%s DOWN"%Battle.BOSS_NAMES[b.stage],22,GOLD)
 draw_rect(COMMENT,Color("23445d"))
 label(454,35,"Comment",20,BLUE)
 draw_rect(Rect2(0,859,540,101),INK)
 portrait.paint(self,Rect2(12,866,86,86),Portrait.Face.VICTORY,selected==Battle.Hero.NYX)
 label(318,906,"BRIDGE SECURED",29,accent)
 label(318,934,"%d KILLS     /     %.2f s"%[b.kills,b.time],18)


func draw_breach():
 var boss:bool=b.result=="Boss broke through"
 if not in_3d():
  reds.enemies(self,b)
  blues.allies(self,b.recruits,formation)
  if b.boss>0: dot(Vector2(270,boss_screen_y()),45,RED)
  dot(Vector2(x,714),21,[GOLD,VIOLET][selected])
 # The last drone has already left the active queue. Its ID survives compaction.
 var impact:=Vector2(270,Battle.LINE)
 if boss:
  impact.x=battlefield.actor_x(x,formation.row) if in_3d() else x
 else:
  impact.x=Battle.enemy_x(b.first_id-1,in_3d())
  if in_3d(): impact=battlefield.enemy_screen(impact.x,Battle.LINE)
 var pulse:=minf(1,finish_time/.6)
 draw_rect(Rect2(0,95,540,764),Color(RED,.18*(1-pulse)))
 draw_line(Vector2(0,Battle.LINE),Vector2(540,Battle.LINE),RED,4)
 draw_arc(impact,22+80*pulse,0,TAU,48,Color(RED,1-pulse),5)
 draw_arc(impact,24,0,TAU,32,Color.WHITE,3)
 for side in [-1,1]:
  draw_line(impact+Vector2(10,side*10),impact-Vector2(10,side*10),RED,5)
 if not (playing and b.result=="" and in_3d()): draw_rect(Rect2(0,0,540,95),INK)
 label(172,56,"LAST STAND" if boss else "LINE BREACHED",24,RED)
 draw_rect(COMMENT,Color("23445d"))
 label(454,35,"Comment",20,BLUE)
 draw_rect(Rect2(0,859,540,101),INK)
 portrait.paint(self,Rect2(12,866,86,86),Portrait.Face.WARNING,selected==Battle.Hero.NYX)
 label(318,902,PILOTS[selected]+" IS DOWN" if boss else "DRONE BREAKTHROUGH",23,RED)
 label(318,933,loss_detail(),18)

func draw_summary(won:bool,accent:Color):
 var reference:Vector2i=records.previous_entry if won else records.entries[selected]
 var compare:bool=b.boss_entry!=Records.UNKNOWN and reference!=Records.UNKNOWN
 draw_rect(Rect2(31,753,478,185),INK)
 var report:="Squad remaining   %d"%b.recruits if won else loss_detail()
 if won and b.rails: report+="   /   Boss damage +%d%%"%(b.rails*Battle.RAIL_PERCENT)
 if b.fierce:
  var marks:=""
  for i in b.ranks.size(): marks+="   W%d %s"%[i+1,Battle.GRADES[b.ranks[i]]]
  report="SCORE %d%s"%[b.score(),marks]
 label(270,782,report,19,accent)
 if compare:
  draw_rect(Rect2(44,795,452,78),Color("192f44"))
  label(147,816,"AT BOSS ENTRY",15,BLUE)
  label(315,816,"SQUAD",15,BLUE)
  label(435,816,"BONUS",15,BLUE)
  for row in 2:
   var entry:Vector2i=b.boss_entry if row==0 else reference
   var tint:=Color.WHITE if row==0 else Color("afc3db")
   var y:=841+row*24
   label(147,y,"This run" if row==0 else ("Previous best" if won else "Best clear"),17,tint)
   label(315,y,str(entry.x),18,tint)
   label(435,y,"+%d%%"%(entry.y*Battle.RAIL_PERCENT),18,tint)
 else:
  label(270,844,"NEXT CHALLENGE" if won else "NEXT ATTEMPT",16,BLUE)
 label(270,911 if compare else 883,run_tip(),18)
