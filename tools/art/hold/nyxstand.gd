extends SceneTree
# Vega stands and fires, runs right, stands, runs left, stands, back to the middle. Every second tick one picture
const Game=preload("res://src/main.gd")
var shots:=-1
var i_now:=0
var shot_now:=0
var aimed:=Vector2.ZERO
const REAR:=Vector2(107,310)
var shot_at:=-9.0
var wished:=0.0
var looked:=270.0
var marked_id:=-1
var was_x:=0.0
var supply_since:=0.0
var side_was:=0.0
var wished_at:=-9.0
func _init(): call_deferred("run")
func run():
 seed(5)
 var out:=OS.get_environment("OUT"); DirAccess.make_dir_recursive_absolute(out)
 var g=Game.new(); g.save_records=false; root.add_child(g); await process_frame
 g.touch_seen=true; g.menu.hide(); g.choose_level(1); g.select(1); g.begin_run(); g.lesson.done=true; g.films=false
 for i in 6: await process_frame
 RenderingServer.render_loop_enabled=false
 var b=g.b
 b.opening=b.Opening.NONE
 var late:=float(OS.get_environment("FROM")) if OS.get_environment("FROM")!="" else 3.0
 while b.time<late:
  b.health=5
  if late>10: b.recruits=90
  await process_frame
 var plan:={0:270.0,70:270.0,150:900.0,230:-900.0,330:270.0}
 var shot:=0
 for i in 410:
  if late>10: b.recruits=90
  RenderingServer.render_loop_enabled=i>=70
  b.health=5
  if plan.has(i): g.formation.goal=clampf(plan[i],76.0,464.0) # as the game itself does, never over the railing
  i_now=i
  shot_now=shot
  next_foe(g)
  await process_frame
  if i>=74 and i%2==0: root.get_texture().get_image().save_jpg("%s/%03d.jpg"%[out,shot],.93); shot+=1
 print("done nyx ",shot," result ",b.result); quit()

# Who is hit by the next shot is known beforehand: the front-most one in reach. She turns to him in time.
func next_foe(g):
 var b=g.b; var s=g.battlefield
 if not "aim_to" in s.nyx_film: return
 var f=s.nyx_film
 if b.shot_number!=shots:
  shots=b.shot_number
  shot_at=b.time
  # Every shot is measured: the barrel in the picture against the way to the enemy it hits.
  if i_now>=74:
   var open_end:Vector2=s.on_glass(s.hero.position+f.tip)
   var way:=rad_to_deg(atan2(aimed.x-open_end.x,open_end.y-aimed.y))
   print("SHOT picture ",shot_now," barrel ",roundi(f.drawn_at)," enemy ",roundi(way)," off ",roundi(absf(way-f.drawn_at))," hip ",f.hip_side," ",f.state," bolt ",bolt(g,open_end,f.drawn_at),"  BEHIND HER" if f.tucked else "")
 # She stays on the one she has hit until the shot has left.
 f.since_shot=b.time-shot_at
 var leaving:bool=b.time-shot_at<.10
 var unit:float=f.TALL/float(f.doll.tall) if f.doll else 0.0
 var rear:Vector2=s.on_glass(s.hero.position+Vector3(REAR.x*unit*f.hip_side,REAR.y*unit,0))
 var at:=Vector2.INF
 # A shot hits everybody who has come into range, one in the first seconds, later ten and more. Who of them it is that dies is the game's business and stays as it is.
 # She looks at the one of them who stands nearest to where she is aiming already: so she works her way across instead of jumping about.
 var i:int=b.head
 var best:=-1
 var near:=INF
 var n:=0
 var sum:=Vector2.ZERO
 while i<b.threats.size():
  if not b.gone.has(b.first_id+i-b.head):
   if best>=0 and b.threats[i]<b.engage_y-6.0: break
   var off:=absf(b.enemy_x(b.first_id+i-b.head,true)-looked)
   if off<near:
    near=off
    best=i
  i+=1
 if best>=0:
  at=s.enemy_screen(b.enemy_x(b.first_id+best-b.head,true),b.enemy_y(best-b.head))
  # Chosen once after each shot, and kept until that one is down: no looking about in between.
  var id:int=b.first_id+best-b.head
  var still:bool=marked_id>=b.first_id and not b.gone.has(marked_id) and marked_id-b.first_id<b.threats.size()-b.head
  if not still: marked_id=id
  var at_index:int=b.head+marked_id-b.first_id
  at=s.enemy_screen(b.enemy_x(marked_id,true),b.enemy_y(at_index-b.head))
  looked=b.enemy_x(marked_id,true)
  g.reactions.gunfire.look_x=looked
 if n>0:
  var mid:Vector2=s.on_glass(s.hero.position+Vector3(0,2.6,0))
  f.aim_crowd=lerpf(f.aim_crowd,rad_to_deg(atan2(sum.x/n-mid.x,mid.y-sum.y/n)),.15)
 # A power-up on the belt is a target only when she keeps at it, not for two pictures on the way.
 if b.aim_lane()==1 or not b.belt: supply_since=b.time
 elif b.time-supply_since>.3: at=s.supply_target(b.aim_lane(),b.belt.last_hit.y if b.belt.last_hit else 354.0)
 if at==Vector2.INF: return
 if not leaving: aimed=at
 # Who runs looks ahead: on which side of her will he be when the next shot goes? She fires three times a second.
 var x:float=s.hero.position.x
 var speed:=(x-was_x)*60.0 if absf(x-was_x)<1.0 else 0.0
 was_x=x
 var middle:Vector2=s.on_glass(s.hero.position+Vector3(speed*clampf(.333-(b.time-shot_at),0,.333),2.6,0))
 f.aim_mid=rad_to_deg(atan2(at.x-middle.x,middle.y-at.y))
 # Aimed from the weapon and not from the middle of her: a line through its rear end and its open end.
 var wish:=clampf(rad_to_deg(atan2(at.x-rear.x,rear.y-at.y)),-75.0,75.0)
 # A target that is there for two or three pictures only is no reason to swing the cannon. A change of hands is: the line starts somewhere else.
 if f.hip_side!=side_was:
  side_was=f.hip_side
  f.aim_to=wish
  wished=wish
 if absf(wish-wished)>12.0: wished_at=b.time
 wished=wish
 if leaving or b.time-wished_at<.06 and absf(wish-f.aim_to)>12.0: return
 f.aim_to=wish

# How far the bolt one sees leaves beside the barrel.
func bolt(g,open_end:Vector2,barrel:float)->String:
 var fresh:Array=g.reactions.gunfire.fresh
 if fresh.is_empty(): return "-"
 var to:Vector2=fresh[-1][1]
 return str(roundi(absf(rad_to_deg(atan2(to.x-open_end.x,open_end.y-to.y))-barrel)))
