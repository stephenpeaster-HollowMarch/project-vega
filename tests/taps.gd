extends SceneTree
const Game=preload("res://src/main.gd")
const Battle=preload("res://src/battle.gd")
const Formation=preload("res://src/formation.gd")
func _init(): call_deferred("run")
# Tap to move, the wide front line and the lock, with real finger events.
var g
func touch(at:Vector2,down:bool,index:=0):
 var e:=InputEventScreenTouch.new()
 e.index=index
 e.position=at
 e.pressed=down
 g._input(e)
func drag(at:Vector2,index:=0):
 var e:=InputEventScreenDrag.new()
 e.index=index
 e.position=at
 g._input(e)
func play(ticks:int):
 for i in ticks:
  g.b.health=5
  g.b.recruits=60
  g._physics_process(1.0/60)
  g.press_time+=1.0/60 # counted with the pictures in the game
  g.knock.hold=0
func tap(at:Vector2,ticks:=5):
 touch(at,true)
 play(ticks)
 touch(at,false)
func fresh():
 g.begin_run()
 g.lesson.done=true
 g.b.opening=Battle.Opening.NONE
 g.b.recruits=60
 play(30)

func run():
 g=Game.new(); g.save_records=false; root.add_child(g); await process_frame
 g.set_physics_process(false); g.menu.hide(); g.select(0)
 if not g.in_3d() or not g.battlefield:
  print("taps ok, no stage here"); quit(); return
 # The halves run side by side: "move", "front", or both without a word.
 var part:=OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size()>0 else ""
 if part!="front": walk()
 if part!="move": front()
 quit()

func walk():
 fresh()
 # A short tap sends her there, across and up or down.
 for spot in [Vector2(180,690),Vector2(360,780),Vector2(270,640)]:
  tap(spot)
  assert(absf(g.formation.goal-spot.x)<1.5 and absf(g.formation.goal_row-spot.y)<1.5,"tap %s went to %.0f %.0f"%[spot,g.formation.goal,g.formation.goal_row])
  play(45)
  assert(absf(g.x-spot.x)<3 and absf(g.formation.row-spot.y)<3,"she never came to %s"%spot)
 # Down where the thumb rests it is left and right only.
 var row:float=g.formation.goal_row
 tap(Vector2(200,848))
 assert(g.formation.goal_row==row and absf(g.formation.goal-200)<1.5)
 play(5)
 # Holding is not a tap, and a drag moves her as ever.
 row=g.formation.goal_row
 tap(Vector2(300,780),40)
 assert(g.formation.goal_row==row,"a long press moved her down")
 touch(Vector2(270,740),true)
 for k in 10:
  drag(Vector2(270,740-k*8))
  play(1)
 assert(g.formation.goal_row<row-20 or row<=Formation.ROW_TOP+40)
 var pulled:float=g.formation.goal_row
 touch(Vector2(270,668),false)
 assert(g.formation.goal_row==pulled,"letting go after a drag counted as a tap")
 # The weapon at the start floats above the road: a tap on it is enough to get it.
 fresh()
 g.b.open_run(true)
 g.formation.row=Formation.ROW_LOW
 g.formation.goal_row=Formation.ROW_LOW
 for n in 600:
  if not g.b.entering(): break
  play(1)
 assert(g.b.bare() and not g.b.entering())
 tap(g.battlefield.on_glass(g.battlefield.actor_world(Battle.WEAPON_SPOT.x,Battle.WEAPON_SPOT.y)+Vector3.UP*2.6))
 play(150)
 assert(not g.b.bare(),"she did not run to the weapon, goal %.0f %.0f"%[g.formation.goal,g.formation.goal_row])
 print("taps ok: walking")

func front():
 # Locked onto a mortar: everywhere ahead of her is the front line.
 fresh()
 g.b.foes.enlist(Battle.Foes.Kind.WALKER,g.b.time,100000)
 var foe=g.b.foes.active[-1]
 foe.x=330
 foe.y=Battle.Foes.HOLD_Y
 play(10)
 foe.fire_at=INF
 assert(Battle.can_mark(foe))
 var tried:=0
 for y in [110,180,250,330,410,490,570]:
  for x in [50,200,280,330,400,490]:
   var at:Vector2=g.battlefield.foe_screen(foe)
   g.b.mark(g.b.foes.active.find(foe))
   g.b.waiting_mark=-1
   assert(g.b.marked==foe.id)
   var pos:=Vector2(x,y)
   tap(pos,1)
   play(1)
   tried+=1
   if pos.distance_to(at)<32: continue
   assert(g.b.marked<0,"a tap at %s kept the lock, he is at %s"%[pos,at])
   assert(foe.hp>0)
 # And her own ground still means: walk.
 g.b.mark(g.b.foes.active.find(foe))
 g.formation.goal_row=731
 play(5)
 tap(Vector2(210,720))
 play(2)
 assert(g.b.marked==foe.id and absf(g.formation.goal-210)<1.5,"a step let go of him")
 print("taps ok: ",tried," places ahead of her")
