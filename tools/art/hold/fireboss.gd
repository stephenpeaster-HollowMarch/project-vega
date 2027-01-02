extends SceneTree
# The new fire while a boss comes and fights (Kestrel, Relay 1439: the lens closes, the belts still run). STAGE 0, 1, 2. She goes from the middle to the belts and back.
const Game=preload("res://src/main.gd")
func _init(): call_deferred("run")
func run():
 load("res://stage/jet.gd").flows=OS.get_environment("FLOWS")!="0"
 seed(4)
 var out:=OS.get_environment("OUT"); DirAccess.make_dir_recursive_absolute(out)
 var g=Game.new(); g.save_records=false; root.add_child(g); await process_frame
 g.touch_seen=true; g.menu.hide(); g.select(0); g.lesson.done=true; g.choose_level(1); g.films=false
 for i in 6: await process_frame
 g.dev_jump(int(OS.get_environment("STAGE")),true)
 RenderingServer.render_loop_enabled=false
 var b=g.b; var shot:=0
 b.boss_at=b.time+7.5
 b.cores.take(b); b.cores.arm=b.cores.FIRE; b.cores.armed_at=b.time
 for i in 1080:
  b.health=5; b.recruits=150
  b.cores.armed_at=maxf(b.cores.armed_at,b.time-4.0)
  var where:int=[1,2,1,0][(i/150)%4]
  b.lane=where; g.formation.goal=[76.0,270.0,464.0][where]
  RenderingServer.render_loop_enabled=i%10==0
  await process_frame
  if i%10==0: root.get_texture().get_image().save_jpg("%s/%03d.jpg"%[out,shot],.9); shot+=1
  if b.result!="": break
 print("done fireboss ",shot," boss ",b.boss," result ",b.result); quit()
