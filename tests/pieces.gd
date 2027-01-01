extends SceneTree
# Vega's pictures come in one by one: a call fetches one piece, never two, and in the
# end every pose finds its row. Runs in the 3D build only.
func _init(): call_deferred("run")
func run():
 var home:=Node3D.new()
 root.add_child(home)
 var film=load("res://stage/film.gd").new(home)
 var many:=0
 while film.fetch_piece():
  many+=1
  assert(film.rows.size()<=many and many<30)
 assert(many==2+film.run_cuts.rows.size()+film.fall_cuts.rows.size())
 for part in [["run",film.run_cuts],["fall",film.fall_cuts]]:
  for list in part[1].values():
   if not list is Array or list.is_empty() or not list[0] is Array or list[0].size()<6: continue
   for cut in list:
    film.lay(part[0],part[1],cut)
    var r:Vector4=film.paint.get_shader_parameter("rect")
    var tex:Texture2D=film.paint.get_shader_parameter("sheet")
    assert(r.x>=0 and r.y>=0 and r.x+r.z<=1.0001 and r.y+r.w<=1.0001)
    assert(absf(r.w*tex.get_height()-cut[3])<.01 and absf(r.z*tex.get_width()-cut[2])<.01)
 # Getting up after CONTINUE: row by row, one drawing for every step, and given back in the end.
 var before:int=film.rows.size()
 var up:=0
 while film.fetch_rise():
  up+=1
  assert(film.rows.size()==before+up and up<12)
 assert(up==film.up_cuts.rows.size() and film.RISE.size()==film.up_cuts.up.size()+1)
 for cut in film.up_cuts.up:
  film.lay("up",film.up_cuts,cut)
  var r:Vector4=film.paint.get_shader_parameter("rect")
  var tex:Texture2D=film.paint.get_shader_parameter("sheet")
  assert(r.x>=0 and r.y>=0 and r.x+r.z<=1.0001 and r.y+r.w<=1.0001)
  assert(absf(r.w*tex.get_height()-cut[3])<.01 and absf(r.z*tex.get_width()-cut[2])<.01)
 var t:=0.0
 while t<film.up_time()+.2:
  film.risen=t
  assert(film.rise(t))
  t+=1.0/60
 film.drop_rise()
 assert(film.rows.size()==before)
 # A piece that is missing is fetched when a pose asks for it.
 var late=load("res://stage/film.gd").new(home)
 late.lay("run",late.run_cuts,late.run_cuts.right[0])
 assert(late.rows.size()==1)
 # Nyx's drawings the same way: one time for every drawing, and every drawing inside its row.
 var nyx=load("res://stage/film.gd").new(home,"nyx") if load("res://stage/film.gd").nyx_sharp else null
 if nyx:
  while nyx.fetch_rise(): pass
  assert(nyx.NYX_RISE.size()==nyx.up_cuts.up.size()+1 and nyx.up_cuts.head.size()==nyx.up_cuts.up.size())
  t=0
  while t<nyx.up_time()+.2:
   nyx.risen=t
   assert(nyx.rise(t))
   t+=1.0/60
 print("Vega's pieces passed ",many)
 quit()
