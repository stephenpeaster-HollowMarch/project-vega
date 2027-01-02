extends SceneTree
# The flamethrower never goes through a thing on the belt: the jet swings round it, and it breaks on its front (Stephen, 197, January 1: "Could we
# improve the way the flamethrower moves through objects"). `-- plant`: the old straight jet, the test must find it.
const Game=preload("res://src/main.gd")
func _init(): call_deferred("run")
func run():
 if not ResourceLoader.exists("res://stage/jet.gd"):
  print("flame: no stage here"); quit(); return
 var plant:="plant" in OS.get_cmdline_user_args()
 var Jet=load("res://stage/jet.gd")
 Jet.flows=true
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
 var b=g.b
 b.opening=b.Opening.NONE
 while b.time<22.0:
  b.health=5
  b.recruits=150
  g.formation.goal=464.0
  await process_frame
 b.cores.take(b)
 b.cores.arm=b.cores.FIRE
 b.cores.armed_at=b.time
 var s=g.battlefield
 var met:=0
 var through:=0
 var tongues:=0
 var sudden:=0.0
 var last:=0.0
 var since:=0
 for i in 900:
  b.health=5
  b.recruits=150
  b.cores.armed_at=maxf(b.cores.armed_at,b.time-4.0)
  if i==450: g.formation.goal=76.0
  for side in [0,2]:
   for item in b.belt.tracks[side]: if item.hp>0: item.hp=item.maximum
  await process_frame
  var jet=s.jet
  sudden=maxf(sudden,absf(jet.bent-last)) if i>1 else 0.0
  last=jet.bent
  since=since+1 if not jet.met.is_empty() else 0
  if since<16: continue
  met+=1
  # Where the jet is beside the thing: off is the straight way, bent is how far it has swung over.
  var beside:float=absf(float(jet.met[4])+(0.0 if plant else jet.bent))
  if beside<float(jet.met[1])*.85 and absf(jet.bent)<2.4: through+=1
  if jet.licks.size()>20: tongues+=1
 if plant:
  print("Planted fault found: %d of %d pictures go through"%[through,met] if through>met*.2 else "SCRIPT ERROR: the planted fault was NOT found, %d of %d"%[through,met])
  quit()
  return
 assert(met>40,"the jet met nothing: %d"%met)
 assert(through<met*.06,"the jet goes through a thing in %d of %d pictures"%[through,met])
 assert(sudden<.95,"the jet jumps %.2f m from one picture to the next"%sudden)
 print("Flame passed: %d pictures beside a thing, %d through it, widest swing in a picture %.2f m"%[met,through,sudden])
 quit()
