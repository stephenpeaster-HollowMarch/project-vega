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
 # `-- left`: the same on the left belt. There she stands with the cannon on the side of the road, and on January 2 the jet had gone past the pods there unnoticed.
 var west:="left" in OS.get_cmdline_user_args()
 var b=g.b
 b.opening=b.Opening.NONE
 while b.time<22.0:
  b.health=5
  b.recruits=150
  g.formation.goal=76.0 if west else 464.0
  b.lane=0 if west else 2
  await process_frame
 b.cores.take(b)
 b.cores.arm=b.cores.FIRE
 b.cores.armed_at=b.time
 var s=g.battlefield
 var jet=s.jet
 var aimed:=0
 var struck:=0
 var past_her:=0
 var wrapped:=0
 var hottest:=0.0
 var widest_off:=-9.0 # how far beside the thing the jet ended at worst
 var seen:=0
 var lit:=0 # pictures in which the thing really burns
 var behind:="behind" in OS.get_cmdline_user_args()
 var moved:=RegEx.create_from_string("to_eye \\* (0\\.\\d+);").search(FileAccess.get_file_as_string("res://stage/goods.gdshader"))
 assert(moved!=null,"goods.gdshader does not say any more how far it moves the things toward the lens")
 var nearer:=float(moved.get_string(1))
 for i in 420:
  b.health=5
  b.recruits=150
  b.lane=0 if west else 2
  b.cores.armed_at=maxf(b.cores.armed_at,b.time-4.0)
  for item in b.belt.tracks[0 if west else 2]: if item.hp>0: item.hp=item.maximum
  await process_frame
  if s.targeted==null or s.targeted.hp<=0: continue
  var at:=INF
  for thing in s.solids: if thing[3]==s.targeted: at=thing[0].z
  if at<s.muzzle_world(s.hero.position.x/s.STRAFE+270,b.hero).z-jet.FAR: continue # out of reach of a flamethrower, her bullets do it
  if jet.blocked: # it has slid past her muzzle already, she can hit nothing there
   past_her+=1
   continue
  aimed+=1
  if jet.met.is_empty() or jet.met[3]!=s.targeted: continue
  struck+=1
  # The jet ends on the thing, not before it and not behind it.
  var tip:Vector3=jet.stream.material_override.get_shader_parameter("tip")
  # At arm's length there is no jet, only the fire where it strikes: what the stream says then is from the picture before.
  # While it swings over to the next one its end comes after by a hand: three quarters of a metre beside the edge is still on it, the fire at its end is wider than that (measured .46, then .58 when she stays on a bursting one a moment longer).
  if jet.stream.visible: widest_off=maxf(widest_off,absf(tip.x-jet.met[0].x)-jet.met[1])
  if jet.stream.visible: assert(absf(tip.x-jet.met[0].x)<=jet.met[1]+.75 and absf(tip.z-jet.met[0].z)<3.0,"the jet ends at %s, the thing stands at %s"%[tip,jet.met[0]])
  if jet.seared.has(s.targeted): hottest=maxf(hottest,jet.seared[s.targeted][0])
  var round_it:=0
  for lick in jet.licks: if absf(lick[1].x-jet.met[0].x)<jet.met[1]*2.4 and absf(lick[1].z-jet.met[0].z)<5.0: round_it+=1
  if round_it>=6: wrapped+=1
  # A list is not a picture: what burns on its front must lie in front of where the shader draws it, or nobody sees it (January 2, hours of polishing flames that were hidden).
  var foot:Vector3=jet.met[0]
  var lens:Vector3=(s.cam.global_position-foot).normalized()
  var drawn:Vector3=foot+lens*nearer*jet.met[2]/.9
  var shift:=lens*3.2 if behind else Vector3.ZERO
  var before:=0
  for lick in jet.licks: if absf(lick[1].x-foot.x)<jet.met[1]*1.1 and (lick[1]-shift-drawn).dot(jet.LENS)>.05: before+=1
  if float(jet.seared.get(s.targeted,[0.0])[0])<.4: continue # it is only just catching fire
  lit+=1
  if before>=5 and (not jet.stream.visible or (tip-shift-drawn).dot(jet.LENS)>-.05): seen+=1
 if behind:
  print("Planted fault found: struck %d, seen on its front %d"%[struck,seen] if lit>60 and seen<lit*.1 else "SCRIPT ERROR: the planted fault was NOT found, struck %d, seen %d"%[struck,seen])
  quit(0 if lit>60 and seen<lit*.1 else 1)
  return
 # Now they break open and the next ones come: never through a thing, closed or open, never a jump, never a fire on the road that is there or gone at once (a reviewer, January 1).
 var through:=0
 var leaps:=0
 var flips:=0
 var sideways:=0
 var hanging:=0 # flames in the air beside a thing that has burst, or on her own people
 var burst:={} # item: when it broke
 var paused:=0
 var planted_sideways:=0
 var planted_hanging:=0
 var planted_leaps:=0

 var opened:=0
 var last_tip:=Vector3.INF
 var last_spot:=Vector2.INF
 var widest:=0.0
 var last_bed:=-1.0
 load("res://stage/jet.gd").flows=true
 for i in 420:
  b.health=5
  b.recruits=150
  b.lane=0 if west else 2
  g.formation.goal=76.0 if west else 464.0
  b.cores.armed_at=maxf(b.cores.armed_at,b.time-4.0)
  await process_frame
  if not jet.stream.visible:
   # Her finger is off the trigger. What is in the air already goes on burning, and is watched too.
   hanging+=loose_flames(s,jet,burst,b.time,false)[0]
   last_bed=jet.bed
   paused+=1
   for thing in s.solids: if thing[3].hp<=0: opened+=1
   last_tip=Vector3.INF
   last_spot=Vector2.INF
   continue
  var ink:ShaderMaterial=jet.stream.material_override
  var ends:Vector3=ink.get_shader_parameter("tip")
  var mouth:Vector3=ink.get_shader_parameter("muzzle")
  if plant: ends+=(ends-mouth).normalized()*12.0 # a jet that does not stop
  # Each planted one is counted, and every single one must be found (Kestrel, Relay 1405: a plant on a beat can fall on empty ground).
  if plant and i%40==10:
   ends=mouth+Vector3(6,0,-2)
   planted_sideways+=1
  var air:Array=loose_flames(s,jet,burst,b.time,plant and i%10==0)
  hanging+=air[0]
  planted_hanging+=air[1]
  # It leaves the cannon forwards, never sideways over her shoulder, and what is torn off flies on, never back to us.
  if absf(ends.x-mouth.x)>mouth.z-ends.z+1.0:
   sideways+=1
   if sideways<4 and not plant: printerr("sideways: picture %d, from %s to %s"%[i,mouth,ends])
  # What was torn off is not gone with the thing: it burns out by itself.
  for thing in s.solids:
   if thing[3].hp<=0: opened+=1
   if thing[0].z>mouth.z-.3 or thing[0].z<ends.z+3.4: continue # far away a thing comes three metres nearer from one picture to the next
   var on:float=lerpf(mouth.x,ends.x,(mouth.z-thing[0].z)/maxf(.1,mouth.z-ends.z))
   if absf(on-thing[0].x)<thing[1]*.8:
    through+=1
    if not plant: printerr("through: picture %d, %s, thing at %s, half %.2f, hp %d, aimed %s, jet from %s to %s, tip %s"%[i,"open" if thing[3].hp<=0 else "closed",thing[0],thing[1],thing[3].hp,s.targeted==thing[3],mouth,ends,jet.tip])
  # What counts is the picture: the end of the jet may not jump across it. 180 metres away three metres are a hair, close to her they are a hand.
  if plant and i%40==20:
   ends+=Vector3(4.0,0,0)
   planted_leaps+=1
  var eye:Camera3D=s.get_viewport().get_camera_3d() if s is Node else null
  var spot:Vector2=eye.unproject_position(ends) if eye else Vector2.INF
  if last_spot!=Vector2.INF and spot!=Vector2.INF:
   var hop:=spot.distance_to(last_spot)/float(eye.get_viewport().get_visible_rect().size.x)
   widest=maxf(widest,hop)
   if hop>.10:
    leaps+=1
    if not plant: printerr("jump: picture %d, %.3f of the width, from %s to %s"%[i,hop,last_tip,ends])
  last_spot=spot
  if last_bed>=0 and absf(jet.bed-last_bed)>.15: flips+=1
  last_tip=ends
  last_bed=jet.bed
 if plant:
  var all_found:bool=planted_sideways>=2 and sideways>=planted_sideways and planted_hanging>=2 and hanging>=planted_hanging and planted_leaps>=2 and leaps>=planted_leaps
  print("%s: sideways %d of %d, flames in the air %d of %d, jumps %d of %d"%["Planted" if all_found else "SCRIPT ERROR: planted and NOT found",sideways,planted_sideways,hanging,planted_hanging,leaps,planted_leaps])
  if through<5: print("SCRIPT ERROR: the fire that goes through things was NOT found: %d"%through)
  print("Planted fault found: aimed in %d pictures, struck in %d"%[aimed,struck] if aimed>60 and struck==0 else "SCRIPT ERROR: the planted fault was NOT found, aimed %d, struck %d"%[aimed,struck])
  quit(0 if all_found and through>=5 and aimed>60 and struck==0 else 1)
  return
 assert(aimed>60,"she aimed at nothing: %d"%aimed)
 assert(past_her<(aimed+past_her)*.2,"in %d of %d pictures the thing is past her muzzle: too often to be left out"%[past_her,aimed+past_her])
 assert(struck>aimed*.9,"she aims at a power-up in %d pictures and the fire strikes it only in %d"%[aimed,struck])
 assert(wrapped>struck*.7,"flames round it only in %d of %d pictures"%[wrapped,struck])
 assert(opened>20,"nothing broke open: %d"%opened)
 assert(through==0,"the jet goes through a thing in %d pictures"%through)
 assert(widest>0.0,"the end of the jet was never measured")
 assert(leaps==0,"the end of the jet jumps %d times, %.3f of the width"%[leaps,widest])
 assert(sideways==0,"the jet leaves the cannon sideways in %d pictures"%sideways)
 assert(hanging==0,"%d flames hang in the air beside something that has burst, or burn on her own people"%hanging)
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
 assert(lit>struck*.6 and seen>lit*.9,"the flames on its front are hidden behind it: seen in %d of %d that burn, %d struck"%[seen,lit,struck])
 print("Flame passed: aimed %d, past her %d, struck %d, flames round it %d, seen on its front %d of %d, hottest %.2f, cooled down; %d looks at open ones, through a thing %d, jumps %d; no jet in %d pictures; at worst its end is %.2f m beside the edge of the thing"%[aimed,past_her,struck,wrapped,seen,lit,hottest,opened,through,leaps,paused,widest_off])
 quit()

# Flames beside a thing that burst more than a tenth of a second ago, and flames where her own people run. Four reviewers in a row saw them (January 2). Returns [found, planted].
const UP_:=Vector3(0,.9703,-.2419)
const SEEN:=.4 # a flame smaller than this is going out, nobody sees it
func loose_flames(s,jet,burst:Dictionary,now:float,plant:bool)->Array:
 var found:=0
 var planted:=0
 for thing in s.solids:
  if thing[3].hp>0: continue
  if not burst.has(thing[3]): burst[thing[3]]=now
  if now-burst[thing[3]]<.16: continue
  if plant:
   jet.licks.append([thing[0].z,thing[0]+Vector3(thing[1]*(1.3 if planted%2==0 else 2.0),2,0),3.0,3.0,0.0,Color.WHITE])
   planted+=1
  for lick in jet.licks:
   if lick[3]<SEEN: continue
   # Fire laid on the road toward the raiders stands on the ground, between the belts. That is no flame in the air (two of those lay between 1.8 and 2.2, looked at January 2).
   var sole:float=(lick[1]-UP_*lick[3]*.487).y
   if sole<.25 and absf(lick[1].x)<7.6 and lick[4]==0.0: continue # road fire stands upright, what licks round a thing always leans (Kestrel, Relay 1456: a low one of those would have slipped through)
   if absf(lick[1].x-thing[0].x)>=thing[1]*2.2 or absf(lick[1].z-thing[0].z)>=3.5: continue
   found+=1
   if not plant: printerr("in the air: %.2f half widths beside it, %.1f m tall, flame at %s, broken %.2f s ago at %s, its heat %s, met %s"%[absf(lick[1].x-thing[0].x)/thing[1],lick[3],lick[1],now-burst[thing[3]],thing[0],jet.seared.get(thing[3],[-1])[0],jet.met.size()>0 and jet.met[3]==thing[3]])
 for one in jet.people: # where they stood when the fire was laid: one who starts running in this very picture cannot be known yet
  for lick in jet.licks:
   if lick[3]<SEEN: continue
   if absf(lick[1].x-one.x)>=1.5 or absf(lick[1].z-one.z)>=2.0: continue
   found+=1
   if not plant: printerr("on her own people: flame at %s, he runs at %s, road fire %.2f, burning things %s, lick %s"%[lick[1],one,jet.bed,jet.seared.values(),lick])
 return [found,planted]
