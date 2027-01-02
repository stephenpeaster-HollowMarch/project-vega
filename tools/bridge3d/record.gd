extends SceneTree

# Plays a whole run through the real game with aim switches, an orbital call
# and steering, then writes a report for tests/replay.gd to reproduce.
const Game=preload("res://src/main.gd")
func _init(): call_deferred("run")

func press(game,point:Vector2):
 for down in [true,false]:
  var event:=InputEventScreenTouch.new()
  event.position=point
  event.pressed=down
  game._input(event)

func run():
 var game=Game.new()
 root.add_child(game)
 game.set_physics_process(false)
 game.set_process(false)
 game.level=0
 game.menu.hide()
 game.select(0)
 game.steer(Vector2(270,700),true)
 var switched:=0
 var heard:=0
 while game.b.result=="" and game.history.size()<20000:
  var b=game.b
  var tick:int=game.history.size()
  # Five ticks later than before January 2: since the boss waits for a special move (205) the old rhythm stood in his sword stroke at 142 s. This test wants a
  # whole run to play back, it says nothing about how hard he is (18 runs each: 13 won with that rule, 16 without).
  if (tick+5)%36==0:
   var lane:=1 if b.boss>0 or b.seconds_to_line()<1.9 else (0 if b.recruits<8 else 2)
   if not b.powers.offers.is_empty(): lane=b.powers.offers.find(2) if b.powers.offers.has(2) else 1
   # Since she recruits there is one gate, and not every power fits what is left in the purse.
   if not b.powers.offers.is_empty() and not b.can_pay(lane):
    for other in 3: if b.can_pay(other): lane=other
   if lane!=1 and b.belt.focus[lane] and b.belt.focus[lane].trap: lane=1
   var spot:float=[70,225+(tick+35)%90,470][lane]
   if b.stage==2 and b.boss>0 and b.strike_left>0: spot=b.gap_x
   game.steer(Vector2(spot,700),true)
  # The keen boss kills whoever only stands there (Stephen, December 31, 174). So this
  # player dodges like a person: a third of a second late, and only out of what hits her.
  if b.special_on and b.special.keen and not b.special.zones.is_empty():
   var move=b.special
   var here:=Vector2(b.stand(),b.stand_y)
   var hunting:bool=move.kind=="laser" and move.phase!=move.Phase.RECOVERY
   if tick%6==0 and move.warned-move.ticks_left>20 and (hunting or move.phase==move.Phase.WARNING and move.covers(here,b)):
    var way:Vector2=move.refuge(here)
    game.steer(Vector2(way.x,700),true)
    game.formation.goal_row=roundf(way.y)
  # Walkers fall only to a tap. The first one also answers the lesson.
  var walker=null
  for foe in b.foes.active:
   if b.hangs_back(foe) and foe.y>=230: walker=foe
  if walker and b.marked<0 and (game.lesson.phase==game.lesson.FROZEN or game.lesson.done) and b.seconds_to_line()>1.6:
   press(game,game.battlefield.foe_screen(walker))
   while game.lesson.skips(): game._physics_process(1.0/60)
   game._physics_process(1.0/60)
   assert(b.marked==walker.id and b.aim_lane()==1)
   switched+=1
   continue
  if b.powers.strikes>0 and b.boss>0 and b.time-b.orbital_at>3:
   var had:int=b.powers.strikes
   press(game,game.ORBITAL_BUTTON.get_center())
   game._physics_process(1.0/60)
   assert(b.powers.strikes==had-1)
   continue
  # She recruits once and goes on.
  if game.b.barracks.open(b) and game.pending_hire<0 and tick%30==0:
   var view=game.barracks_view
   press(game,(view.card(0) if b.barracks.pays(b,0) else view.GO).get_center())
  # The chest waits for his tap, for ever (Stephen, 180).
  if b.chest_age()>=b.CHEST_LANDS+1.0 and b.chest_age()<b.CHEST_OPENS and not game.pending_hurry and tick%20==0: press(game,Vector2(270,330))
  # The weak spots of the shield, half a second after each lights up.
  if b.open_spot()>=0 and b.sights-b.spot_from>.5: game.pending_spot=b.open_spot()
  if b.charge>=1: press(game,Vector2(440,905))
  # The boss wants his tap as soon as he stands there.
  if b.wants_tap() and not game.pending_boss and tick%20==0:
   # Nothing is drawn here, so the stage is asked for the place first.
   game.battlefield.sync(b,game.x,game.formation)
   press(game,game.battlefield.boss_focus)
   assert(game.pending_boss,"the tap on the boss was not heard")
   heard+=int(game.pending_boss)
  game._physics_process(1.0/60)
 print("Run ended: ",game.b.result," at ",snappedf(game.b.time,.1)," wave ",game.b.stage+1," round ",game.b.bout," shield ",game.b.ward,"/",game.b.bout_round," boss ",roundi(game.b.boss),"/",roundi(game.b.boss_max)," squad ",game.b.recruits," health ",game.b.health," down at ",snappedf(game.b.down_at,.1))
 print("taps on bosses heard ",heard)
 assert(heard>=2)
 print("stage %d switched %d lesson %s picked %d hired %s"%[game.b.stage,switched,game.lesson.done,game.b.picked,game.b.heavies.count])
 assert(game.b.stage==2 and switched>=2 and game.lesson.done and game.b.picked>=0)
 var file:=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
 file.store_string(JSON.stringify({"build":"breakwater-03","hero":"VEGA","state":game.feedback.describe(game),"tick":game.history.size(),"inputs":game.history.get_string_from_ascii()},"",true,true))
 file.close()
 print("Recorded ",game.history.size()," ticks, ",game.b.result,", power ",game.b.picked)
 quit()
