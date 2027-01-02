extends SceneTree
# Kestrel, Relay 1458: does the dark picture of Overdrive spare the lid that lies on its side? One capsule on the left belt bursts while it burns.
const Game=preload("res://src/main.gd")
func _init(): call_deferred("run")
func run():
 seed(7)
 var out:=OS.get_environment("OUT"); DirAccess.make_dir_recursive_absolute(out)
 var g=Game.new(); g.save_records=false; root.add_child(g); await process_frame
 g.touch_seen=true; g.menu.hide(); g.select(0); g.lesson.done=true; g.choose_level(1)
 for i in 6: await process_frame
 g.dev_jump(0,false)
 RenderingServer.render_loop_enabled=false
 var b=g.b; var shot:=0; var broke:=-1
 b.lane=0; g.formation.goal=76.0
 for i in 900:
  b.health=5; b.recruits=60
  if i==240: b.charge=1.0; b.activate()
  if i>250 and broke<0:
   for item in b.belt.tracks[0]:
    if item.hp>0 and not item.trap and not item.gem and item.hp<9999:
     item.hp=1; broke=i
     break
  RenderingServer.render_loop_enabled=broke>=0
  await process_frame
  if broke>=0 and (i-broke)%4==0: root.get_texture().get_image().save_jpg("%s/%03d.jpg"%[out,shot],.92); shot+=1
  if shot>=24: break
 print("done lid ",shot," broke ",broke," boost ",b.boost); quit()
