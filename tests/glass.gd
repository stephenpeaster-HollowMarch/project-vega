extends SceneTree
# Only soldiers who are alive can be made of glass. Whoever has fallen stayed in the list with his last value and was painted as a ghost on the empty road
# (found by Codex, Relay 1147, January 2: an extra draw after 24 soldiers became 8).
const Game=preload("res://src/main.gd")
func _init(): call_deferred("run")
func run():
 if not ResourceLoader.exists("res://stage/pod.gd"):
  print("glass: no stage here"); quit(); return
 load("res://stage/pod.gd").among=4
 var g=Game.new()
 g.save_records=false
 root.add_child(g)
 await process_frame
 g.menu.hide(); g.choose_level(1); g.select(0); g.begin_run()
 g.lesson.done=true
 g.films=false
 for i in 4: await process_frame
 var s=g.battlefield
 var b=g.b
 b.opening=b.Opening.NONE
 var glass:=0 # pictures in which somebody was made of glass
 var ghosts:=0
 var first:=""
 for plan in [[24,8],[24,1],[24,0],[60,3]]:
  for i in 200:
   b.health=5
   b.recruits=plan[0] if i<120 else plan[1]
   if i==30:
    b.cores.clear()
    b.cores.drop(b,2,270,230)
   g.formation.goal=270.0
   await process_frame
   var there:int=mini(b.recruits,s.ALLIES_SHOWN)
   if not s.clear_ones or not s.clear_ones.visible: continue
   var n:int=s.clear_ones.multimesh.visible_instance_count
   var data:PackedFloat32Array=s.clear_ones.multimesh.buffer
   glass+=1
   for k in n:
    var who:=int(data[k*16+14])%64
    if who>=there:
     ghosts+=1
     if first=="": first="%d soldiers left, number %d is still painted in glass (%.2f)"%[there,who,data[k*16+15]]
   if there==0 and n==0: ghosts+=1
 assert(glass>60,"never looked: %d pictures with glass"%glass)
 assert(ghosts==0,"%d ghosts, first: %s"%[ghosts,first])
 print("Glass passed: %d pictures with glass soldiers, none of them fallen"%glass)
 quit()
