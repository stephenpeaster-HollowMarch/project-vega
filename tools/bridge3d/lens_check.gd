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
 # He dies while the picture still looks at him in the gate: it goes back at once. And at the chest she runs to the middle and the
 # picture stands straight, whatever the player does (Stephen, 199, January 1: "ensure the camera is snapped to its default position").
 g.dev_choice("chest",1)
 for i in 3: await process_frame
 s.looming=.8
 s.loom_close=.3
 s.loom_spot=s.world(270,250)
 s.aim_lens()
 g.formation.goal=430
 g.x=430
 for i in 120:
  g.formation.goal=430
  g._physics_process(1.0/60)
 for i in 90: await process_frame
 assert(g.b.at_chest(),"the chest is over before it was looked at")
 # The shake of a shot that has just landed is no fault, it is over in a moment.
 assert(s.looming==0 and absf(s.cam.v_offset-s.jolt.y)<.01 and absf(s.cam.fov-plain[0])<.5,"the camera stays at the gate: %.2f %.2f"%[s.looming,s.cam.v_offset])
 assert(absf(g.x-270)<2,"she stands at %.0f at the chest"%g.x)
 assert(absf(s.cam.position.x)<.05,"the picture is %.2f m to the side at the chest"%s.cam.position.x)
 print("lens ok")
 quit()
