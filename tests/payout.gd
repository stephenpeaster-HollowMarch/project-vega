extends SceneTree
# The score after a Continue, up to the chest (Stephen, 195, January 1: "The game froze and crashed during first chest opening"). A Continue takes half
# the score away, so what stands banked before the boss can lie below zero. The golden digits over the chest have no minus: on his phone the game died.
const Battle=preload("res://src/battle.gd")
const Jackpot=preload("res://src/jackpot.gd")
func _init(): call_deferred("run")
func run():
 var signs:={}
 for continues in 4:
  for kills in [0,7,900,4127]:
   var b:=Battle.new(0,true)
   for flag in ["swift","second_wind","guns","fair","bites","drops","rally","warded","elites","shop","payout","showy","straight","patient"]: b.set(flag,true)
   b.fierce=true
   b.stages=3
   b.hazards=true
   b.set_level(1)
   b.opening=Battle.Opening.NONE
   b.set_assault(true)
   b.set_fierce(true)
   b.recruits=64
   b.time=60
   for n in continues:
    b.kills+=kills
    b.result="Vega fell"
    b.health=0
    var before:int=b.score()
    b.get_up()
    assert(b.score()==before/2 and b.score()>=0,"a Continue makes %d out of %d"%[b.score(),before])
   b.kills+=kills
   b.advance_stage()
   b.cleared_at=b.time
   if continues>0 and kills>0: signs[b.banked-b.wave_score<0]=true
   for step in 400:
    b.time=b.cleared_at+step*.05
    for value in [Jackpot.first(b),Jackpot.counted(b,step*.05),Jackpot.on_hud(b)]:
     assert(value>=0 and value<=b.banked,"the score shows %d of %d after %d Continues"%[value,b.banked,continues])
     for letter in Jackpot.spread(value): assert(letter in "0123456789,")
 assert(signs.has(true),"the test never had a score below zero, it proves nothing")
 # Whatever number comes: the golden digits stand, none is missing.
 if ResourceLoader.exists("res://stage/coins.gd"):
  var home:=Node3D.new()
  root.add_child(home)
  var gold=load("res://stage/coins.gd").new(home)
  for value in [0,7,999,1000,48210,-21210,-1,1234567]:
   gold.write(value,60.0,Vector2(270,120),0.0,1.0,0.0)
   var seen:=0
   for piece in gold.digits:
    if piece.visible:
     seen+=1
     assert(piece.mesh!=null)
   assert(seen==Jackpot.spread(value).length() and seen>0,"%d: %d digits stand"%[value,seen])
 # The overdrive fills as slowly as he asked (196): 25 s on easy, twice as long on medium, and 65 percent slower on hard.
 for level in 3:
  var c:=Battle.new(0,true)
  c.fierce=true
  c.sparing=true
  c.set_level(level)
  c.opening=Battle.Opening.NONE
  c.charge=0
  # The plain filling by itself: the smallest step of five seconds. Orbs and losses come on top.
  var step_of:=INF
  for n in 300:
   c.health=5
   c.threats.clear()
   var had:float=c.charge
   c.tick(1.0/60)
   if c.charge>had: step_of=minf(step_of,c.charge-had)
  var takes:=1.0/step_of/60.0
  var wanted:float=[25.0,50.0,71.4][level]
  assert(absf(takes-wanted)<1.0,"overdrive on level %d after %.1f s, not %.1f"%[level,takes,wanted])
 # At the chest she stands in the middle, and is free again before the gates come (199).
 var s:=Battle.new(0,true)
 for flag in ["swift","shop","payout","showy","straight","patient"]: s.set(flag,true)
 s.fierce=true
 s.stages=3
 s.hazards=true
 s.set_level(1)
 s.time=60
 assert(not s.at_chest())
 s.advance_stage()
 s.cleared_at=s.time
 assert(s.at_chest())
 s.time=s.cleared_at+Jackpot.hop(s)-.05
 assert(s.at_chest())
 s.time=s.cleared_at+s.rest()-.05
 assert(not s.at_chest(),"she is still held when the next thing begins")
 print("Payout passed: after a Continue the score counts up from zero, every digit stands")
 quit()
