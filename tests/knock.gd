extends SceneTree
const Knock=preload("res://src/knock.gd")

func _init():
 # Only soldiers near the impact are thrown, and never more than were lost.
 var spots:=[]
 for i in 24: spots.append([i,Vector2(40+i*20,700),120.0])
 var fx:=Knock.new()
 fx.strike(30,.15,10.0,spots.duplicate(),Vector2(60,700))
 assert(fx.bodies.size()>=4 and fx.bodies.size()<=Knock.MOST)
 for body in fx.bodies: assert(body.from.x<240)
 assert(fx.hold==Knock.FREEZE+10 and fx.struck(10.0))
 # The same blast in the next few ticks adds up without a second freeze.
 fx.hold=0
 fx.strike(5,.03,10.05,spots.duplicate(),Vector2(400,700))
 assert(fx.amount==35 and fx.hold==0)
 # A dodged attack throws fewer and never stops the clock.
 var wide:=Knock.new()
 wide.strike(30,.15,10.0,spots.duplicate(),Vector2(60,700),false)
 assert(wide.hold==0 and not wide.direct and wide.bodies.size()<=4 and wide.force(10.1)<fx.force(10.1))
 # One lost soldier is one body and no freeze.
 var small:=Knock.new()
 small.strike(1,.01,3.0,spots.duplicate(),Vector2(300,700),false)
 assert(small.bodies.size()==1 and small.hold==0)
 # A small squad with all its members on screen must not throw double.
 for size in range(1,25):
  for lost in range(1,size+1):
   small.reset()
   small.strike(lost,float(lost)/size,4.0,spots.slice(0,size),Vector2(300,700))
   assert(small.bodies.size()<=lost and small.bodies.size()<=Knock.MOST)
 small.reset()
 assert(small.bodies.is_empty() and small.force(3.0)==0)
 print("Passed impact targeting, merge and small loss checks.")
 quit()
