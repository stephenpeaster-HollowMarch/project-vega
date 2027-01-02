extends SceneTree
# Codex 92aaf19 against the old roller: the last boss comes out of the gate with her on the far left belt (the lens slides furthest), his first throws,
# and the first pictures after CONTINUE. Same seed, same moments; the two sets of pictures are compared pixel by pixel.
const Game=preload("res://src/main.gd")
func _init(): call_deferred("run")
func run():
 seed(11)
 var out:=OS.get_environment("OUT"); DirAccess.make_dir_recursive_absolute(out)
 var g=Game.new(); g.save_records=false; root.add_child(g); await process_frame
 g.touch_seen=true; g.menu.hide(); g.select(0); g.lesson.done=true; g.choose_level(1)
 for i in 6: await process_frame
 g.dev_jump(2,true)
 RenderingServer.render_loop_enabled=false
 var b=g.b; var shot:=0
 var least:=99; var most:=0; var tally:=0
 for i in 1500:
  b.health=5; b.recruits=180
  b.lane=0; g.formation.goal=76.0
  var t=g.battlefield.thresher
  var on:bool=t!=null and t.drum_node.visible
  # before the gate opens nothing is taken; then every 6th, and close together while he comes out
  var take:bool=on and i%6==0 and shot<110
  RenderingServer.render_loop_enabled=take
  await process_frame
  if take:
   root.get_texture().get_image().save_png("%s/%03d.png"%[out,shot]); shot+=1
   var n:int=t.drum.visible_instance_count
   least=mini(least,n); most=maxi(most,n); tally+=n
  if shot>=110: break
 print("done roll ",shot," sections least ",least," most ",most," mean %.1f"%(tally/float(maxi(1,shot)))," loom ",g.battlefield.looming); quit()
