extends SceneTree
# THE LOOK CHECK, part 2 (Stephen's pick, January 1, 189): the running game itself, tick by tick, in all three waves and boss
# fights. Nobody of the squad, and not she, may jump, float, sink or glide. What he finds by eye gets a line here. 3D build only.
const Game=preload("res://src/main.gd")
const JUMP:=.76 # metres in one sixtieth of a second: a blast throws nobody faster (the first boss throws them at .7206 to .7217 as he steps in, measured January 2)
# January 2: until tonight this check stopped in the first picture of wave two, because the clock of a battle never starts again (found by Ember by reading, Relay 1329).
# So every wave and every boss fight is entered on its own, and in each one somebody has to have been seen.
const SCENES:=[[0,false],[0,true],[1,false],[1,true],[2,false],[2,true]]
const TICKS:=900
const ENOUGH:=4000 # soldiers compared in each scene, or the check has seen nobody
var found:={}
func _init(): call_deferred("run")
func note(what:String,at:String):
 if not found.has(what): found[what]=[]
 if found[what].size()<4: found[what].append(at)
func run():
 var who:=0
 var args:=OS.get_cmdline_user_args()
 if args.size()>0: who=int(args[0])
 var plant:=args.size()>1 # proof that this check can fail: once a soldier, once she herself is somewhere else
 var g=Game.new()
 g.save_records=false
 root.add_child(g)
 await process_frame
 g.touch_seen=true
 g.menu.hide()
 g.choose_level(1)
 g.select(who)
 g.begin_run()
 g.lesson.done=true
 g.films=false
 var scene=g.battlefield
 for what in SCENES:
  g.dev_jump(what[0],what[1])
  for i in 3: await process_frame
  var b=g.b
  b.opening=b.Opening.NONE
  var name:="%s %d"%["boss" if what[1] else "wave",what[0]+1]
  var was:=PackedFloat32Array()
  var many_was:=0
  var her:Vector3=scene.hero.position
  var seen:=0
  var turns:=0
  while turns<TICKS and b.result=="":
   turns+=1
   b.health=5
   b.recruits=maxi(30,b.recruits)
   # She wanders from lane to lane, as a player does.
   if turns%150==0: g.formation.goal=[150.0,270.0,390.0][(turns/150)%3]
   var before:float=b.time
   await process_frame
   # A busy computer puts several ticks into one picture: then everybody may go that much further.
   var reach:=JUMP*maxf(1.0,(b.time-before)*60)
   var at:="%.2f s"%b.time
   var gone:float=(scene.hero.position+(Vector3.RIGHT*1.5 if plant and turns==700 else Vector3.ZERO)).distance_to(her)
   if gone>reach: note(name+": she jumps",at+" by %.2f m"%gone)
   her=scene.hero.position
   var now:PackedFloat32Array=scene.allies.buffer
   if plant and turns==600 and now.size()>40: now[16*3+3]+=1.5
   var many:int=scene.allies.visible_instance_count
   if was.size()==now.size():
    for i in mini(many,many_was): # whoever was not drawn a moment ago has no place to jump from
     var k:=i*16
     if now[k+15]<.5 or was[k+15]<.5: continue
     seen+=1
     var step:=Vector3(now[k+3]-was[k+3],now[k+7]-was[k+7],now[k+11]-was[k+11]).length()
     if int(now[k+14])%64==int(was[k+14])%64 and step>reach: note(name+": a soldier jumps",at+" place %d by %.2f m"%[int(now[k+14])%64,step])
   was=now.duplicate()
   many_was=many
  print(name,": ",turns," ticks, ",seen," soldiers compared, stage ",b.stage+1,", ",b.result)
  if seen<ENOUGH or b.stage!=what[0]: note("NOTHING SEEN",name+" %d soldiers, stage %d"%[seen,b.stage+1])
 for what in found: print(what,": ",found[what])
 var planted:=0
 for what in SCENES:
  var name:="%s %d"%["boss" if what[1] else "wave",what[0]+1]
  planted+=int(found.has(name+": she jumps"))+int(found.has(name+": a soldier jumps"))
 if plant: print("planted faults found: ",planted," of ",SCENES.size()*2)
 quit(0 if plant and planted==SCENES.size()*2 and found.size()==planted or not plant and found.is_empty() else 1)
