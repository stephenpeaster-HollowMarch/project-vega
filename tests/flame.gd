extends SceneTree
# The fire HITS what stands in its way (Stephen, 197, January 1: "You're not just making the flames "avoid" the powerups, are you?"). When she shoots at a
# power-up the jet ends on it, flames stick out round it, it gets hot and sooty, and it cools down again afterwards. `-- plant`: fire that touches nothing.
const Game=preload("res://src/main.gd")
func _init(): call_deferred("run")
func run():
 if not ResourceLoader.exists("res://stage/jet.gd"):
  print("flame: no stage here"); quit(); return
 var plant:="plant" in OS.get_cmdline_user_args()
 load("res://stage/jet.gd").flows=not plant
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
  b.lane=2
  await process_frame
 b.cores.take(b)
 b.cores.arm=b.cores.FIRE
 b.cores.armed_at=b.time
 var s=g.battlefield
 var jet=s.jet
 var aimed:=0
 var struck:=0
 var wrapped:=0
 var hottest:=0.0
 for i in 420:
  b.health=5
  b.recruits=150
  b.lane=2
  b.cores.armed_at=maxf(b.cores.armed_at,b.time-4.0)
  for item in b.belt.tracks[2]: if item.hp>0: item.hp=item.maximum
  await process_frame
  if s.targeted==null or s.targeted.hp<=0: continue
  aimed+=1
  if jet.met.is_empty() or jet.met[3]!=s.targeted: continue
  struck+=1
  # The jet ends on the thing, not before it and not behind it.
  var tip:Vector3=jet.stream.material_override.get_shader_parameter("tip")
  assert(absf(tip.x-jet.met[0].x)<=jet.met[1] and absf(tip.z-jet.met[0].z)<3.0,"the jet ends at %s, the thing stands at %s"%[tip,jet.met[0]])
  if jet.seared.has(s.targeted): hottest=maxf(hottest,jet.seared[s.targeted][0])
  var round_it:=0
  for lick in jet.licks: if absf(lick[1].x-jet.met[0].x)<jet.met[1]*2.4 and absf(lick[1].z-jet.met[0].z)<5.0: round_it+=1
  if round_it>=6: wrapped+=1
 if plant:
  print("Planted fault found: aimed in %d pictures, struck in %d"%[aimed,struck] if aimed>60 and struck==0 else "SCRIPT ERROR: the planted fault was NOT found, aimed %d, struck %d"%[aimed,struck])
  quit()
  return
 assert(aimed>60,"she aimed at nothing: %d"%aimed)
 assert(struck>aimed*.9,"she aims at a power-up in %d pictures and the fire strikes it only in %d"%[aimed,struck])
 assert(wrapped>struck*.7,"flames round it only in %d of %d pictures"%[wrapped,struck])
 assert(hottest>.9,"it never gets hot: %.2f"%hottest)
 # The fire goes out: it cools down, the soot fades, nothing stays for ever.
 b.cores.clear()
 for i in 330:
  b.health=5
  b.lane=1
  g.formation.goal=270.0
  await process_frame
 assert(jet.seared.is_empty(),"heat or soot stays for ever")
 print("Flame passed: aimed %d, struck %d, flames round it %d, hottest %.2f, cooled down"%[aimed,struck,wrapped,hottest])
 quit()
