extends SceneTree
const Battle=preload("res://src/battle.gd")
func _init():
 for strategy in [0,1,2,3]:
  var b=Battle.new()
  for frame in 6000:
   if strategy == 1:
    b.lane=0
   elif strategy >= 2:
    b.lane=1 if b.time>=72 or (b.threats.size() and b.threats[0]>560) else (0 if b.recruits<4 else 2)
    if strategy==3:b.activate()
   b.tick(1.0/60)
   if b.result!="":break
  assert(b.recruits<=256)
  assert(b.result == ("Vega fell" if strategy<2 else "Bridge secured"))
  print(strategy," ",b.result," ",b.time," ",b.recruits," ",b.kills)
 quit()
