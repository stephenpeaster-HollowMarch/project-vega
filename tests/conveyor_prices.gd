extends SceneTree

const Belt=preload("res://src/conveyor.gd")

# Force the reference belt to refresh every untouched item, as before the cache.
func _init():
 var reference=Belt.new()
 var cached=Belt.new()
 for tick in 5400:
  var now:=tick/60.0
  var squad:int=[0,12,140,256,180,5][(tick/211)%6]
  reference.priced_squad=-1
  for belt in [reference,cached]:
   belt.scaled=tick%501>=3
   belt.traps_from=0
   belt.mixed=true
   belt.set_closed(tick%650<68)
   belt.set_empty(tick%807>=701)
   belt.set_maxed(squad==256)
   belt.price_scale=1.2 if tick%73<35 else .85
   belt.trap_scale=1.4 if tick%89<46 else .9
   if tick%151==0: belt.price(belt.tracks[2][2],2,2,45)
   belt.advance(now,squad)
   belt.refresh_rewards(squad,tick%6,(tick%101)*.01)
   if tick%13==0 and belt.focus[0]: belt.hit(0,2,now)
   if tick%19==0 and belt.focus[2]: belt.hit(2,9,now)
  for lane in [0,2]:
   assert(reference.tracks[lane].find(reference.focus[lane])==cached.tracks[lane].find(cached.focus[lane]))
   for i in Belt.ROWS:
    var a=reference.tracks[lane][i]
    var b=cached.tracks[lane][i]
    assert(a.hp==b.hp and a.maximum==b.maximum and a.cost==b.cost and a.blocked==b.blocked)
 print("Matched 108000 prices, damage states and trap costs across 5400 ticks.")
 quit()
