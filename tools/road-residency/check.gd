extends Node2D
@export var save_records:=false
const Game=preload("res://src/main.gd")
const Battle=preload("res://src/battle.gd")
var b=Battle.new(0,true)
var formation=Game.Formation.new()
var s
var arms=preload("res://src/arms.gd").new()
var reactions=preload("res://src/reactions.gd").new()

func _draw():
 if s: arms.draw(self,b,s,270,s.BLASTS)

func memory()->Array:
 return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
  RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)]

func snapshot(label:String):
 var found:={}
 for name in ResourceLoader.list_directory("res://stage"):
  var path:="res://stage/"+name
  if name.get_extension() not in ["png","jpg"] or not ResourceLoader.has_cached(path): continue
  var tex:Texture2D=load(path)
  found[name]=[tex.get_width(),tex.get_height(),RenderingServer.texture_get_format(tex.get_rid())]
 print("CPU stage ",JSON.stringify([label,memory(),found]))

func triangles(mesh:ArrayMesh)->int:
 var count:=0
 for i in mesh.get_surface_count():
  var indices:int=mesh.surface_get_array_index_len(i)
  count+=(indices if indices>0 else mesh.surface_get_array_len(i))/3
 return count

func _ready():
 var wave:=int(JavaScriptBridge.get_interface("window").wave)
 if wave==3:
  await cold()
  return
 b.stage=wave
 for i in 10: await RenderingServer.frame_post_draw
 snapshot("initial")
 s=load("res://stage/bridge.gd").new()
 add_child(s)
 snapshot("bridge")
 b.fierce=true
 b.boss_at=200
 b.boss=5000
 b.boss_y=Battle.LINE
 b.time=220
 b.recruits=300
 b.stand_x=270
 b.choose_gap()
 b.strike_time=Battle.FIERCE_TIME[b.stage]
 b.dive_lane=1
 b.cores.arm=b.cores.BOLT
 b.cores.armed_at=b.time-2
 for i in 120: formation.follow(270,b.recruits)
 s.follow(270,1)
 var peak:=[0,0]
 for i in 24:
  b.time=220+i*.04
  b.strike_left=1.0-i*.04
  if b.stage==1 and i>=10: b.last_strike=220.4
  b.cores.hit_at=b.time-.06
  if i==8:
   for k in 4: s.siege.burst(s.actor_world(180+k*60,500),b.time+.05*k,5)
  s.sync(b,270,formation)
  queue_redraw()
  await RenderingServer.frame_post_draw
  if s.allies.visible_instance_count!=24 or s.queen.body.visible!=(b.stage==1) or s.thresher.root.visible!=(b.stage==2):
   print("CPU FAIL actors")
   return
  var sample:=memory()
  for j in 2: peak[j]=maxi(peak[j],sample[j])
 snapshot("end")
 var models:={}
 for name in ["train_loco","train_wagon","wall_pylon","wall_box"]:
  var root=load("res://stage/"+name+".glb").instantiate()
  models[name]=triangles(root.find_children("*","MeshInstance3D",true,false)[0].mesh)
  root.free()
 for name in ["drum","caps"]:
  var part:MultiMesh=s.thresher.get(name)
  models[name]=triangles(part.mesh)*part.instance_count
 print("CPU wave ",JSON.stringify([b.stage,peak,models]))
 print("CPU DONE")

func cold():
 var keep:=[]
 for i in 10: await RenderingServer.frame_post_draw
 for name in ["march2.png","hive.png","march3.png","yard.png","drum_skin.jpg","drum_cap.jpg","troops.png","train_loco.glb","train_wagon.glb","wall_pylon.glb","wall_box.glb","wall_glass.jpg"]:
  var path:String="res://stage/"+name
  if ResourceLoader.has_cached(path):
   print("CPU FAIL already cached ",name)
   return
  var before:=memory()
  var start:=Time.get_ticks_usec()
  var tex:Resource=load(path)
  var elapsed:=Time.get_ticks_usec()-start
  keep.append(tex)
  for i in 3: await RenderingServer.frame_post_draw
  print("CPU cold ",JSON.stringify([name,elapsed,memory()[0]-before[0]]))
 print("CPU DONE")
