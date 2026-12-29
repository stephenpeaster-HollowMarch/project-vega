extends SceneTree
const Quality=preload("res://src/quality.gd")

func play(q,dt:float,frames:int):
 for i in frames: q.frame(dt)

func _init():
 # A healthy phone never loses quality, even with a hitch now and then.
 var good:=Quality.new()
 for i in 4000: good.frame(.12 if i%90==0 else 1.0/60)
 assert(good.step==0)
 # A 45 FPS phone gives up one step at a time and stops when it recovers.
 var fair:=Quality.new()
 play(fair,1.0/45,150)
 assert(fair.step==1)
 play(fair,1.0/60,1000)
 assert(fair.step==1)
 # A very slow phone drops faster, ends at the last step and stays there.
 var weak:=Quality.new()
 play(weak,1.0/24,2000)
 assert(weak.step==Quality.STEPS.size()-1 and weak.sparks()<.6)
 # Even at 12 FPS the first decision fits within three seconds of play.
 for fps in [12,20,24,30,45]:
  var test:=Quality.new()
  var frames:=0
  while frames<fps*3 and test.step==0:
   test.frame(1.0/fps)
   frames+=1
  assert(test.step==(2 if fps<36 else 1))
  print(fps," FPS input: first adjustment at ",frames," frames (",float(frames)/fps," s)")
  play(test,1.0/60,300)
  assert(test.step==(2 if fps<36 else 1))
 # A short stall among fast frames must not lower the resolution.
 var spike:=Quality.new()
 play(spike,1.0/60,65)
 play(spike,.08,8)
 play(spike,1.0/60,150)
 assert(spike.step==0)
 # Returning from another tab is not slowness.
 var away:=Quality.new()
 play(away,1.5,500)
 assert(away.step==0)
 print("Passed healthy, fair, weak and paused device checks.")
 quit()
