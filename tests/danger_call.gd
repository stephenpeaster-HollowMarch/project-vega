extends SceneTree
# DANGER only while raiders get through and she is in a power-up lane, the arrows point
# to the road, and it is gone the moment she is back or the boss is there.
const Battle=preload("res://src/battle.gd")
const Call=preload("res://src/danger_call.gd")
func _init():
 var b:=Battle.new()
 var call_:=Call.new()
 b.time=20
 b.lane=2
 assert(Call.way(b)==0 and call_.since(b)<0)
 b.breach_at=20.0
 b.breach_count=1
 assert(Call.way(b)==0)
 b.breach_count=2
 assert(Call.way(b)==-1 and call_.since(b)==0)
 b.time=20.5
 assert(is_equal_approx(call_.since(b),.5))
 b.lane=0
 assert(Call.way(b)==1)
 b.lane=1
 assert(Call.way(b)==0 and call_.since(b)<0)
 b.lane=2
 b.time=20.0+Call.HOLD+.1
 assert(Call.way(b)==0)
 b.time=20.5
 b.boss=100
 assert(Call.way(b)==0)
 b.boss=0
 b.result="Vega fell"
 assert(Call.way(b)==0)
 # The light runs away from her: at the start the arrow at her feet is the brightest.
 assert(Call.run(0,0)>Call.run(1,0) and Call.run(1,.1)>Call.run(0,.1))
 for dir in [-1,1]:
  var p:=Call.arrow(Vector2.ZERO,34,104,17,dir)
  assert(signf(p[2].x)==dir)
 print("Danger call passed")
 quit()
