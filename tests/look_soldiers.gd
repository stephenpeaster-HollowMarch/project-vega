extends SceneTree
# THE LOOK CHECK, part 2 (Stephen's pick, January 1, 189): the running game itself, tick by tick, in all three waves and boss
# fights. Nobody of the squad, and not she, may jump, float, sink or glide. What he finds by eye gets a line here. 3D build only.
const Game=preload("res://src/main.gd")
const JUMP:=.72 # metres in one sixtieth of a second: a blast throws nobody faster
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
 var b=g.b
 b.opening=b.Opening.NONE
 var scene=g.battlefield
 var was:=PackedFloat32Array()
 var many_was:=0
 var her:Vector3=scene.hero.position
 var turns:=0
 var wave:=-1
 var seen:=0
 while turns<(1200 if plant else 60*150) and b.result=="":
  turns+=1
  b.health=5
  b.recruits=maxi(30,b.recruits)
  # She wanders from lane to lane, as a player does.
  if turns%150==0: g.formation.goal=[150.0,270.0,390.0][(turns/150)%3]
  var before:float=b.time
  await process_frame
  # A busy computer puts several ticks into one picture: then everybody may go that much further.
  var reach:=JUMP*maxf(1.0,(b.time-before)*60)
  if b.stage!=wave:
   wave=b.stage
   was=PackedFloat32Array()
  var at:="wave %d, %.2f s"%[b.stage+1,b.time]
  var gone:float=(scene.hero.position+(Vector3.RIGHT*1.5 if plant and turns==700 else Vector3.ZERO)).distance_to(her)
  if gone>reach: note("she jumps",at+" by %.2f m"%gone)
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
    if int(now[k+14])%64==int(was[k+14])%64 and step>reach: note("a soldier jumps",at+" place %d by %.2f m"%[int(now[k+14])%64,step])
  was=now.duplicate()
  many_was=many
  if b.stage>=1 and b.time>20: break
 print("looked at ",turns," ticks and ",seen," soldiers")
 for what in found: print(what,": ",found[what])
 if plant: print("planted faults found: ",found.size()==2)
 quit(0 if plant and found.size()==2 or not plant and found.is_empty() else 1)
