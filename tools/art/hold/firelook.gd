extends SceneTree
# The flamethrower and a canister in front of her on the belt: FLOWS=0 as today, 1 it breaks on it and runs round. Right belt, then left belt.
const Game=preload("res://src/main.gd")
func _init(): call_deferred("run")
func run():
 seed(5)
 var out:=OS.get_environment("OUT"); DirAccess.make_dir_recursive_absolute(out)
 load("res://stage/jet.gd").flows=OS.get_environment("FLOWS")=="1"
 var few:=OS.get_environment("FEW")=="1"
 var g=Game.new(); g.save_records=false; root.add_child(g); await process_frame
 g.touch_seen=true; g.menu.hide(); g.choose_level(1); g.select(0); g.begin_run(); g.lesson.done=true; g.films=false
 for i in 6: await process_frame
 RenderingServer.render_loop_enabled=false
 var b=g.b
 b.opening=b.Opening.NONE
 b.recruits=150
 while b.time<24.0:
  b.health=5; b.recruits=150
  if b.time>21.0: g.formation.goal=464.0; b.lane=2 # a tap on the right belt does both
  await process_frame
 b.cores.take(b); b.cores.arm=b.cores.FIRE; b.cores.armed_at=b.time
 var shot:=0
 for i in 660:
  b.health=5; b.recruits=150
  b.cores.armed_at=maxf(b.cores.armed_at,b.time-4.0)
  if i==330: g.formation.goal=76.0; b.lane=0
  for side in [0,2]:
   for item in b.belt.tracks[side]: if item.hp>0 and (i<210 or i>330 and i<470): item.hp=item.maximum # it stays whole, so the fire is seen on it until it is beside her
  RenderingServer.render_loop_enabled=i>=20 and i%(20 if few else 2)==0
  await process_frame
  if i%2==0 and i>=22 and g.battlefield.jet.shut>0: print("WHY picture %d shut %.2f %s"%[shot,g.battlefield.jet.shut,g.battlefield.jet.why])
  if i>=22 and i%(20 if few else 2)==0: root.get_texture().get_image().save_jpg("%s/%03d.jpg"%[out,shot],.93); shot+=1
 print("done fire ",shot," result ",b.result," arm ",b.cores.arm); quit()
