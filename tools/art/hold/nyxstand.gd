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
var picked_for:=-9.0
var ran:=false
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
 # Chosen once for every shot, as soon as the last one is out. Those on the side where she carries the cannon come first.
 var n:=0
 var sum:=Vector2.ZERO
 var x:float=s.hero.position.x
 var speed:=(x-was_x)*60.0 if absf(x-was_x)<1.0 else 0.0
 was_x=x
 # Who runs looks ahead: where will she be when the next shot goes? She fires three times a second.
 var ahead:=Vector3(speed*clampf(.333-(b.time-shot_at),0,.333),0,0)
 var middle:Vector2=s.on_glass(s.hero.position+ahead+Vector3(0,2.6,0))
 var hind:Vector2=s.on_glass(s.hero.position+ahead+Vector3(REAR.x*unit*f.hip_side,REAR.y*unit,0))
 var since_last:float=b.time-shot_at
 var there:bool=marked_id>=b.first_id and not b.gone.has(marked_id) and marked_id-b.first_id<b.threats.size()-b.head
 # And once more when she starts or stops running: then another one stands right.
 var runs:=absf(speed)>1.0
 if since_last>=.06 and (picked_for!=shot_at or f.hip_side!=side_was or runs!=ran and since_last<.27 or not there and since_last>.4) or marked_id<0:
  picked_for=shot_at
  ran=runs
  var best:=-1
  var near:=INF
  var first:=-1.0
  for i in range(b.head,b.threats.size()):
   if b.gone.has(b.first_id+i-b.head): continue
   if first<0: first=b.threats[i]
   if b.threats[i]<minf(first,b.engage_y)-22.0 and best>=0: break # so far they come until the next shot
   var ex:float=b.enemy_x(b.first_id+i-b.head,true)
   var off:=absf(ex-looked)
   # Seen from the weapon on her hip: so far across her own body it cannot point.
   var there_at:Vector2=s.enemy_screen(ex,b.enemy_y(i-b.head))
   if rad_to_deg(atan2(there_at.x-hind.x,hind.y-there_at.y))*f.hip_side<-9.0: off+=400.0
   if off<near:
    near=off
    best=i
  if best>=0: marked_id=b.first_id+best-b.head
  there=best>=0
 if there:
  looked=b.enemy_x(marked_id,true)
  at=s.enemy_screen(looked,b.enemy_y(marked_id-b.first_id))
  g.reactions.gunfire.look_x=looked
 if n>0:
  var mid:Vector2=s.on_glass(s.hero.position+Vector3(0,2.6,0))
  f.aim_crowd=lerpf(f.aim_crowd,rad_to_deg(atan2(sum.x/n-mid.x,mid.y-sum.y/n)),.15)
 # A power-up on the belt is a target only when she keeps at it, not for two pictures on the way.
 if b.aim_lane()==1 or not b.belt: supply_since=b.time
 elif b.time-supply_since>.3: at=s.supply_target(b.aim_lane(),b.belt.last_hit.y if b.belt.last_hit else 354.0)
 if at==Vector2.INF: return
 if not leaving: aimed=at
 f.aim_mid=rad_to_deg(atan2(at.x-middle.x,middle.y-at.y))
 # Aimed from the weapon and not from the middle of her: a line through its rear end and its open end.
 rear=s.on_glass(s.hero.position+ahead+Vector3(REAR.x*unit*f.hip_side,REAR.y*unit,0))
 var wish:=clampf(rad_to_deg(atan2(at.x-rear.x,rear.y-at.y)),-75.0,75.0)
 if f.hip_side!=side_was:
  side_was=f.hip_side
  f.aim_to=wish
 # A few degrees beside him is good enough: the cannon is heavy, she does not follow every step.
 if leaving: return
 f.aim_to=f.drawn_at if absf(wish-f.drawn_at)<6.5 else wish

# How far the bolt one sees leaves beside the barrel.
func bolt(g,open_end:Vector2,barrel:float)->String:
 var fresh:Array=g.reactions.gunfire.fresh
 if fresh.is_empty(): return "-"
 var to:Vector2=fresh[-1][1]
 return str(roundi(absf(rad_to_deg(atan2(to.x-open_end.x,open_end.y-to.y))-barrel)))
