 b.stage=0
 b.boss_max=100000
 b.boss=b.boss_max
 b.boss_y=420
 b.boss_at=b.time-4
 b.second_wind=true
 b.warded=true
 for i in 12:
  b.time+=1.0/60
  stage.sync(b,270,formation)
  await RenderingServer.frame_post_draw
 if stage.sword.players.size()!=10:
  print("BBFAIL prepare")
  return
 JavaScriptBridge.eval("window.beginCombat()")
 for i in 1800:
  if JavaScriptBridge.eval("window.combatReady"): break
  await get_tree().process_frame
 b.bout=Battle.Bout.SWORD
 b.down_at=b.time
 for key in stage.sword.SHIELDED:
  stage.sword.probe_key=key
  var player:VideoStreamPlayer=stage.sword.players[key]
  JavaScriptBridge.eval("window.beforePose()")
  var frames:=0
  for i in 15:
   b.time+=1.0/60
   stage.sync(b,270,formation)
   await RenderingServer.frame_post_draw
   frames+=1
   if stage.sword.shown==key and player.stream_position>.03 and stage.sword.quad.visible and player.get_video_texture().get_width()>0 and stage.sword.paint.get_shader_parameter("film")==player.get_video_texture(): break
  if frames==15:
   print("BBFAIL film ",key)
   return
  JavaScriptBridge.eval("window.afterPose('%s',%d,%f)"%[key,frames,player.stream_position])
 print("BBDONE")
