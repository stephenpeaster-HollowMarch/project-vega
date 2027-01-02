extends SceneTree
# The fast loop that lays out the enemies writes its formulas out instead of calling raider_feet and wave_width for each one (Codex, January 2).
# If somebody changes one of the two and forgets the other, the army would stand beside itself. So every place on the road is compared, and so is the gate.
const Game=preload("res://src/main.gd")
func _init(): call_deferred("run")
func run():
 if not ResourceLoader.exists("res://stage/bridge.gd"):
  print("swarm row: no stage here"); quit(); return
 var g=Game.new()
 g.save_records=false
 root.add_child(g)
 await process_frame
 g.menu.hide(); g.choose_level(1); g.select(0); g.begin_run()
 for i in 4: await process_frame
 var s=g.battlefield
 var b=g.b
 g.set_process(false); g.set_physics_process(false)
 b.repulse_offsets.clear()
 b.gone.clear()
 b.threats.clear()
 b.head=0
 var y:=116.0
 while y<560.0:
  b.threats.append(y)
  y+=.5
 var count:int=b.threats.size()
 s.held_back=0.0
 s.sync_swarm(b)
 var packed:PackedFloat32Array=s.buffers[0]
 var wrong:=0
 var moved:=0 # the twin: whoever stands at the gate has to be somewhere else than whoever stands in front
 var worst:=0.0
 var line:=PackedFloat32Array([0.0,0.0])
 for j in count:
  var i:int=count-1-j
  var feet:float=s.raider_feet(b.threats[i])
  var offset:=feet-480.0
  line[0]=s.enemy_columns[b.first_id+i]*s.wave_width(feet)/74
  line[1]=offset/(s.DEPTH_SCALE*(s.ZOOM+offset*s.SLOPE))
  var x:float=packed[3+j*12]
  var z:float=packed[11+j*12]
  worst=maxf(worst,maxf(absf(x-line[0]),absf(z-line[1])))
  if absf(x-line[0])>.0001 or absf(z-line[1])>.0001: wrong+=1
  if j>0 and z!=packed[11+(j-1)*12]: moved+=1
 if moved<count-1:
  print("swarm row: the enemies do not stand in different places, nothing was compared (",moved," of ",count-1,")"); quit(1); return
 if wrong>0:
  print("FAILED swarm row: ",wrong," of ",count," enemies stand beside their place, worst ",worst); quit(1); return
 print("swarm row: ",count," places compared, the same, worst difference ",worst); quit()
