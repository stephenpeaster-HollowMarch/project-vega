extends "res://src/main.gd"

# Isolated fixture. Spread first use of hidden world materials over three draws.
var checking:=false
var groups:=[[],[],[]]
var saved:={}
var fingerprints:=[]
var delay_world:=false
var rows:=[]
var coin_frame:=-1
var pressed_frame:=-1
var deployed_frame:=-1

func _ready():
 delay_world=JavaScriptBridge.eval("window.splitWorld === true")
 checking=JavaScriptBridge.eval("window.checkFrames === true")
 super._ready()
 if checking: arcade.set_process(false)
 if delay_world:
  var buckets:={}
  for node in battlefield.find_children("*","GeometryInstance3D",true,false):
   if node.layers==0: continue
   var material=node.material_override
   if not material and node is MeshInstance3D and node.mesh and node.mesh.get_surface_count():
    material=node.get_active_material(0)
   if not material and node is MultiMeshInstance3D and node.multimesh and node.multimesh.mesh and node.multimesh.mesh.get_surface_count():
    material=node.multimesh.mesh.surface_get_material(0)
   var key=material.shader if material is ShaderMaterial else null
   if not buckets.has(key): buckets[key]=buckets.size()%3
   groups[buckets[key]].append(node)
   saved[node]=node.layers
  if JavaScriptBridge.eval("window.frontLoad === true"):
   groups[0].append_array(groups[2])
   groups[2].clear()
  for k in [1,2]:
   for node in groups[k]: node.layers=0
 RenderingServer.frame_post_draw.connect(observe)

func tap_at(point:Vector2):
 for down in [true,false]:
  var touch:=InputEventScreenTouch.new()
  touch.position=point
  touch.pressed=down
  _input(touch)

func observe():
 var i:=rows.size()
 rows.append([JavaScriptBridge.eval("performance.now()"),arcade.age,arcade.picking,b.time,battlefield.warm_frames])
 if delay_world and i<2:
  for node in groups[i+1]: node.layers=saved[node]
 if i==2 and delay_world:
  for node in saved:
   if node.layers!=saved[node]: print("CPU FAIL layers")
 if checking:
  var image:=get_viewport().get_texture().get_image()
  if image.is_empty(): print("CPU FAIL readback")
  fingerprints.append(hash(image.get_data()))
  if i==5:
   print("CPU pixels ",JSON.stringify([delay_world,fingerprints]))
   print("CPU DONE")
   RenderingServer.frame_post_draw.disconnect(observe)
  else: arcade._process(1.0/30)
  return
 if arcade.age>=.3 and coin_frame<0:
  coin_frame=i
  tap_at(arcade.on_cabinet(arcade.PANEL_COIN))
  if arcade.coin_at<0: print("CPU FAIL coin")
 elif arcade.picking and pressed_frame<0:
  pressed_frame=i
  tap_at(arcade.on_cabinet(arcade.BUTTON))
  if arcade.press_at<0: print("CPU FAIL start")
 if playing and deployed_frame<0: deployed_frame=i
 if deployed_frame>=0 and i>=deployed_frame+3:
  if not in_3d() or get_viewport().disable_3d or b.time<=0 or not b.fierce:
   print("CPU FAIL gameplay")
   return
  RenderingServer.frame_post_draw.disconnect(observe)
  print("CPU groups ",JSON.stringify([groups[0].size(),groups[1].size(),groups[2].size()]))
  print("CPU ",JSON.stringify([delay_world,coin_frame,pressed_frame,deployed_frame,rows]))
  print("CPU DONE")
 elif i>240: print("CPU FAIL timeout")
