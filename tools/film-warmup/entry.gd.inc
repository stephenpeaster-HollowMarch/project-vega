 var warm:bool=JavaScriptBridge.eval("window.sheetOrder[0]===1")
 for i in 30: await frame()
 if sword.players.size()!=10 or sword.shown!="" or rounds==0:
  print("BBFAIL warmup setup")
  return
 # Freeze the combat inputs for a same-page before/after pixel comparison.
 for i in 3: await RenderingServer.frame_post_draw
 var baseline:=get_viewport().get_texture().get_image().get_data()
 var base_draws:=draws()
 JavaScriptBridge.eval("window.trackStart()")
 var start:=Time.get_ticks_usec()
 if warm:
  sword.quad.position=stage.boss.position
  sword.paint.set_shader_parameter("box",Vector4.ZERO)
  sword.quad.show()
 await RenderingServer.frame_post_draw
 var setup:=Time.get_ticks_usec()-start
 var extra:=draws()-base_draws
 var setup_links:=links()
 var identical:=baseline==get_viewport().get_texture().get_image().get_data()
 sword.quad.hide()
 if not identical or (warm and extra<=0):
  print("BBFAIL hidden draw ",identical," ",extra)
  return
 for i in 4: await frame()
 var gaps:=[]
 for i in 6: gaps.append(await frame())
 rounds=0
 b.bout=Battle.Bout.SWORD
 b.down_at=b.time
 var player:VideoStreamPlayer=sword.players["rise2"]
 var changes:=[]
 JavaScriptBridge.eval("window.trackStart()")
 start=Time.get_ticks_usec()
 for i in 20:
  changes.append(await frame())
  if sword.shown=="rise2" and player.stream_position>.03 and sword.quad.visible and player.get_video_texture().get_width()>0 and sword.paint.get_shader_parameter("film")==player.get_video_texture(): break
 var elapsed:=last-start
 var first_links:=links()
 var position:=player.stream_position
 if changes.size()==20:
  print("BBFAIL rise2")
  return
 var after:=[]
 for i in 6: after.append(await frame())
 print("BBROW ",JSON.stringify([warm,setup,extra,setup_links,identical,gaps,changes,elapsed,first_links,position,after,rounds,stage.allies.visible_instance_count]))
 print("BBDONE")

func draws()->int:
 return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)

func links()->int:
 var events=JSON.parse_string(JavaScriptBridge.eval("window.trackEnd()"))
 var total:=0
 for event in events:
  if event[0]=="linkProgram": total+=1
 return total
