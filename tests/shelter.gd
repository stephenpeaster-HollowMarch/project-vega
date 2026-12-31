extends SceneTree
# Is the way to safety believable? docs/safe-areas.md, Stephen's rule of December 31.
# Every attack of every boss, from every place she can stand, with many dice.
#  1. There is a safe spot, and the blow does not reach it.
#  2. Out of a blow that comes from him nobody ever runs toward him.
#  3. No danger behind a safe spot, seen from him: there she would stand in the beam.
#  4. It is near enough to walk there while the warning runs.
const Battle=preload("res://src/battle.gd")
const Cycle=preload("res://src/attack_cycle.gd")
const Formation=preload("res://src/formation.gd")
const PACE:=300.0 # units a second, well below what she runs
var fails:=[]
func _init():
 # What the game plays today. The first sets only live on in old recordings.
 var sets:=[[0,Cycle.ARTILLERY],[0,Cycle.TWINS],[0,Cycle.MELEE],[1,Cycle.SKY],[2,Cycle.YARD]]
 var seen:={}
 for pair in sets:
  for entry in pair[1]:
   var from:String=Cycle.FROM.get(entry.kind,"")
   if from=="":
    fails.append([entry.kind,"where does it come from? Cycle.FROM"])
    continue
   seen[entry.kind]=0
   for x in range(int(Cycle.LEFT),int(Cycle.LEFT+Cycle.WIDTH)+1,29):
    for row in range(int(Cycle.TOP),int(Cycle.TOP+Cycle.HEIGHT)+1,14):
     for dice in 3: seen[entry.kind]+=look(pair[0],entry,from,Vector2(x,row),dice)
 for kind in seen: print(kind,"  ",Cycle.FROM[kind],"  ",seen[kind]," places")
 var told:={}
 for f in fails:
  var what:String=str(f[0])+": "+(f[1] if f.size()==2 else f[5])
  told[what]=told.get(what,0)+1
  if told[what]<4: print("NOT BELIEVABLE ",f)
 for what in told: print(told[what]," times ",what)
 print("Every way to safety is believable" if fails.is_empty() else "%d faults"%fails.size())
 quit(1 if fails.size() else 0)

func hit(at:Vector2,c,b)->bool:
 for zone in c.zones:
  if zone.has("rect") and zone.rect.has_point(at): return true
  if zone.has("polygon") and Geometry2D.is_point_in_polygon(at,zone.polygon): return true
  if zone.has("arm"):
   if c.beneath(at,zone,b): return true
  elif zone.has("center") and near(at,zone,b): return true
 return false

func look(stage:int,entry:Dictionary,from:String,at:Vector2,dice:int)->int:
 var b=Battle.new(dice+1,true)
 b.fierce=true
 b.step_back=OS.get_environment("OLD_WAY")==""
 b.stage=stage
 b.boss_max=100
 b.boss=100
 b.stand_x=at.x
 b.stand_y=at.y
 var c=Cycle.new(dice*77+1,[entry])
 c._start(b)
 if entry.kind=="volley": c.fire(b)
 var spot:Vector2=c.refuge(at) if hit(at,c,b) else at
 var told:=[entry.kind,"stands",at.round(),"safe",spot.round()]
 if spot.x<Cycle.LEFT-1 or spot.x>Cycle.LEFT+Cycle.WIDTH+1 or spot.y<Cycle.TOP-1 or spot.y>Cycle.TOP+Cycle.HEIGHT+1: fails.append(told+["off the road"])
 if hit(spot,c,b): fails.append(told+["still in it"])
 if from!="sky":
  if spot.y<at.y-1: fails.append(told+["toward him"])
  # Every place that would be green, not only the one next to her.
  for x in range(int(Cycle.LEFT)+4,int(Cycle.LEFT+Cycle.WIDTH),24):
   for row in range(int(Cycle.TOP)+4,int(Cycle.TOP+Cycle.HEIGHT),18):
    var green:=Vector2(x,row)
    if hit(green,c,b): continue
    var away:=Vector2(0,1) if from=="lane" or c.zones[0].has("rect") else (green-Vector2(270,Cycle.TOP-200)).normalized()
    for step in range(12,170,12):
     var behind:=green+away*step
     if behind.y>Cycle.TOP+Cycle.HEIGHT-1: break
     if hit(behind,c,b):
      fails.append(told+["green in front of the blow",green])
      return 1
 if spot.distance_to(at)/PACE>c.warned/60.0: fails.append(told+["too far, seconds",snappedf(spot.distance_to(at)/PACE,.01),"warning",snappedf(c.warned/60.0,.01)])
 return 1

func near(at:Vector2,zone:Dictionary,b)->bool:
 var dx:float=(at.x-zone.center.x)/zone.radius
 var dz:float=(Battle.depth(at.y)-Battle.depth(zone.center.y))/(zone.radius*Battle.ACROSS*.8)
 return dx*dx+dz*dz<=1
