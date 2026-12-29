extends SceneTree
const Quality=preload("res://src/quality.gd")

func play(q,dt:float,frames:int):
 for i in frames: q.frame(dt)

# A device whose frame time follows the pixels it has to fill.
func fill(q,full:float,frames:int):
 for i in frames: q.frame(maxf(1.0/60,full*(.12+.88*pow(q.STEPS[q.step].sharp/2.0,2))))

func _init():
 # A healthy phone never loses quality, even with a hitch now and then.
 var good:=Quality.new()
 for i in 4000: good.frame(.12 if i%90==0 else 1.0/60)
 assert(good.step==0)
 # A phone that cannot fill the pixels gives some up and is smooth again.
 var fair:=Quality.new()
 fill(fair,1.0/42,300)
 assert(fair.step==2)
 # Later it tries the sharper picture twice, then settles where it is smooth.
 fill(fair,1.0/42,60*120)
 assert(fair.climbs==0 and fair.step>=1 and fair.step<=2)
 # A very slow one ends at a low step and stays there.
 var weak:=Quality.new()
 fill(weak,1.0/12,4000)
 assert(weak.step>=3 and weak.sparks()<.75)
 # When fewer pixels do not help, sharpness comes back and stays.
 var busy:=Quality.new()
 var blurred:=0
 for i in 60*60:
  busy.frame(1.0/38)
  if busy.step>0: blurred+=1
 assert(busy.step==0 and blurred<60*8)
 # A phone held up by scripts keeps its sharp picture from the start.
 var scripted:=Quality.new()
 for i in 60*30:
  scripted.frame(1.0/38,1.0/50)
  assert(scripted.step==0)
 # Returning from another tab is not slowness.
 var away:=Quality.new()
 play(away,1.5,500)
 assert(away.step==0)
 print("Passed healthy, fill, weak, busy and paused device checks.")
 quit()
