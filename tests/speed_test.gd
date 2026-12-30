extends SceneTree
const Game=preload("res://src/main.gd")
const Recorder=preload("res://src/recorder.gd")
func _init(): call_deferred("run")

class Page:
 var on:=true
 var got:=[]
 var finished:=false
 func mark(_name): pass
 func put(json,frames): got.append([JSON.parse_string(json),Marshalls.base64_to_raw(frames)])
 func begin(): pass
 func done(): finished=true

# The speed test plays every take by itself, the same fight each time, records
# every frame of it, and leaves the game as it was.
func run():
 var g=Game.new()
 root.add_child(g)
 g.set_physics_process(false)
 g.set_process(false)
 var page:=Page.new()
 g.recorder.page=page
 g.menu.hide()
 g.select(1)
 g.steer(Vector2(270,700),true)
 var sharp:int=g.quality.step
 g.speed_test.begin(g)
 var ticks:=0
 while g.speed_test.on and ticks<20000:
  g._physics_process(1.0/60)
  g.knock.hold=0
  ticks+=1
  # Uneven frames, so nothing here depends on the clock of this machine.
  g.recorder.last=Time.get_ticks_usec()-(16000+ticks%7*1000)
  g.recorder.frame(g)
 assert(page.finished and not g.speed_test.on)
 assert(page.got.size()==g.speed_test.TAKES.size()*2,str(page.got.size()))
 var kills:=[{},{}]
 for one in page.got:
  var head:Dictionary=one[0]
  assert(head.kind=="test" and one[1].size()==int(head.many)*6 and head.many>300,str(head.many))
  var seen:=0
  for m in head.marks: seen|=int(m[1])
  assert(seen&(Recorder.Now.OVERDRIVE if head.hero==0 else Recorder.Now.WELL),"no special move in "+head.take)
  kills[int(head.hero)][int(head.many)]=true
 # The same scene: every take is just as long.
 assert(kills[0].size()==1 and kills[1].size()==1,str(kills))
 assert(g.quality.step==sharp and not g.sound.still and g.recorder.test=="")
 print("speed test ok, ",page.got.size()," takes, ",snappedf(ticks/60.0,1)," s")
 quit()
