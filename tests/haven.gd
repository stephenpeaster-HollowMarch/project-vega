extends SceneTree
const Game=preload("res://src/main.gd")
const Battle=preload("res://src/battle.gd")
# Green never lies: during a boss attack every green spot is safe by the rules,
# and there always is one.
func _init(): call_deferred("run")
func run():
 var fails:=[]
 for job in [["boss",0],["boss",1],["boss",2],["boss",1,90],["boss",1,450],["boss",2,450],["move",0],["move",1],["move",2],["move",3],["move",3,90]]:
  var g=Game.new()
  root.add_child(g)
  g.set_physics_process(false)
  g.set_process(false)
  g.menu.hide()
  g.select(0)
  g.lesson.done=true
  g.dev_choice(job[0],job[1])
  if job.size()>2: g.steer(Vector2(job[2],700),true)
  var b=g.b
  var seen:=0
  var greens:=0
  for i in 1500:
   b.health=5
   b.recruits=60
   if b.boss>0: b.boss=b.boss_max
   g._physics_process(1.0/60)
   g.knock.hold=0
   if i%9 or b.boss<=0 or not (b.strike_left>0 or b.special_on): continue
   g.battlefield.sync(b,g.x,g.formation)
   if not g.battlefield.danger.haven.visible: continue
   seen+=1
   var free:=0
   for row in [632.0,665.0,700.0,731.0,760.0,786.0]:
    for x in range(44,500,12):
     var spot:Vector3=g.battlefield.actor_world(x,row)
     if not g.battlefield.danger.green(spot.x,spot.z): continue
     free+=1
     if in_front(g,b,Vector2(x,row)): fails.append([job,snappedf(b.time,.01),x,row,"green in front of the blow",b.special.kind])
     if not safe(b,Vector2(x,row)): fails.append([job,snappedf(b.time,.01),x,row,b.strike_lane,b.special.kind if b.special else ""])
   if free>0: greens+=1
  print("haven ",job," frames ",seen," with a green spot ",greens)
  if seen==0 or greens<seen: fails.append([job,"no green",seen,greens])
  g.queue_free()
  await process_frame
 for f in fails.slice(0,12): print("LIE ",f)
 assert(fails.is_empty())
 quit(1 if fails.size() else 0)

func safe(b,at:Vector2)->bool:
 if b.special_on:
  for zone in b.special.zones:
   if zone.has("rect") and zone.rect.has_point(at): return false
   if zone.has("polygon") and Geometry2D.is_point_in_polygon(at,zone.polygon): return false
   if zone.has("center") and inside(at,zone.center,zone.radius): return false
   if zone.has("arm") and b.special.beneath(at,zone,b): return false
 if b.strike_left>0 and not b.special_on:
  match b.stage:
   Battle.Boss.DREADNOUGHT:
    return not inside(at,Vector2(b.mark_x,b.mark_y),b.MARK_HALF)
   Battle.Boss.HIVE_QUEEN: return (0 if at.x<138 else 2 if at.x>402 else 1)!=b.strike_lane
   Battle.Boss.THRESHER: return absf(at.x-b.gap_x)<=b.GAP_HALF
 return true

func inside(at:Vector2,middle:Vector2,wide:float)->bool:
 var dx:=(at.x-middle.x)/wide
 var dz:=(Battle.depth(at.y)-Battle.depth(middle.y))/(wide*Battle.ACROSS*.8)
 return dx*dx+dz*dz<=1

# Red behind a green spot, seen from him: the blow would pass through it.
func in_front(g,b,at:Vector2)->bool:
 if not b.special_on or b.special.FROM.get(b.special.kind,"")=="sky": return false
 var away:=Vector2(0,1) if b.special.zones.all(func(z): return z.has("rect")) else (at-Vector2(270,432)).normalized()
 for step in range(12,170,12):
  var behind:=at+away*step
  if behind.y>786: return false
  if not safe(b,behind): return true
 return false
