extends SceneTree
# The weapon canister lies free on the road: no soldier in front of it, and its shadow falls where all shadows fall (Stephen, 198, January 1: "I do
# not like how the power up appears over the troops."). Nobody jumps when they make room. `-- plant`: as it was before, the test must say no.
const Game=preload("res://src/main.gd")
func _init(): call_deferred("run")
func run():
 if not ResourceLoader.exists("res://stage/pod.gd"):
  print("pod: no stage here"); quit(); return
 var plant:="plant" in OS.get_cmdline_user_args()
 load("res://stage/pod.gd").among=0 if plant else 1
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
 var looked:=0
 var worst:=9.0
 var jump:=0.0
 var twitches:=0
 for stand in [270.0,150.0,400.0]:
  b.recruits=150
  g.formation.goal=stand
  for i in 90:
   b.health=5
   await process_frame
  b.cores.clear()
  b.cores.drop(b,2,270,230)
  var before:=[]
  var gait:={}
  var held:={} # pictures since he last changed between walking and standing
  for i in 260:
   if i==185: g.formation.goal=b.cores.at.x
   b.health=5
   b.recruits=150
   if i<185: g.formation.goal=stand
   await process_frame
   var now:=[]
   for n in mini(b.recruits,s.ALLIES_SHOWN): now.append(s.ally_place(n)+s.shoved[n])
   for n in mini(before.size(),now.size()): jump=maxf(jump,Vector2(now[n].x-before[n].x,now[n].z-before[n].z).length())
   before=now
   var row:PackedFloat32Array=s.buffers[1]
   var shown:Array=s.ally_order.filter(func(q): return q<now.size())
   for place in shown.size():
    var n:int=shown[place]
    var steps:bool=row[place*16+12]>.5
    held[n]=held.get(n,99)+1
    if gait.has(n) and gait[n]!=steps:
     if held[n]<6: twitches+=1
     held[n]=0
    gait[n]=steps
   if i>=185 or not b.cores.lying or b.time<b.cores.dropped_at+b.cores.FLY+.1: continue
   var at:Vector3=s.actor_world(b.cores.at.x,b.cores.at.y)
   for n in now.size():
    if now[n].z<at.z-.5 or absf(now[n].x-s.hero.position.x)<1.1: continue
    looked+=1
    # And he fires from where he stands (fresh review, January 1: flashes in empty air beside the canister).
    assert(absf(s.ally_muzzle_world(n).x-now[n].x)<1.3,"soldier %d fires %.1f m beside himself"%[n,s.ally_muzzle_world(n).x-now[n].x])
    worst=minf(worst,absf(now[n].x-at.x))
   if not plant:
    var shadow=s.pod.parts[3]
    assert(shadow.visible and shadow.position.x>at.x+.2 and shadow.position.z>at.z+.2,"the shadow does not fall to the side")
 if plant:
  print("Planted fault found: a soldier stands %.2f m from the middle"%worst if worst<=1.25 else "SCRIPT ERROR: the planted fault was NOT found")
  quit(0 if worst<=1.25 else 1)
  return
 assert(looked>1000,"nobody was looked at: %d"%looked)
 assert(worst>1.25,"a soldier stands %.2f m from the middle of the canister, in front of it"%worst)
 assert(twitches==0,"%d times a soldier takes a step for less than a tenth of a second"%twitches)
 assert(jump<.62,"a soldier jumps %.2f m from one picture to the next"%jump)
 print("Pod passed: nobody nearer than %.2f m, %d looked at, longest step in a picture %.2f m, no twitching"%[worst,looked,jump])
 quit()
