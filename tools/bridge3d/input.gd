extends SceneTree
# Sends events through Godot's real input queue, including the mouse events it
# mirrors from the first finger. Calling _input directly would hide those.
const Game=preload("res://src/main.gd")
var game

func _init(): call_deferred("run")

func send(e:InputEvent):
 Input.parse_input_event(e)
 Input.flush_buffered_events()

func screen(pos:Vector2)->Vector2: return root.get_final_transform()*pos

func touch(index:int,pos:Vector2,down:bool):
 var e:=InputEventScreenTouch.new()
 e.index=index
 e.position=screen(pos)
 e.pressed=down
 send(e)

func drag(index:int,pos:Vector2):
 var e:=InputEventScreenDrag.new()
 e.index=index
 e.position=screen(pos)
 e.relative=Vector2.ONE
 send(e)

func click(pos:Vector2,down:bool):
 var e:=InputEventMouseButton.new()
 e.button_index=MOUSE_BUTTON_LEFT
 e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
 e.position=screen(pos)
 e.pressed=down
 send(e)

func move(pos:Vector2):
 var e:=InputEventMouseMotion.new()
 e.button_mask=MOUSE_BUTTON_MASK_LEFT
 e.position=screen(pos)
 send(e)

func key(code:int,down:bool):
 var e:=InputEventKey.new()
 e.keycode=code
 e.pressed=down
 send(e)

func step(count:int):
 for i in count: game._physics_process(1.0/60)

func fresh():
 game.release_steering()
 game.menu.hide()
 game.select(0)
 game.steer(Vector2(270,700),true)
 step(5)
 assert(game.x==270 and game.b.lane==1)

func run():
 assert(Input.is_emulating_mouse_from_touch())
 game=Game.new()
 root.add_child(game)
 game.set_process(false)
 game.set_physics_process(false)
 var scene=game.battlefield
 if not scene:
  quit(2)
  return
 check_gates()
 check_manual_handoff()
 assert(game.shell_escape(76)=="MOVE RIGHT" and game.shell_escape(464)=="MOVE LEFT")
 assert(game.shell_escape(270)=="MOVE")
 # A thumb always wobbles. Every visible pickup must keep the tap that chose it.
 var tapped:=0
 for stance in [76,270,464]:
  for second in range(1,16,2):
   for lane in [0,2]:
    for slot in 10:
     fresh()
     game.x=stance
     scene.follow(stance,1)
     game.b.belt.advance(second,0)
     var item=game.b.belt.tracks[lane][slot]
     var point:Vector2=scene.supply_target(lane,item.y)
     if item.y<240 or item.y>600 or point.x<12 or point.x>528 or point.y>=620: continue
     var end:=76.0 if lane==0 else 464.0
     touch(0,point,true)
     assert(game.b.lane==lane and game.formation.goal==end)
     for offset in [Vector2(1,0),Vector2(-9,6),Vector2(8,-10)]: drag(0,point+offset)
     assert(game.b.lane==lane and game.formation.goal==end)
     tapped+=1
     # A deliberate drag still takes over from the same finger.
     drag(0,Vector2(270,700))
     assert(game.b.lane==1 and game.formation.goal==270)
     touch(0,Vector2(270,700),false)
 assert(tapped>40)
 # Sliding below the playfield keeps steering and never fires the ability.
 fresh()
 touch(0,Vector2(270,840),true)
 for pos in [Vector2(200,860),Vector2(120,872),Vector2(80,900)]: drag(0,pos)
 assert(not game.pending_skill and game.b.lane==0 and game.formation.goal==80)
 step(40)
 assert(game.x==80)
 touch(0,Vector2(80,900),false)
 # A finger that began on the ability never steers, alone or as the second one.
 fresh()
 touch(0,Vector2(450,900),true)
 assert(game.pending_skill)
 drag(0,Vector2(452,800))
 step(40)
 assert(game.x==270 and game.b.lane==1)
 touch(0,Vector2(452,800),false)
 fresh()
 touch(0,Vector2(120,700),true)
 touch(1,Vector2(450,900),true)
 assert(game.pending_skill)
 drag(1,Vector2(450,700))
 assert(game.formation.goal==120)
 drag(0,Vector2(300,700))
 assert(game.formation.goal==300)
 touch(1,Vector2(450,700),false)
 touch(0,Vector2(300,700),false)
 # The first finger regains control after a second one lifts, but only once
 # it really moves.
 fresh()
 touch(0,Vector2(120,700),true)
 touch(1,Vector2(450,700),true)
 drag(0,Vector2(121,700))
 touch(1,Vector2(450,700),false)
 drag(0,Vector2(124,702))
 assert(game.formation.goal==450 and game.b.lane==2)
 drag(0,Vector2(160,700))
 assert(game.formation.goal==160 and game.b.lane==1)
 touch(0,Vector2(160,700),false)
 assert(game.fingers.is_empty() and game.steering_touch==-1)
 # Docked controls must stay tappable above the old pickup cutoff.
 fresh()
 game.b.recruits=256
 game.b.boss=game.b.boss_max
 game.b.time=game.Battle.BOSS_AT+15
 game.b.boss_y=game.Battle.LINE
 game.b.strike_left=.4
 scene.sync(game.b,game.x,game.formation)
 # The bonus panels belong to the older rules, which recordings still use.
 game.b.fierce=false
 for side in [0,2]:
  var panel:Rect2=game.rail_panel(74+196*side)
  for gun in [-1,1]:
   assert(not panel.grow(36).has_point(scene.cannon_screen(gun)))
  for p in [panel.position+Vector2.ONE,panel.get_center(),panel.end-Vector2.ONE]:
   touch(0,p,true)
   assert(game.b.lane==side and game.hold_point.is_finite())
   assert(not game.paused and not game.feedback.modal.visible)
   touch(0,p,false)
 game.b.boss=0
 assert(game.rail_panel(74).position.y==273)
 game.b.fierce=true
 # Mouse follows the same ownership rule.
 fresh()
 click(Vector2(450,900),true)
 move(Vector2(450,700))
 assert(game.formation.goal==270)
 click(Vector2(450,700),false)
 click(Vector2(270,700),true)
 move(Vector2(120,700))
 assert(game.formation.goal==120 and game.b.lane==0)
 click(Vector2(120,700),false)
 move(Vector2(400,700))
 assert(game.formation.goal==120)
 # A key held while Comment is open is released if the window loses focus.
 fresh()
 key(KEY_D,true)
 step(5)
 game.feedback.modal.show()
 game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 game.feedback.modal.hide()
 var stopped:float=game.x
 step(30)
 assert(stopped>270 and game.x==stopped and not game.paused)
 key(KEY_D,false)
 print("Passed ",tapped," pickup taps, thumb slides, ability touches, finger handoff, mouse and focus checks.")
 game.free()
 # Let the audio mixer release stopped Ogg playbacks before shutdown.
 await create_timer(0.6).timeout
 quit()

func check_gates():
 var scene=game.battlefield
 var projected:=0
 for stance in [76,270,464]:
  fresh()
  var b=game.b
  b.time=90
  b.recruits=256
  b.advance_stage()
  b.set_manual(true)
  assert(not game.choosing_gate())
  b.time=b.cleared_at+b.rest()+3.5
  assert(game.choosing_gate())
  scene.follow(stance,1)
  for lane in 3:
   var card:Rect2=game.gate_card(lane)
   for point in [card.position+Vector2.ONE,card.end-Vector2.ONE,card.get_center()]:
    touch(0,point,true)
    drag(0,point+Vector2(3,2))
    touch(0,point,false)
    assert(b.lane==lane and game.formation.goal==76+194*lane)
   var foot:Vector3=scene.world(270,scene.gate_row(b))
   foot.x=(lane-1)*(scene.ROAD_HALF+scene.BELT_WIDTH*.5)
   var point:Vector2=scene.cam.unproject_position(foot+Vector3.UP*5.4)
   if Rect2(0,216,540,540).has_point(point):
    click(point,true)
    click(point,false)
    assert(b.lane==lane and game.formation.goal==76+194*lane)
    projected+=1
  for progress in [0.0,.5,.95,.999]:
   b.time=b.cleared_at+b.rest()+lerpf(Game.Battle.GATE_FROM,Game.Battle.GATE_AT,progress)
   for lane in 3:
    var icon:Rect2=game.gate_icon_rect(lane)
    assert(icon.position.y>=231.99 and icon.end.y<=470.01)
    if Rect2(0,216,540,540).has_point(icon.get_center()):
     assert(game.gate_at(icon.get_center())==lane)
  # A late change must win, even when the camera still faces the other belt.
  var choice:int=2-[76,270,464].find(stance)
  var expected:int=b.powers.offers[choice]
  b.time=b.cleared_at+b.rest()+Game.Battle.GATE_AT-.01
  var tap:Vector2=game.gate_card(choice).get_center()
  touch(0,tap,true)
  touch(0,tap,false)
  step(1)
  assert(b.picked==expected and not game.choosing_gate() and b.manual)
 assert(projected>=5)
 print("Verified 27 gate card taps and ",projected," projected gate clicks.")

func check_manual_handoff():
 fresh()
 var toggle:Vector2=game.AIM_BUTTON.get_center()
 touch(1,toggle,true)
 touch(1,toggle,false)
 touch(0,Vector2(270,300),true)
 assert(game.reticle_drag)
 touch(0,Vector2(270,300),false)
 step(1)
 assert(game.b.manual)
 # A low steering thumb resumes steering after the aiming finger lifts.
 touch(0,Vector2(110,720),true)
 touch(1,Vector2(270,300),true)
 var row:float=game.aim_row
 touch(1,Vector2(270,300),false)
 drag(0,Vector2(430,720))
 assert(not game.reticle_drag and game.aim_row==row and game.formation.goal==430)
 touch(0,Vector2(430,720),false)
 # Reverse the order and cross the floor. The first finger still owns aim.
 touch(0,Vector2(270,320),true)
 touch(1,Vector2(440,720),true)
 touch(1,Vector2(440,720),false)
 drag(0,Vector2(275,680))
 assert(game.reticle_drag and game.aim_row!=row)
 touch(0,Vector2(275,680),false)
 for x in [90,450]:
  touch(0,Vector2(x,700),true)
  for n in 20:
   touch(1,toggle,true)
   touch(1,toggle,false)
   if n%4==3: step(1)
   assert(game.steering_touch==0 and game.formation.goal==x)
  assert(game.b.manual)
  touch(0,Vector2(x,700),false)
 touch(1,toggle,true)
 touch(1,toggle,false)
 step(1)
 assert(not game.b.manual)
 assert(game.aiming_fingers.is_empty())
 var args:=OS.get_cmdline_user_args()
 if args.size()==2 and args[0]=="--save-aim":
  step(480)
  var file:=FileAccess.open(args[1],FileAccess.WRITE)
  file.store_string(JSON.stringify({"build":"breakwater-03","hero":"VEGA","state":game.feedback.describe(game),"tick":game.history.size(),"inputs":game.history.get_string_from_ascii()},"",true,true))
  file.close()
 print("Passed manual aim handoff and 40 rapid side-lane toggles.")
