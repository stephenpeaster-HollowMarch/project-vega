extends SceneTree

# A trap in her lane always costs soldiers and a life, shot or not. In another
# lane it costs nothing. "Fewer traps" takes about 40 percent of them away.
const Battle:=preload("res://src/battle.gd")
const Conveyor:=preload("res://src/conveyor.gd")

func ready_battle(on:bool):
 var b=Battle.new(0,true)
 b.set_level(1)
 b.set_fierce(true)
 b.opening=Battle.Opening.NONE
 b.bites=on
 b.boss_at=INF
 b.recruits=100
 return b

func roll(b,lane:int,deadly:=false)->Array:
 # Put one trap just above her and let it come.
 b.belt.peaceful=true
 var item=b.belt.tracks[2][0]
 for i in b.belt.tracks[2].size():
  if b.belt.tracks[2][i].y>560 and b.belt.tracks[2][i].y<668: item=b.belt.tracks[2][i]
 item.trap=true
 item.bites=b.bites
 item.deadly=deadly
 item.mild=b.mild
 assert(item.caption().contains("HP")==(not b.mild and b.bites or deadly and not b.mild))
 item.hp=50
 item.maximum=50
 item.cost=9
 b.lane=lane
 var squad:int=b.recruits
 b.health=5
 var lost:=0
 for i in 200:
  b.foes.active.clear()
  b.threats.clear()
  b.head=0
  b.tick(1.0/60)
  lost+=b.casualties
 return [lost,5-b.health]

func _init():
 for on in [true,false]:
  var b=ready_battle(on)
  for i in 60: b.tick(1.0/60)
  var hit:=roll(b,2)
  if on: assert(hit[0]>0 and hit[1]==1,"it rolled through her")
  else: assert(hit[0]==0 and hit[1]==0)
  b=ready_battle(on)
  for i in 60: b.tick(1.0/60)
  hit=roll(b,1)
  assert(hit[0]==0 and hit[1]==0)
 # Since December 31 no trap costs health, not even the worst, only soldiers.
 for deadly in [true,false]:
  var b=ready_battle(true)
  b.mild=true
  for i in 60: b.tick(1.0/60)
  var hit:=roll(b,2,deadly)
  assert(hit[0]>0 and hit[1]==0,"a trap cost health")
 # Some cost few, some many.
 var costs:={}
 var road:=Conveyor.new()
 road.mixed=true
 road.scaled=true
 road.bites=true
 road.mild=true
 road.traps_from=0
 for i in 900:
  road.advance(i*.5,100)
  for lane in [0,2]: for item in road.tracks[lane]: if item.trap and item.hp>0: costs[item.cost]=true
 assert(costs.size()>=5 and costs.keys().max()>=3*costs.keys().min(),str(costs.keys()))
 print("trap costs with 100 soldiers: ",costs.keys())
 # Bought once and twice.
 var counts:=[]
 for bought in 3:
  var belt:=Conveyor.new()
  belt.share=pow(.6,bought)
  var many:=0
  for turn in range(0,2000,5): if not belt.thinned(turn): many+=1
  counts.append(many)
 assert(counts[0]==400 and absf(counts[1]-240)<12 and absf(counts[2]-144)<20,str(counts))
 # Never on offer in Easy, on offer now and then otherwise.
 var powers:=Battle.Powers.new()
 var seen:=0
 for i in 300:
  powers.disarms=i%2==0
  powers.draw(i)
  if powers.offers.has(Battle.Powers.DISARM):
   assert(powers.disarms)
   seen+=1
 assert(seen>30)
 # What she has is not offered again, except a strike that is used up.
 for start in 60:
  powers=Battle.Powers.new()
  powers.disarms=true
  powers.once=true
  for buy in 5:
   powers.draw(start*31+buy)
   powers.fair(20,1)
   assert(powers.offers.size()==3)
   for lane in 3:
    var power:int=powers.offers[lane]
    assert(powers.owned[power]==0 or power==Battle.Powers.ORBITAL and powers.strikes==0,"offered again")
    assert(powers.offers.count(power)==1)
   powers.take(start%3)
 print("Passed trap checks.")
 quit()
