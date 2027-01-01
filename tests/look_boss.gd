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
 var planted:={}
 var planting:=0.0
 var plant:=OS.get_cmdline_user_args().has("plant") # proof that this check can fail: one jump and one sliding foot, set in on purpose
 while turns<60*130 and (not plant or seen<500) and b.result=="" and b.stage==0:
  turns+=1
  b.health=5
  b.recruits=maxi(40,b.recruits)
  b=g.b # the jump makes a new battle
  if turns==60: g.dev_choice("bare",0) # straight to where his shield is broken: only then he is the solid body this test looks at
  if b.boss>0 and b.swords(): b.boss=maxf(b.boss,b.boss_max*.6)
  if turns%90==0: g.formation.goal=[150.0,270.0,390.0][(turns/90)%3]
  var before:float=b.time
  await process_frame
  # A busy computer puts several ticks into one picture, then everything may go that much further.
  var many:=maxf(1.0,(b.time-before)*60)
  var body=scene.sword.body
  if body==null or not body.visible() or not body.shown() or b.beaten_back(): # thrown back by his own shield he may slide
   was={}
   continue
  var tall:float=scene.BOSS_HEIGHT
  var now:={"at":body.parent.global_position}
  for side in ["Left","Right"]: now[side]=body.place_of(side+"Foot")
  now.low=minf(now.Left.y,now.Right.y)
  now.flies=scene.sword.hop+body.skips>.004 or body.carried!=Vector3.ZERO
  # The planted faults belong to a moment in which he stands: in the air he may fly, and there a foot does not slide.
  var stands:bool=was.size()>0 and not now.flies and not was.flies and not body.begun
  if plant and seen>200 and not planted.has("jump") and stands:
   planted.jump=seen
   now.at+=Vector3(.2*tall,0,0)
  elif plant and planted.has("jump") and seen>planted.jump+40 and not planted.has("slide") and stands:
   planted.slide=seen
   now.Left.x+=.05*tall
   now.Left.y=was.Left.y
   now.low=now.Left.y
  var at:="%.2f s %s"%[b.time,b.special.kind if b.special else "-"]
  if was.size()>0:
   seen+=1
   var gone:float=now.at.distance_to(was.at)/tall
   # In the air he may go as far as he wants: both feet are off the road (his hop, the leap back). On his feet he stays on them.
   var flies:bool=now.flies or was.flies # the picture in which he lands belongs to the leap
   if gone>(.27 if body.begun else .10)*many and (not flies or body.begun): note("he jumps",at+" by %.0f %% of his height"%(gone*100))
   for side in ["Left","Right"]:
    var still:bool=not flies and absf(now[side].y-was[side].y)<.002*tall and now[side].y-now.low<.02*tall
    var slid:float=Vector2(now[side].x-was[side].x,now[side].z-was[side].z).length()/tall
    if still and slid>.022*many: note("a foot slides",at+" %s by %.1f %%"%[side,slid*100])
  if plant and planted.has("slide") and seen>planted.slide+30 and not planted.has("hips"):
   planted.hips=seen
   planting=.3*tall
  # His hips go up and down with the steps, never in one picture.
  now.hips=body.place_of("Hips").y-body.parent.global_position.y+planting
  planting=0.0
  if was.size()>0 and absf(now.hips-was.hips)>.24*tall*many: note("his hips jump",at+" by %.1f %%"%((now.hips-was.hips)/tall*100))
  was=now
 print("boss ",b.boss," bout ",b.bout," stage ",b.stage," result ",b.result)
 print("looked at ",turns," ticks, ",seen," of them with him in the sword fight")
 for what in found: print(what,": ",found[what].size()," times, ",found[what].slice(0,12)," ... later ones: ",found[what].filter(func(x): return not x.begins_with(found[what][0].get_slice(" ",0)+" ")).slice(0,14))
 if plant: print("planted faults found: ",found.size()==3)
 # A check that has seen nothing has found nothing out (January 1: it was green without ever having seen him).
 if seen<300: print("SAW HIM FOR ONLY ",seen," TICKS")
 quit(0 if seen>=300 and found.size()==(3 if plant else 0) else 1)
