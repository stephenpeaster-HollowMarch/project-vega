extends RefCounted
var targeted:=0

func press(game,point:Vector2):
 for down in [true,false]:
  var event:=InputEventScreenTouch.new()
  event.position=point
  event.pressed=down
  game._input(event)

func start(game):
 game.set_physics_process(false)
 game.set_process(false)
 game.level=0
 game.menu.hide()
 game.select(0)
 game.steer(Vector2(270,700),true)

func step(game):
 var b=game.b
 var tick:int=game.history.size()
 if tick%36==0:
  var lane:=1 if b.boss>0 or b.seconds_to_line()<1.9 else (0 if b.recruits<8 else 2)
  if not b.powers.offers.is_empty(): lane=b.powers.offers.find(2) if b.powers.offers.has(2) else 1
  if lane!=1 and b.belt.focus[lane] and b.belt.focus[lane].trap: lane=1
  var spot:float=[70,225+tick%90,470][lane]
  if b.stage==2 and b.boss>0 and b.strike_left>0: spot=b.gap_x
  game.steer(Vector2(spot,700),true)
 # Walkers fall only to a tap. The first one also answers the lesson.
 var walker=null
 for foe in b.foes.active:
  if b.hangs_back(foe) and foe.y>=230: walker=foe
 if walker and b.marked<0 and (game.lesson.phase==game.lesson.FROZEN or game.lesson.done) and b.seconds_to_line()>1.6:
  press(game,game.battlefield.foe_screen(walker))
  assert(game.lesson.done)
  game._physics_process(1.0/60)
  assert(b.marked==walker.id and b.aim_lane()==1)
  targeted+=1
  return
 if b.powers.strikes>0 and b.boss>0 and b.time-b.orbital_at>3:
  var had:int=b.powers.strikes
  press(game,game.ORBITAL_BUTTON.get_center())
  game._physics_process(1.0/60)
  assert(b.powers.strikes==had-1)
  return
 if b.charge>=1: press(game,Vector2(440,905))
 game._physics_process(1.0/60)
