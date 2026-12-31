extends SceneTree
# She falls while the camera is close to a boss. The next game starts with the
# plain camera (Stephen's note, December 31: it stayed close and to the right).
const Game=preload("res://src/main.gd")
func _init(): call_deferred("run")
func run():
 var g=Game.new()
 g.save_records=false
 root.add_child(g)
 await process_frame
 g.menu.hide()
 g.select(1)
 g.lesson.done=true
 for i in 4: await process_frame
 var s=g.battlefield
 var plain:=[s.cam.fov,s.cam.h_offset,s.cam.v_offset]
 # As in the duel: close to him, in the middle of a long fight.
 g.dev_choice("spawn",0)
 for i in 4: await process_frame
 s.boss.position=s.world(330,400)
 s.near_him=.9
 s.from_close=1.0
 s.left_him=140.0
 if "looming" in s: s.looming=.8
 s.sword.glance=.7
 s.aim_lens()
 assert(absf(s.cam.fov-plain[0])>1)
 g.menu.hide()
 g.select(1)
 for i in 6: await process_frame
 for i in 400: g._physics_process(1.0/60)
 await process_frame
 await process_frame
 assert(s.near_him==0 and s.from_close==0 and s.sword.glance==0,"the camera stays close to him: %.2f"%s.near_him)
 assert(absf(s.cam.fov-plain[0])<.01 and absf(s.cam.h_offset)<.01 and absf(s.cam.v_offset)<.01,"lens %.2f %.2f %.2f"%[s.cam.fov,s.cam.h_offset,s.cam.v_offset])
 # The same from the DEV menu, to a boss and to a plain wave, on the same battle.
 for jump in [["sword",0],["wave",0]]:
  s.near_him=.9
  s.from_close=1.0
  s.left_him=1e6
  s.aim_lens()
  g.dev_choice(jump[0],jump[1])
  for i in 90: g._physics_process(1.0/60)
  await process_frame
  await process_frame
  assert(g.b.aiming() or s.near_him==0,"after the menu, %s: %.2f"%[jump[0],s.near_him])
 print("lens ok")
 quit()
