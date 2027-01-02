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
 # Now they break open and the next ones come: never through a thing, closed or open, never a jump, never a fire on the road that is there or gone at once (a reviewer, January 1).
 var through:=0
 var leaps:=0
 var flips:=0
 var sideways:=0
 var backwards:=0
 var gone_at_once:=0
 var were:=0
 var cleared:=-20
 var taken:=0 # how often it was planted: every single one must be found
 var opened:=0
 var last_tip:=Vector3.INF
 var last_spot:=Vector2.INF
 var widest:=0.0
 var last_bed:=-1.0
 load("res://stage/jet.gd").flows=true
 for i in 420:
  b.health=5
  b.recruits=150
  b.lane=2
  g.formation.goal=464.0
  b.cores.armed_at=maxf(b.cores.armed_at,b.time-4.0)
  await process_frame
  if not jet.stream.visible: last_tip=Vector3.INF; last_spot=Vector2.INF; continue
  var ink:ShaderMaterial=jet.stream.material_override
  var ends:Vector3=ink.get_shader_parameter("tip")
  var mouth:Vector3=ink.get_shader_parameter("muzzle")
  if plant: ends+=(ends-mouth).normalized()*12.0 # a jet that does not stop
  if plant and i%40==10: ends=mouth+Vector3(6,0,-2)
  if plant and i%40==12: for one in jet.loose: one[5]=-one[5]
  # Only when there is something to take away: on a fixed beat it fell into her pauses and planted nothing (January 2).
  if plant and i>=cleared+40 and were>=8 and jet.loose.size()>=8:
   jet.loose.clear()
   cleared=i
   taken+=1
  # It leaves the cannon forwards, never sideways over her shoulder, and what is torn off flies on, never back to us.
  if absf(ends.x-mouth.x)>mouth.z-ends.z+1.0:
   sideways+=1
   if sideways<4 and not plant: print("sideways: picture %d, from %s to %s"%[i,mouth,ends])
  for one in jet.loose: if one[5].z>-.3: backwards+=1
  # What was torn off is not gone with the thing: it burns out by itself.
  if were>=8 and jet.loose.size()<were-4: gone_at_once+=1
  were=jet.loose.size()
  for thing in s.solids:
   if thing[3].hp<=0: opened+=1
   if thing[0].z>mouth.z-.3 or thing[0].z<ends.z+3.4: continue # far away a thing comes three metres nearer from one picture to the next
   var on:float=lerpf(mouth.x,ends.x,(mouth.z-thing[0].z)/maxf(.1,mouth.z-ends.z))
   if absf(on-thing[0].x)<thing[1]*.8:
    through+=1
    if not plant: print("through: picture %d, %s, thing at %s, half %.2f, hp %d, aimed %s, jet from %s to %s, tip %s"%[i,"open" if thing[3].hp<=0 else "closed",thing[0],thing[1],thing[3].hp,s.targeted==thing[3],mouth,ends,jet.tip])
  # What counts is the picture: the end of the jet may not jump across it. 180 metres away three metres are a hair, close to her they are a hand.
  if plant and i%40==20: ends+=Vector3(4.0,0,0)
  var eye:Camera3D=s.get_viewport().get_camera_3d() if s is Node else null
  var spot:Vector2=eye.unproject_position(ends) if eye else Vector2.INF
  if last_spot!=Vector2.INF and spot!=Vector2.INF:
   var hop:=spot.distance_to(last_spot)/float(eye.get_viewport().get_visible_rect().size.x)
   widest=maxf(widest,hop)
   if hop>.10:
    leaps+=1
    if not plant: print("jump: picture %d, %.3f of the width, from %s to %s"%[i,hop,last_tip,ends])
  last_spot=spot
  if last_bed>=0 and absf(jet.bed-last_bed)>.15: flips+=1
  last_tip=ends
  last_bed=jet.bed
 if plant:
  if sideways<5 or backwards<5 or taken<2 or gone_at_once<taken: print("SCRIPT ERROR: planted and NOT found: sideways %d, backwards %d, gone at once %d"%[sideways,backwards,gone_at_once])
  else: print("Planted: sideways %d, backwards %d, gone at once %d"%[sideways,backwards,gone_at_once])
  if leaps<5: print("SCRIPT ERROR: the planted jumps were NOT found: %d"%leaps)
  if through<5: print("SCRIPT ERROR: the fire that goes through things was NOT found: %d"%through)
  print("Planted fault found: aimed in %d pictures, struck in %d"%[aimed,struck] if aimed>60 and struck==0 else "SCRIPT ERROR: the planted fault was NOT found, aimed %d, struck %d"%[aimed,struck])
  quit(0 if sideways>=5 and backwards>=5 and taken>=2 and gone_at_once>=taken and leaps>=5 and through>=5 and aimed>60 and struck==0 else 1)
  return
 assert(aimed>60,"she aimed at nothing: %d"%aimed)
 assert(struck>aimed*.9,"she aims at a power-up in %d pictures and the fire strikes it only in %d"%[aimed,struck])
 assert(wrapped>struck*.7,"flames round it only in %d of %d pictures"%[wrapped,struck])
 assert(opened>20,"nothing broke open: %d"%opened)
 assert(through==0,"the jet goes through a thing in %d pictures"%through)
 assert(widest>0.0,"the end of the jet was never measured")
 assert(leaps==0,"the end of the jet jumps %d times, %.3f of the width"%[leaps,widest])
 assert(sideways==0,"the jet leaves the cannon sideways in %d pictures"%sideways)
 assert(backwards==0,"%d tongues fly back to us"%backwards)
 assert(gone_at_once==0,"the loose tongues are gone at once, %d times"%gone_at_once)
 assert(flips==0,"the fire on the road is there or gone at once, %d times"%flips)
 assert(hottest>.9,"it never gets hot: %.2f"%hottest)
 # The fire goes out: it cools down, the soot fades, nothing stays for ever.
 b.cores.clear()
 for i in 330:
  b.health=5
  b.lane=1
  g.formation.goal=270.0
  await process_frame
 assert(jet.seared.is_empty(),"heat or soot stays for ever")
 print("Flame passed: aimed %d, struck %d, flames round it %d, hottest %.2f, cooled down; %d looks at open ones, through a thing %d, jumps %d"%[aimed,struck,wrapped,hottest,opened,through,leaps])
 quit()
