extends SceneTree
# The weapon canister lies AMONG the soldiers and can still be seen (Stephen, 198, January 1, 9:33 PM: "I want see-through soldiers after all"): while it lies
# there exactly those who stand in front of it turn see-through as whole
# soldiers, before it touches down and not for longer, and all stay where they are. `-- plant`: a view that opens beside it.
const Game=preload("res://src/main.gd")
func _init(): call_deferred("run")
func pod_of(s): return s.pod
func run():
 if not ResourceLoader.exists("res://stage/pod.gd"):
  print("clear: no stage here"); quit(); return
 var plant:="plant" in OS.get_cmdline_user_args()
 var pod=load("res://stage/pod.gd")
 pod.among=4
 var g=Game.new()
 g.save_records=false
 root.add_child(g)
 await process_frame
 g.menu.hide()
 g.choose_level(1)
 g.select(0)
 g.begin_run()
 g.lesson.done=true
 g.films=false
 for i in 4: await process_frame
 var s=g.battlefield
 var b=g.b
 b.opening=b.Opening.NONE
 var wrong:=[]
 var looked:=0
 var moved:=0.0
 var fronts:=0
 for stand in [270.0,150.0,400.0]:
  b.recruits=150
  g.formation.goal=stand
  for i in 90:
   b.health=5
   await process_frame
  b.cores.clear()
  b.cores.drop(b,2,270,230)
  for i in 320:
   b.health=5
   b.recruits=150
   g.formation.goal=stand if i<185 else b.cores.at.x
   await process_frame
   var c=b.cores
   var at:Vector4=s.support.get_shader_parameter("clear_at")
   if plant: at.x+=1.5
   var rest:float=b.time-c.dropped_at-c.FLY
   for n in mini(b.recruits,s.ALLIES_SHOWN): moved=maxf(moved,Vector2(s.shoved[n].x,s.shoved[n].z).length()) if i<150 else moved
   if c.lying and rest>.35:
    looked+=1
    var spot:Vector3=s.actor_world(c.at.x,c.at.y)
    if at.w<.99: wrong.append("the view is open only to %.2f at %.2f s"%[at.w,rest])
    if absf(at.x-spot.x)>.05 or absf(at.z-spot.z)>.05: wrong.append("the view opens at %.1f, %.1f and it lies at %.1f, %.1f"%[at.x,at.z,spot.x,spot.z])
    var eye:Vector3=g.get_viewport().get_camera_3d().global_position
    for n in mini(b.recruits,s.ALLIES_SHOWN):
     var where:=Vector3(s.allies.buffer[n*16+3],s.allies.buffer[n*16+7],s.allies.buffer[n*16+11])
     if s.fallen.has(n) or rest<.6 or pod_of(s).before(where,eye)>.45 or b.health<1: continue
     fronts+=1
     if s.allies.buffer[n*16+15]>.75: wrong.append("soldier %d stands in front of it and is solid (%.2f) at %.2f s"%[n,s.allies.buffer[n*16+15],rest])
   elif c.lying and rest<-.34 and at.w>.01: wrong.append("the view is open %.2f s before it lands"%-rest)
   if i==319 and not c.lying and at.w>.01: wrong.append("the view stays open: %.2f"%at.w)
 if plant:
  print("Planted fault found: %d"%wrong.size() if wrong.size()>50 else "SCRIPT ERROR: the planted fault was NOT found")
  quit(0 if wrong.size()>50 else 1)
  return
 assert(looked>200 and fronts>200,"never looked: %d, %d soldiers in front"%[looked,fronts])
 assert(wrong.is_empty(),"%d times, first: %s"%[wrong.size(),wrong[0] if wrong.size() else ""])
 print("Clear passed: %d pictures, %d looks at a soldier in front, moved at most %.2f m"%[looked,fronts,moved])
 quit()
