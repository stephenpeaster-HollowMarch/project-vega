extends SceneTree
const Lesson=preload("res://src/lesson.gd")

func _init():
 # Time runs down before it stops, then stays stopped while the words type.
 var it:=Lesson.new()
 assert(not it.skips())
 it.begin(4,true)
 var ran:=0
 for i in Lesson.SLOW-1:
  if not it.skips(): ran+=1
 assert(ran>5 and ran<Lesson.SLOW*.6)
 for i in 200: assert(it.skips())
 assert(it.phase==Lesson.FROZEN)
 var clicks:=0
 for i in 60*8:
  if it.advance(1.0/60): clicks+=1
 assert(it.typed==it.letters and clicks>60 and it.shown()[3]==it.lines[3])
 # The answer ends it for good.
 it.finish(false)
 it.begin(5,true)
 assert(it.done and it.phase==Lesson.OFF and not it.skips())
 var mouse:=Lesson.new()
 mouse.begin(1,false)
 assert(mouse.lines[2].contains("CLICK"))
 print("Passed slow down, freeze, typing and once-only checks.")
 quit()
