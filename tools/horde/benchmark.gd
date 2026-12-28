extends SceneTree

# Native Godot 3D crowd test. No per-enemy nodes or changes to live battle state.
const COUNTS = [128, 512, 1024, 2048]
const WARMUP = 30
const SAMPLES = 180
var crowd := MultiMesh.new()
var buffer := PackedFloat32Array()
var phase := 0
var frame := 0
var costs: Array[int] = []
var intervals: Array[int] = []
var previous := 0
var headless := DisplayServer.get_name()=="headless"

func _init():
 call_deferred("setup")

func setup():
 var camera := Camera3D.new()
 root.add_child(camera)
 camera.position=Vector3(0,12,12)
 camera.look_at(Vector3(0,0,-10))
 camera.fov=65
 var sun := DirectionalLight3D.new()
 root.add_child(sun)
 sun.rotation_degrees=Vector3(-55,-25,0)
 var floor_node := MeshInstance3D.new()
 var deck := BoxMesh.new()
 deck.size=Vector3(16,0.2,42)
 var paint := StandardMaterial3D.new()
 paint.albedo_color=Color("293449")
 deck.material=paint
 floor_node.mesh=deck
 floor_node.position=Vector3(0,-0.1,-18)
 root.add_child(floor_node)
 var args := OS.get_cmdline_user_args()
 if args.size():
  var doc := GLTFDocument.new()
  var state := GLTFState.new()
  if doc.append_from_file(args[0],state)!=OK:
   printerr("Cannot load hero GLB")
   quit(1)
   return
  var hero := doc.generate_scene(state)
  root.add_child(hero)
  hero.rotate_y(PI)
 var body := CapsuleMesh.new()
 body.radius=0.19
 body.height=0.95
 body.radial_segments=8
 body.rings=2
 var red := StandardMaterial3D.new()
 red.albedo_color=Color("ff3549")
 body.material=red
 crowd.transform_format=MultiMesh.TRANSFORM_3D
 crowd.mesh=body
 var group := MultiMeshInstance3D.new()
 group.multimesh=crowd
 root.add_child(group)
 print("Godot 3D crowd | ",DisplayServer.get_name()," | hero ",args.size()>0)
 if headless: print("Headless timings cover CPU transform updates only. No GPU or FPS measurement.")
 prepare()
 process_frame.connect(step)

func prepare():
 var n:int=COUNTS[phase]
 crowd.instance_count=n
 crowd.visible_instance_count=n
 buffer.resize(n*12)
 for i in n:
  var base := i*12
  buffer[base]=1
  buffer[base+5]=1
  buffer[base+10]=1
  buffer[base+3]=((i%32)-15.5)*0.46
  buffer[base+7]=0.475
 frame=0
 costs.clear()
 intervals.clear()
 previous=0

func step():
 var n:int=COUNTS[phase]
 var start := Time.get_ticks_usec()
 var rows := n/32
 var travel := frame*0.025
 for row in rows:
  var z := -3.0-fposmod(row*34.0/rows-travel,34.0)
  for column in 32:
   buffer[(row*32+column)*12+11]=z
 crowd.buffer=buffer
 var elapsed := Time.get_ticks_usec()-start
 if frame>=WARMUP:
  costs.append(elapsed)
  intervals.append(start-previous)
 previous=start
 frame+=1
 if frame<WARMUP+SAMPLES: return
 if crowd.visible_instance_count!=n or buffer.size()!=n*12:
  printerr("Crowd count mismatch")
  quit(1)
  return
 costs.sort()
 intervals.sort()
 print(n," enemies | CPU update median / p95 (us) ",costs[89]," / ",costs[170])
 if not headless: print("Frame interval median / p95 (ms) ",intervals[89]/1000.0," / ",intervals[170]/1000.0)
 phase+=1
 if phase==COUNTS.size():
  process_frame.disconnect(step)
  quit()
 else: prepare()
