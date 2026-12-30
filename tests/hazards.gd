extends SceneTree
const Battle=preload("res://src/battle.gd")
const Hazards=preload("res://src/hazards.gd")

# Laser gates in every wave: the zigzag can always be run, standing in a beam
# always hurts, and shots pass through.
func _init():
 var h:=Hazards.new()
 var z:float=Battle.depth(731.0)
 for kind in 3:
  for pick in 40:
   h.begin(kind,0,pick)
   # Somebody who walks at a modest pace towards the marked way gets through.
   var x:=270.0
   var t:=0.0
   while h.active(t):
    var goal:float=h.way(t,z)
    if t>.6: x=move_toward(x,clampf(goal,76,464),230.0/60)
    assert(not h.touches(t,x,z),"kind %d pick %d x %f goal %f t %f"%[kind,pick,x,goal,t])
    t+=1.0/60
   # Somebody who never moves away from a blocked spot is hit.
   var blocked:=false
   for spot in [90.0,270.0,450.0]:
    t=0
    while h.active(t):
     if h.touches(t,spot,z): blocked=true
     t+=1.0/60
   assert(blocked)
 # In a real battle each wave brings its own, exactly once, before the boss.
 var b:=Battle.new(0,true)
 b.recruits=100
 b.time=b.boss_at-Battle.OBSTACLE_AT-.5
 for i in 90:
  b.health=5
  b.tick(1.0/60)
 assert(b.obstacle_stage==0 and b.obstacle.count==2)
 var born:float=b.obstacle.born
 b.lane=1
 # Standing still between the gates still means a beam, and firing goes on.
 var shots:int=b.shot_number
 while b.obstacle.active(b.time):
  b.recruits=100
  b.health=5
  b.tick(1.0/60)
 assert(b.obstacle.struck and b.obstacle_hit>0 and b.shot_number>shots+10)
 assert(b.obstacle.born==born)
 # None in the first level, the second one has them (Stephen, December 30).
 for stage in 2:
  var c:=Battle.new(0,true)
  c.late_gates=true
  c.stage=stage
  c.recruits=100
  c.time=c.boss_at-Battle.OBSTACLE_AT-.5
  for i in 60*20:
   c.health=5
   c.recruits=100
   c.tick(1.0/60)
   if stage==0: assert(not c.obstacle.active(c.time))
  assert(c.obstacle_stage==(1 if stage==1 else -1))
 print("obstacles ok")
 quit()
