extends SceneTree

# December 30: more health after his fall, no repairs during a boss on medium and
# hard, troops when she uses her power against a boss or when few are left.
const Battle:=preload("res://src/battle.gd")
const Conveyor:=preload("res://src/conveyor.gd")

func fight(level:int,on:bool)->Battle:
 var b=Battle.new(0,true)
 b.set_level(level)
 b.opening=Battle.Opening.NONE
 b.second_wind=true
 b.guns=true
 b.fair=true
 b.rally=on
 b.boss_at=b.time+.02
 return b

func keep(b,squad:int):
 b.health=5
 b.wounds=0
 b.recruits=squad

# Containers with troops, and repairs, that come in during so many seconds.
func riding(b,seconds:float,squad:int,power_at:=-1.0)->Array:
 var seen:={}
 var troops:=0
 var heals:=0
 for i in int(seconds*60):
  keep(b,squad)
  b.boss=b.boss_max
  if power_at>=0 and i==int(power_at*60):
   b.charge=1
   b.activate()
  b.tick(1.0/60)
  for lane in [0,2]:
   for k in b.belt.tracks[lane].size():
    var item=b.belt.tracks[lane][k]
    var tag:=[lane,k,item.lap]
    if item.hp<=0 or item.y<215 or item.trap or seen.has(tag): continue
    seen[tag]=true
    if item.effect==Conveyor.HEAL: heals+=1
    elif Conveyor.pays(item): troops+=1
 return [troops,heals]

func _init():
 # His health after the fall.
 var health:={}
 for level in 3:
  for on in [false,true]:
   var b=fight(level,on)
   b.go_soon=true
   var guard:=0
   while not b.swords() and guard<1500:
    keep(b,100)
    b.tick(1.0/60)
    guard+=1
   assert(b.swords())
   health[[level,on]]=b.boss_max
  assert(is_equal_approx(health[[level,true]]/health[[level,false]],[1.0,1.25,1.5][level]))
 # What rides in while a boss is up. The first seconds still show what was on its way.
 for level in 3:
  var before=fight(level,false)
  riding(before,14,100)
  var old:=riding(before,40,100)
  var plain=fight(level,true)
  riding(plain,14,100)
  var many:=riding(plain,40,100)
  var low=fight(level,true)
  riding(low,14,8)
  var few:=riding(low,40,8)
  var called=fight(level,true)
  riding(called,14,100)
  var help:=riding(called,40,100,2.0)
  print("level ",level," troops, repairs in 40 s: before ",old," now ",many," few left ",few," with her power ",help)
  assert(few[0]>many[0],"no help for a small squad")
  assert(help[0]>many[0],"her power brings nobody")
  if level>0: assert(many[1]+few[1]+help[1]==0,"a repair during a boss")
 print("Passed the rules of December 30 for boss fights.")
 quit()
