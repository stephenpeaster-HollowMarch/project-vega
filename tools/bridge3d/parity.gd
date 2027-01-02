extends SceneTree
const Game=preload("res://src/main.gd")
const Battle=preload("res://src/battle.gd")
const Tunes=preload("res://src/tunes.gd")

func _init():
 call_deferred("run")

const Coins=preload("res://stage/coins.gd")

func check_coin_prefix():
 var parent:=Node3D.new()
 var coins:=Coins.new(parent)
 var b=Battle.new(Battle.Hero.VEGA,true)
 b.showy=true
 b.keen=true
 b.advance_stage()
 var box={"size":3.0,"mouth":Vector3.UP,"place":Vector3.ZERO}
 for rank in Coins.MANY.size():
  var many:int=Coins.MANY[rank]
  var duration:float=Battle.CHEST_PAYS[rank]-(60.0/130*4 if rank==0 else 0.0)
  assert(Coins.chest_prefix(many,0,duration)==ceili(many*.16))
  assert(Coins.chest_prefix(many,duration,duration)==many)
  b.ranks[-1]=rank
  b.cleared_at+=1.0
  var opening:=Coins.chest_prefix(many,0,duration)
  var mouth:Vector3=box.mouth
  coins.fill_chest(b,box,opening)
  assert(coins.prepared==mini(many,maxi(opening,32)))
  box.mouth+=Vector3.UP
  coins.fill_chest(b,box,many)
  assert(coins.prepared==many and coins.chest_mouth==mouth)
  # Include each coin even at the earliest possible birth with zero jitter.
  for i in many:
   var earliest:=0.0 if i<many*.16 else duration*(float(i)/many*.97)
   assert(Coins.chest_prefix(many,earliest,duration)>i)
 parent.free()

func run():
 check_coin_prefix()
 # Stable ID mapping even when the live queue drops its front ranks.
 var previous:=0
 for row in 128:
  var columns:={}
  var strides:={}
  for i in 17:
   var id:=row*17+i
   var x:=Battle.enemy_x(id,true)
   assert(x>=196 and x<=344)
   var col:=roundi((x-270)/9.0)
   columns[col]=true
   if id>0:
    var stride:=posmod(col-previous,17)
    assert(stride>=4 and stride<=13)
    strides[stride]=true
   previous=col
  assert(columns.size()==17 and strides.size()>=5)
 var game=Game.new()
 # The reference battle has no hit-stop, so the shown one must not pause.
 game.knock.stops=false
 game.lesson.done=true
 root.add_child(game)
 var scene=game.battlefield
 if not scene:
  quit(2)
  return
 # Full shot history stays bounded. Empty frames, pre-contact and
 # expired hits must hide all geometry on the following redraw.
 var hits:=PackedVector4Array()
 for id in Game.Reactions.HIT_LIMIT:
  hits.append(Vector4(Battle.enemy_x(id,true),115+id*25,1.,id))
 scene.scatter(hits,.99)
 assert(scene.fragments.visible_instance_count==0)
 scene.scatter(hits,1.11)
 assert(scene.fragments.visible_instance_count==2*hits.size())
 assert(scene.fragments.instance_count==2*hits.size())
 scene.scatter(hits,1.+Game.Reactions.HIT_LIFE)
 assert(scene.fragments.visible_instance_count==0)
 scene.scatter(hits,1.1)
 scene.scatter(PackedVector4Array(),1.1)
 assert(scene.fragments.visible_instance_count==0)
 # Fragments must reassemble exactly at the instant of defeat.
 assert(scene.boss.mesh.get_surface_count()==1 and scene.debris.size()==6)
 var intact=scene.boss.mesh.get_faces()
 assert(intact.size()>0 and intact.size()<=3*20000)
 scene.breakup(0)
 var cursor:=0
 for piece in scene.debris:
  assert(piece.visible)
  for vertex in piece.mesh.get_faces():
   # get_faces rounds coordinates independently in each mesh.
   assert((piece.transform*vertex).distance_to(intact[cursor])<.0003)
   cursor+=1
 assert(cursor==intact.size())
 scene.breakup(.91)
 for piece in scene.debris: assert(not piece.visible)
 assert(scene.raider_feet(115)==scene.ENTRY_FEET)
 assert(scene.wave_width(scene.ENTRY_FEET)+scene.RAIDER_CELL*scene.CELL_WIDTH/2<scene.ROAD_HALF*.72)
 assert(scene.raider_feet(205)==scene.approach(205)+8)
 for y in range(115,310):
  assert(scene.raider_feet(y)<scene.raider_feet(y+1))
  assert(scene.wave_width(scene.raider_feet(y))<=scene.wave_width(scene.raider_feet(y+1)))
 assert(scene.approach(115)>scene.DECK_TOP and scene.approach(Battle.LINE)==Battle.LINE)
 assert(scene.half_width(scene.ENTRY_FEET)<.45*scene.half_width(410))
 assert(scene.half_width(410)/scene.edge(410)>.54 and scene.half_width(710)>270)
 assert(scene.depth_size(scene.ENTRY_FEET)*2.4<scene.depth_size(560))
 assert(scene.approach(135)-scene.approach(115)<10)
 assert(scene.approach(580)-scene.approach(560)==20)
 game.steer(game.DEPLOY.get_center(),true)
 for x in [76,464,270]:
  scene.follow(x,1)
  assert(absf(scene.actor_x(x,731)-270)<.1)
  for lane in [0,2]:
   var nearby=scene.supply_target(lane,600)
   assert((nearby.x>0 and nearby.x<540)==(x==76+194*lane))
   var pad=scene.world(scene.supply_x(lane,scene.ACTIVE_PAD),scene.ACTIVE_PAD)
   var target=scene.supply_target(lane)
   assert(absf(scene.cam.unproject_position(pad).x-target.x)<.1)
   if target.x<0 or target.x>540: continue
   game.steer(target,true)
   assert(game.b.lane==lane)
  for depth in [115,240,559,560,710]:
   for px in [196,270,344]:
    var point=scene.enemy_screen(px,depth)
    var row=scene.raider_feet(depth)
    var feet=scene.cam.unproject_position(scene.world(270+(px-270)*scene.column(row),row))
    assert(absf(feet.x-point.x)<.1 and absf(feet.y-point.y-.46*scene.SCALE*scene.depth_size(row))<.1)
  for y in [scene.DECK_TOP,325,710,852]:
   var ground=scene.world(x,y)
   var projected=scene.cam.unproject_position(ground)
   assert(absf(projected.y-y)<.1 and absf(projected.x-scene.screen_x(x,y))<.1)
 # Exercise the actual touch path, including the curved entrance where
 # a floating reward can overlap the center lane in screen space.
 var original=game.b
 game.b=Battle.new(0,true)
 for x in [76,270,464]:
  scene.follow(x,1)
  for lane in [0,2]:
   game.b.recruits=0
   var item=game.b.belt.tracks[lane][2]
   game.b.belt.focus[lane]=item
   for row in range(240,601,5):
    item.y=row
    var point=scene.supply_target(lane,row)
    var panel=game.reward_panel(item,point)
    if point.x<0 or point.x>540: continue
    for tap in [point,panel.get_center(),Vector2(panel.get_center().x,row+14)]:
     game.steer(tap,true)
     assert(game.b.lane==lane)
   game.b.recruits=256
   var rail=game.rail_panel(74+196*lane)
   for tap in [rail.position+Vector2.ONE,rail.end-Vector2.ONE]:
    game.steer(tap,true)
    assert(game.b.lane==lane)
  game.steer(Vector2(270,700),true)
  assert(game.b.lane==1)
 game.b=original
 scene.follow(270,1)
 # The track carries the selected pickup past the firing zone, then
 # selects its successor. Pausing and wrapping must not reset damage.
 var reached_bottom:=false
 for tick in 1200:
  scene.scroll_supplies(tick/60.0)
  assert(absf(scene.active_row-scene.ACTIVE_PAD)<=scene.PITCH*.5+.001)
  for i in scene.ROWS:
   assert(scene.belt_rows[i]>=scene.ENTRY and scene.belt_rows[i]<scene.ENTRY+scene.ROWS*scene.PITCH)
   if i==0 and scene.belt_rows[i]>1170: reached_bottom=true
   var gap=fposmod(scene.belt_rows[(i+1)%scene.ROWS]-scene.belt_rows[i],scene.ROWS*scene.PITCH)
   assert(absf(gap-scene.PITCH)<.01)
 assert(reached_bottom)
 var prior_rows=scene.ROWS
 for second in 20:
  scene.scroll_supplies(5.0+second,float(second))
  var rows=scene.belts[0].visible_instance_count
  assert(scene.belts[1].visible_instance_count==rows and rows<=prior_rows)
  if second==0: assert(rows==scene.ROWS)
  if second==9: assert(rows>0 and rows<scene.ROWS)
  prior_rows=rows
 assert(prior_rows==0 and not scene.supplies.visible)
 scene.scroll_supplies(0)
 assert(scene.active_row==scene.ACTIVE_PAD)
 for count in [1,24,80,160,256]:
  var squad=Game.Formation.new()
  var x:=270.0
  for target in [76,464,191,328,270]:
   squad.goal=target
   for tick in 68:
    x=squad.run(x,1.0/60)
    scene.follow(x,1.0/60)
    squad.follow(x,count)
    for i in count:
     var point=squad.points[i]
     assert(point.y>758 and point.y<=852)
     var ground=scene.ally_world(point.x,point.y+4)
     assert(scene.ally_row(point.y+4)>770 and scene.ally_row(point.y+4)<866)
     assert(absf(ground.x)<scene.ROAD_HALF+scene.BELT_WIDTH-.5)
     assert(absf(scene.actor_x(x,731)-270)<90)
   assert(x==target)
 # A small squad should show individual helmets across the foreground.
 var patrol=Game.Formation.new()
 for tick in 90: patrol.follow(270,15)
 scene.follow(270,1)
 var span=Rect2(Vector2(270,820),Vector2.ZERO)
 for i in 15:
  var point=patrol.points[i]
  var foot=scene.cam.unproject_position(scene.ally_world(point.x,point.y+4))
  span=span.expand(foot)
  assert(foot.y>784 and foot.y<866)
 assert(span.size.x>340 and span.size.y>45)
 # Check actual imported foot joints, including a midair reversal.
 for commander in 2:
  var runner=Game.Formation.new()
  var test_battle=Battle.new(commander)
  var pos:=270.0
  scene.sync(test_battle,pos,runner)
  check_heroine(scene,test_battle,runner,commander)
 # One textured quad per soldier and one for its shadow, whatever the size of the horde.
 for batch in [scene.swarm,scene.allies]: assert(batch.mesh.surface_get_array_index_len(0)==12)
 # Trimming empty texture rows must preserve scale and every sampled UV.
 for batch in [scene.swarm,scene.allies]:
  var arrays=batch.mesh.surface_get_arrays(0)
  for i in arrays[Mesh.ARRAY_VERTEX].size():
   var v:Vector3=arrays[Mesh.ARRAY_VERTEX][i]
   var uv:Vector2=arrays[Mesh.ARRAY_TEX_UV][i]
   assert(uv.is_equal_approx(Vector2(v.x+.5,1-v.y)))
 assert(scene.allies.mesh.get_aabb().size.y==1.0)
 var sheet=preload("res://stage/raiders.png").get_image()
 var skipped=(1.0-scene.swarm.mesh.get_aabb().size.y)*sheet.get_height()
 assert(skipped>0 and skipped+16<=sheet.get_used_rect().position.y)
 check_strides(scene)
 # Allies flank the commander on both sides and stay on the bridge.
 for stance in [76,270,464]:
  scene.last_formation=null
  scene.follow(stance,1)
  for i in scene.ALLIES_SHOWN:
   var spot:Vector3=scene.ally_place(i)
   assert(absf(spot.x)<scene.ROAD_HALF+scene.BELT_WIDTH-.5)
 scene.follow(270,1)
 for i in scene.ALLIES_SHOWN: assert(absf(scene.ally_place(i).x)>1.7)
 for strategy in 3:
  var pilot:=1 if strategy==2 else 0
  game.select(pilot)
  game.steer(Vector2(270,700),true)
  var ref=Battle.new(pilot,true)
  for rule in ["second_wind","hive","yard","shop","guns","drops"]: ref.set(rule,game.b.get(rule))
  ref.fair=game.b.fair
  ref.bites=game.b.bites
  ref.swift=game.b.swift
  ref.payout=game.b.payout
  ref.brews=game.b.brews
  ref.wears=game.b.wears
  ref.rally=game.b.rally
  ref.walks_in=game.b.walks_in
  ref.warded=game.b.warded
  ref.elites=game.b.elites
  ref.showy=game.b.showy
  ref.keen=game.b.keen
  ref.straight=game.b.straight
  ref.taps_boss=game.b.taps_boss
  ref.slow=game.b.slow
  ref.late_gates=game.b.late_gates
  ref.one_ward=game.b.one_ward
  ref.sparing=game.b.sparing
  ref.orderly=game.b.orderly
  ref.punctual=game.b.punctual
  ref.grabs=game.b.grabs
  ref.duels=game.b.duels
  ref.squadrons=game.b.squadrons
  ref.hires=game.b.hires
  ref.step_back=game.b.step_back
  ref.mild=game.b.mild
  var checkpoints=0
  var stands=[]
  for i in 7200:
   var lane=1 if strategy==0 or ref.time>=72 or (ref.head < ref.threats.size() and ref.threats[ref.head]>560) else (0 if ref.recruits<4 else 2)
   ref.lane=lane
   game.steer(Vector2(90+180*lane,700),true)
   if ref.charge>=1:
    game.steer(Vector2(100,900),true)
    ref.activate()
   ref.stand_x=game.x
   stands.append(game.x)
   ref.tick(1.0/60)
   game._physics_process(1.0/60)
   # A boss walks out in slow motion: the game takes several pictures for one tick.
   for more in 8:
    if game.b.time>=ref.time-.001: break
    game._physics_process(1.0/60)
   if i%30==0 or ref.result!="":
    scene.sync(game.b,game.x,game.formation)
    assert(scene.alternate.visible==(pilot==1) and scene.hero.visible==(pilot==0))
    var count=ref.threats.size()-ref.head
    assert(scene.swarm.visible_instance_count==count)
    assert(scene.allies.visible_instance_count==mini(ref.recruits,scene.ALLIES_SHOWN))
    assert(scene.boss.visible==(ref.boss>0 or ref.stage==0 and Tunes.looms(ref)))
    assert(game.b.health==ref.health and game.b.kills==ref.kills and game.b.result==ref.result)
    assert(game.b.belt.snapshot()==ref.belt.snapshot())
    assert(game.b.cache_number==ref.cache_number and game.b.charge==ref.charge)
    for j in count:
     var rank=count-1-j
     # A runner shot in time takes raiders from the middle of the pack.
     if ref.gone.has(ref.first_id+rank): continue
     var y=scene.raider_feet(ref.enemy_y(rank))
     # Test the actual projected scale across the entire approach.
     assert(scene.buffers[0][j*12+7]==0)
     var projected=scene.buffers[0][j*12+5]*(scene.ZOOM+(y-480)*scene.SLOPE)
     assert(is_equal_approx(projected,scene.depth_size(y)))
     var expected=scene.world(270+(Battle.enemy_x(ref.first_id+rank,true)-270)*scene.column(y),y)
     assert(is_equal_approx(scene.buffers[0][j*12+3],expected.x) and scene.buffers[0][j*12+11]==expected.z)
    checkpoints+=1
   if ref.result!="":break
  assert(game.history.size()>0 and ref.result!="")
  var replay=Battle.new(pilot,true)
  for rule in ["second_wind","hive","yard","shop","guns","drops"]: replay.set(rule,ref.get(rule))
  replay.fair=ref.fair
  replay.bites=ref.bites
  replay.swift=ref.swift
  replay.payout=ref.payout
  replay.brews=ref.brews
  replay.wears=ref.wears
  replay.rally=ref.rally
  replay.walks_in=ref.walks_in
  replay.warded=ref.warded
  replay.elites=ref.elites
  replay.showy=ref.showy
  replay.keen=ref.keen
  replay.straight=ref.straight
  replay.taps_boss=ref.taps_boss
  replay.slow=ref.slow
  replay.late_gates=ref.late_gates
  replay.one_ward=ref.one_ward
  replay.sparing=ref.sparing
  replay.orderly=ref.orderly
  replay.punctual=ref.punctual
  replay.grabs=ref.grabs
  replay.duels=ref.duels
  replay.squadrons=ref.squadrons
  replay.hires=ref.hires
  replay.step_back=ref.step_back
  replay.mild=ref.mild
  var tick=0
  for code in game.history:
   replay.lane=(code-48)%3
   replay.stand_x=stands[tick]
   tick+=1
   if code>=51: replay.activate()
   replay.tick(1.0/60)
  assert(replay.result==ref.result and replay.kills==ref.kills and replay.time==ref.time and replay.health==ref.health)
  print("Matched ",game.history.size()," ticks, ",checkpoints," checkpoints, ",ref.result)
 game.menu.deploy.emit()
 for x in [80,155,385,460]:
  game.steer(Vector2(x,680),true)
  assert(game.b.lane==(0 if x==80 else 2 if x==460 else 1))
 # Walk onto each conveyor with touch and keys. Allow room for a
 # capsule to pass beside the commander and stay inside the curb.
 for direction in [-1,1]:
  for keyboard in [false,true]:
   game.steer(Vector2(270,700),true)
   for tick in 25: game._physics_process(1.0/60)
   var keypress=InputEventKey.new()
   keypress.keycode=KEY_LEFT if direction<0 else KEY_RIGHT
   if keyboard:
    keypress.pressed=true
    game._input(keypress)
   else: game.steer(Vector2(270+direction*250,700),true)
   for tick in 26: game._physics_process(1.0/60)
   scene.sync(game.b,game.x,game.formation)
   var outside=scene.hero.position.x*direction
   assert(outside>scene.ROAD_HALF+1 and game.b.lane==1+direction)
   # Cargo runs down the middle of its belt, and has faded before it reaches her.
   assert(is_equal_approx(scene.CARGO_X,scene.ROAD_HALF+scene.BELT_WIDTH*.5))
   assert(scene.CARGO_X+scene.supply_scale(731)<scene.ROAD_HALF+scene.BELT_WIDTH)
   keypress.pressed=false
   game._input(keypress)
 game.menu.deploy.emit()
 # Steering between lane centers, including keyboard release.
 game.steer(Vector2(210,691),true)
 var chosen=game.formation.goal
 for i in 15: game._physics_process(1.0/60)
 assert(game.x==chosen and game.x>150 and game.x<250)
 var held=InputEventKey.new()
 held.keycode=KEY_D
 held.pressed=true
 game._input(held)
 for i in 4: game._physics_process(1.0/60)
 held.pressed=false
 game._input(held)
 var stopped=game.x
 for i in 4: game._physics_process(1.0/60)
 assert(game.x==stopped and stopped>chosen)
 game.menu.deploy.emit()
 var touch=InputEventScreenTouch.new()
 touch.pressed=true
 touch.position=Vector2(62,401)
 game._input(touch)
 assert(game.b.lane==0)
 var drag=InputEventScreenDrag.new()
 drag.position=Vector2(450,433)
 game._input(drag)
 assert(game.b.lane==2)
 game._physics_process(1.0/60)
 var saved=game.b
 # There is no way out of 3D any more.
 var key=InputEventKey.new()
 key.pressed=true
 key.keycode=KEY_G
 game._input(key)
 assert(game.in_3d() and game.b==saved and game.history.size()==1)
 # Motion follows battle time. Repainting a frozen frame must be idempotent.
 scene.sync(saved,game.x,game.formation)
 var frozen=scene.spine.transform
 var frozen_tip=scene.muzzle(game.x,0)
 game.set_break(true)
 game._physics_process(.1)
 scene.sync(saved,game.x,game.formation)
 assert(scene.spine.transform==frozen and scene.muzzle(game.x,0)==frozen_tip)
 assert(scene.march.get_shader_parameter("clock")==saved.time)
 assert(scene.tread.get_shader_parameter("clock")==saved.time)
 # The old painting has a clock. The living world has none, its layers are set from the battle time.
 assert(scene.surf==scene.world_ink or scene.surf.get_shader_parameter("clock")==saved.time)
 game.set_break(false)
 # The hidden skeleton moves twenty times a second, so give it four ticks.
 for i in 4: game._physics_process(1.0/60)
 scene.sync(saved,game.x,game.formation)
 assert(scene.spine.transform!=frozen and scene.muzzle(game.x,0)!=frozen_tip)
 # The same slot advances from inside the portal and returns after Repulse.
 var arrival=Battle.new(1)
 arrival.threats.append(115.0)
 for cycle in 2:
  var previous_z:=-INF
  for tick in 16:
   arrival.threats[0]=115+tick*Battle.MARCH_SPEED/60
   scene.sync_swarm(arrival)
   var data:PackedFloat32Array=scene.buffers[0]
   assert(data[7]==0 and data[11]>previous_z)
   if tick==0:
    assert(is_equal_approx(data[11],scene.world(270,scene.ENTRY_FEET).z))
    assert(absf(data[3])<=scene.ENTRY_WIDTH)
   previous_z=data[11]
  arrival.repel()
  assert(arrival.enemy_y(0)==115)
 # The boss enters only once. Repulse can return it to the same depth.
 var duel=Battle.new()
 duel.boss=Battle.BOSS_HP
 duel.time=Battle.BOSS_AT
 scene.pose_boss(duel)
 assert(scene.boss.position.y<0 and scene.boss_focus.y<scene.TRENCH_END)
 duel.time+=1.5
 scene.pose_boss(duel)
 assert(scene.boss.position.y==0)
 var entry_pose=scene.boss.transform
 scene.pose_boss(duel)
 assert(scene.boss.transform.is_equal_approx(entry_pose))
 # Swing one boot at a time, with the planted foot moving back under the hull.
 duel.time=Battle.BOSS_AT+scene.STOMP_TIME+1.16*1.22
 scene.pose_boss(duel)
 var planted=scene.joints[2].position
 assert(scene.joints[4].position.y>planted.y+.2)
 duel.time+=.08
 scene.pose_boss(duel)
 assert(scene.joints[2].position.z<planted.z)
 duel.boss_y=Battle.LINE
 duel.strike_left=duel.strike_time
 scene.pose_boss(duel)
 var relaxed=scene.cannon_screen(1)
 duel.strike_left=.04
 scene.pose_boss(duel)
 var ready=scene.cannon_screen(1)
 assert(ready.y<relaxed.y-5)
 scene.pose_boss(duel)
 assert(ready.is_equal_approx(scene.cannon_screen(1)))
 scene.breakup(0)
 for i in scene.joints.size():
  assert(scene.debris[i].global_transform.is_equal_approx(scene.joints[i].global_transform))
 scene.breakup(-1)
 for pilot in 2:
  duel.hero=pilot
  for edge in [56,484]:
   scene.follow(edge,1)
   scene.sync(duel,edge,game.formation)
   var target=scene.strike_target(pilot)
   assert(target.y>540 and target.y<710 and target.x>30 and target.x<510)
   for side in [-1,1]:
    var gun=scene.cannon_screen(side)
    assert((gun.x-scene.boss_focus.x)*side>40 and gun.y<target.y)
 # One skinned body keeps a boot down and his hips over his mark all stride.
 var march:=Battle.new()
 march.boss=Battle.BOSS_HP
 for frame in 40:
  march.time=Battle.BOSS_AT+2+frame*.05
  march.boss_y=300+frame*3
  scene.pose_boss(march)
  assert(absf(scene.titan.lowest_local()-scene.titan.rest_low)<.01)
  var hips:Vector3=scene.titan.local(scene.titan.place_of("Hips"))
  assert(absf(hips.x-scene.titan.rest_hips.x)<.01 and absf(hips.z-scene.titan.rest_hips.z)<.01)
  var left:Vector3=scene.titan.local(scene.titan.place_of("LeftFoot"))
  var right:Vector3=scene.titan.local(scene.titan.place_of("RightFoot"))
  assert(absf(left.x-right.x)>.45)
 # The gameplay deadline cancels immediately, but both cannons keep
 # their last pose on the activation frame. A paused redraw is identical.
 duel.hero=Battle.Hero.NYX
 duel.charge=1
 scene.pose_boss(duel)
 var planted_boot=scene.joints[2].transform
 duel.time+=.05
 scene.pose_boss(duel)
 assert(planted_boot.is_equal_approx(scene.joints[2].transform))
 var old_tip=scene.cannon_screen(-1)
 duel.activate()
 scene.pose_boss(duel)
 assert(duel.strike_left==0 and duel.interrupted_strike==.04)
 assert(old_tip.is_equal_approx(scene.cannon_screen(-1)))
 for tick in 6: duel.tick(1.0/60)
 scene.pose_boss(duel)
 var stagger=scene.joints[3].transform
 assert(stagger.basis.get_euler().y<0)
 scene.pose_boss(duel)
 assert(stagger.is_equal_approx(scene.joints[3].transform))
 duel.charge=1
 duel.activate()
 assert(duel.interrupted_strike==0)
 # The Queen replaces the Dreadnought, stays in view and dives at her mark.
 var hive:=Battle.new(0,true)
 hive.stage=1
 hive.boss_at=130
 hive.boss=5000
 scene.follow(270,1)
 for row in [115,300,500,710]:
  hive.time=134+row*.01
  hive.boss_y=row
  scene.sync(hive,270,game.formation)
  assert(scene.queen.body.visible and not scene.boss.visible)
  assert(scene.boss_focus.x>150 and scene.boss_focus.x<390 and scene.boss_focus.y>120 and scene.boss_focus.y<560)
 # A dodge into either side lane keeps her on screen.
 for x in [90,450]:
  scene.follow(x,1)
  scene.sync(hive,x,game.formation)
  assert(scene.boss_focus.x>100 and scene.boss_focus.x<440)
 scene.follow(270,1)
 for lane in [0,2]:
  hive.dive_lane=lane
  hive.last_strike=hive.time-.1
  scene.sync(hive,270,game.formation)
  assert(scene.queen.body.position.x*(lane-1)>2)
 hive.boss=0
 scene.sync(hive,270,game.formation)
 assert(not scene.queen.body.visible)
 # The Thresher and his drum. Its gap always sits over the safe strip, and it
 # reaches her row exactly when the strike lands.
 var mill:=Battle.new(0,true)
 mill.stage=2
 mill.boss_at=200
 mill.boss=5000
 mill.boss_y=Battle.LINE
 mill.strike_time=Battle.THRESHER_STRIKE_TIME
 mill.time=220
 for stance in [76,270,464]:
  mill.stand_x=stance
  mill.choose_gap()
  scene.follow(stance,1)
  for left in [3.0,1.6,.9,.02]:
   mill.strike_left=left
   scene.sync(mill,stance,game.formation)
   assert(scene.thresher.root.visible and scene.thresher.drum_node.visible and not scene.boss.visible and not scene.queen.body.visible)
   assert(scene.boss_focus.x>90 and scene.boss_focus.x<450 and scene.boss_focus.y>110 and scene.boss_focus.y<560)
   var gap_at:float=(mill.gap_x-270)*scene.STRAFE
   assert(scene.thresher.slots.size()>12)
   for slice in scene.thresher.slots: assert(absf(slice-gap_at)>=Battle.GAP_HALF*scene.STRAFE)
  assert(absf(scene.drum_row(mill)-731)<12)
 scene.follow(270,1)
 mill.boss=0
 scene.sync(mill,270,game.formation)
 assert(not scene.thresher.root.visible and not scene.thresher.drum_node.visible)
 var dense=Battle.new()
 dense.threats.resize(2048)
 dense.threats.fill(390.0)
 dense.recruits=256
 dense.lane=2
 var full=Game.Formation.new()
 full.follow(270,256)
 scene.sync(dense,270,full)
 assert(not scene.supplies.visible)
 assert(scene.lit.position.x==0 and scene.allies.visible_instance_count==scene.ALLIES_SHOWN)
 # Raiders grow at least fivefold from the gate to the line.
 assert(scene.depth_size(scene.ENTRY_FEET)*5<scene.depth_size(Battle.LINE+8))
 assert(scene.swarm.visible_instance_count==2048)
 quit()

# The skinned commander keeps a boot on the deck through a full sweep, turns
# her hips into the run, holds her aim and freezes with battle time.
func check_heroine(scene,battle,runner,commander:int):
 var rig=scene.feet if commander==0 else scene.nyx_feet
 var stand:Node3D=scene.hero if commander==0 else scene.alternate
 var pos:=270.0
 for segment in [[76,42],[464,60],[270,42],[76,7],[460,61]]:
  runner.goal=segment[0]
  for frame in segment[1]:
   battle.time+=1.0/60
   pos=runner.run(pos,1.0/60)
   scene.follow(pos,1.0/60)
   scene.sync(battle,pos,runner)
   assert(absf(rig.feet_level()-rig.sole)<.07)
   var muzzle:Vector2=scene.muzzle(pos,commander)
   assert(muzzle.is_finite() and muzzle.y<scene.cam.unproject_position(rig.spine.global_position).y+40)
   var chest:Vector3=rig.spine.global_position-stand.global_position
   assert(chest.y>2.7 and chest.y<4.2 and absf(chest.x)<.8 and absf(chest.z)<.9)
 var before:Transform3D=rig.skeleton.get_bone_global_pose(rig.bones.LeftFoot)
 scene.sync(battle,pos,runner)
 assert(rig.skeleton.get_bone_global_pose(rig.bones.LeftFoot).is_equal_approx(before))
 # Springs trail a run, settle at rest and never move on a repeated frame.
 var held:Vector3=rig.sway.hair.at
 scene.sync(battle,pos,runner)
 assert(rig.sway.hair.at==held and rig.sway.hair.at.length()<=rig.sway.hair.limit+.001)
 runner.goal=80
 for frame in 20:
  battle.time+=1.0/60
  pos=runner.run(pos,1.0/60)
  scene.sync(battle,pos,runner)
 assert(rig.sway.hair.at.x>.15 and rig.sway.cloth.at.x>.05)
 for frame in 420:
  battle.time+=1.0/60
  pos=runner.run(pos,1.0/60)
  scene.sync(battle,pos,runner)
 assert(rig.sway.hair.at.length()<.12 and rig.sway.soft.at.length()<.03)
 assert((rig.skirt!=null)==(commander==1))


func check_strides(scene):
 var battle=Battle.new(0,true)
 for count in [1,24,256]:
  var formation=Game.Formation.new()
  battle.recruits=count
  formation.follow(270,count)
  var prior:=PackedFloat32Array()
  for tick in 180:
   formation.follow([76,464,270][tick/60],count)
   var time:=tick/60.0
   scene.sync_allies(battle,formation,time)
   var packed:PackedFloat32Array=scene.buffers[1].duplicate()
   scene.sync_allies(battle,formation,time)
   assert(packed==scene.buffers[1])
   var last_depth:=-INF
   for slot in mini(count,scene.ALLIES_SHOWN):
    var base:=slot*16
    assert(packed[base+11]>=last_depth)
    last_depth=packed[base+11]
    if tick>0:
     var step:=fposmod(packed[base+13]-prior[base+13],1.0)
     assert(step>.008 and step<.029)
   prior=packed
