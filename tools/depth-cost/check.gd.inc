 # Try distant explosions to falsify the fixed cutoff. Compare bytes directly.
 for row in [220,300,380,460,540]:
  b.foes.blasts.clear()
  for i in 4: b.foes.burst(1,225+30*i,row,b.time-.18,false)
  stage.ranks.multimesh=full
  stage.sync(b,270,formation)
  var reference:PackedByteArray
  for mode in "fnx":
   stage.ranks.visible=mode!="x"
   stage.ranks.multimesh=near if mode=="n" else full
   stage.ranks_ink.set_shader_parameter("newest",newest-HALF if mode=="n" else newest)
   for i in 4: await RenderingServer.frame_post_draw
   var image:=get_viewport().get_texture().get_image().get_data()
   if mode=="f": reference=image
   else: print("BBROW ",JSON.stringify([row,mode,image==reference,full.visible_instance_count]))
 print("BBDONE")
