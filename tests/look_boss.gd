extends SceneTree
# THE LOOK CHECK, part 3 (Stephen's pick, January 1, 189): boss 1 in his whole fight, tick by tick. A foot that stands on the
# road stays where it is, he never jumps, and his feet never hang in the air while he stands. 3D build only.
const Game=preload("res://src/main.gd")
var found:={}
func _init(): call_deferred("run")
func note(what:String,at:String):
 if not found.has(what): found[what]=[]
 found[what].append(at)
func run():
 var g=Game.new()
 g.save_records=false
 root.add_child(g)
 await process_frame
 g.touch_seen=true
 g.menu.hide()
 g.choose_level(1)
 g.select(0)
 g.begin_run()
 g.lesson.done=true
 g.films=false
 var b=g.b
 b.opening=b.Opening.NONE
 var scene=g.battlefield
 var turns:=0
 var was:={}
 var seen:=0
 while turns<60*130 and b.result=="" and b.stage==0:
  turns+=1
  b.health=5
  b.recruits=maxi(40,b.recruits)
  if b.time<b.boss_at-2 and b.time>3: b.time=b.boss_at-2
  if b.boss>0 and b.bout==b.Bout.GUNS and b.boss_y>=b.LINE-60: b.go_down() # straight on to the second half
  if b.boss>0 and b.swords(): b.boss=maxf(b.boss,b.boss_max*.6)
  if turns%90==0: g.formation.goal=[150.0,270.0,390.0][(turns/90)%3]
  await process_frame
  var body=scene.sword.body
  if body==null or not body.visible() or not body.shown():
   was={}
   continue
  var tall:float=scene.BOSS_HEIGHT
  var now:={"at":body.parent.global_position}
  for side in ["Left","Right"]: now[side]=body.place_of(side+"Foot")
  now.low=minf(now.Left.y,now.Right.y)
  var at:="%.2f s %s"%[b.time,b.special.kind if b.special else "-"]
  if was.size()>0:
   seen+=1
   var gone:float=now.at.distance_to(was.at)/tall
   if gone>.10: note("he jumps",at+" by %.0f %% of his height"%(gone*100))
   for side in ["Left","Right"]:
    var still:bool=absf(now[side].y-was[side].y)<.002*tall and now[side].y-now.low<.02*tall
    var slid:float=Vector2(now[side].x-was[side].x,now[side].z-was[side].z).length()/tall
    if still and slid>.012: note("a foot slides",at+" %s by %.1f %%"%[side,slid*100])
  was=now
 print("boss ",b.boss," bout ",b.bout," stage ",b.stage," result ",b.result)
 print("looked at ",turns," ticks, ",seen," of them with him in the sword fight")
 for what in found: print(what,": ",found[what].size()," times, ",found[what].slice(0,12))
 quit(1 if found.size()>0 else 0)
