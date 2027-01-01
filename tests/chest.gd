extends SceneTree
const Battle=preload("res://src/battle.gd")
const Jackpot=preload("res://src/jackpot.gd")
const DT:=1.0/60
# The treasure chest: it waits its time for every rank, a tap opens it and later
# ends it, what is waited less comes off everything that follows, and the coins
# and the rank never change by it.
func after_boss(rank:int,straight:=false)->Battle:
 var b:=Battle.new(0,true)
 b.straight=straight
 for flag in ["swift","second_wind","guns","fair","bites","drops","rally","warded","elites","shop","payout","showy"]: b.set(flag,true)
 b.fierce=true
 b.stages=3
 b.hazards=true
 b.set_level(1)
 b.opening=Battle.Opening.NONE
 b.set_assault(true)
 b.set_fierce(true)
 b.recruits=60
 b.time=60
 b.advance_stage()
 b.ranks[-1]=rank
 b.cleared_at=b.time
 b.stage_from=b.time+b.GATE_REST+b.rest()+(b.rows()-1)*b.ROW_TIME
 b.boss_at=b.stage_from+b.STAGE_LENGTH
 b.foes.begin(b.stage_from,b.tune.pace)
 return b

func _init():
 var lengths:=[]
 for rank in 4:
  var b:=after_boss(rank)
  var coins:int=b.coins
  # Nobody taps: it opens by itself, plays to its end, and only then the gates.
  assert(is_equal_approx(b.rest(),b.CHEER_REST+b.SHOW_REST+b.CHEST_MORE[rank]))
  assert(Jackpot.hop(b)<b.rest() and Jackpot.hop(b)>b.rest()-.6,"the gates come %.2f, the coins are in at %.2f"%[b.rest(),Jackpot.hop(b)])
  assert(Jackpot.lid_at(b)>=b.CHEST_POPS and Jackpot.lid_at(b)<Jackpot.stop_at(b))
  lengths.append(b.CHEST_PAYS[rank])
  # Now with taps, as fast as one can: score, open, end.
  var gap:float=b.boss_at-b.stage_from
  var walker:float=b.foes.next_walker-b.stage_from
  var ticks:=0
  while b.since_clear()<0:
   if ticks%6==0: b.mark(b.HURRY)
   b.health=5
   b.tick(DT)
   ticks+=1
   assert(ticks<3000)
  assert(ticks/60.0<9.5,"with taps it still takes %.1f s"%(ticks/60.0))
  assert(ticks/60.0>6.0,"a tap skipped too much: %.1f s"%(ticks/60.0))
  assert(b.ranks[-1]==rank and b.coins==coins and is_equal_approx(b.boss_at-b.stage_from,gap) and is_equal_approx(b.foes.next_walker-b.stage_from,walker))
  print("SABC"[rank]," untouched ",snappedf(b.CHEST_POPS+b.CHEST_PAYS[rank]+b.CHEST_REST,.1)," s, with taps ",snappedf(ticks/60.0,.1)," s")
 assert(lengths[0]>lengths[1] and lengths[1]>lengths[2] and lengths[2]>lengths[3])
 # It waits for his tap (Stephen, 180): a minute, two minutes, and everything that follows waits with it.
 for rank in 4:
  var w:=after_boss(rank,true)
  w.patient=true
  var apart:float=w.boss_at-w.stage_from
  for i in 60*120:
   w.health=5
   w.tick(DT)
  assert(w.chest_age()<w.CHEST_OPENS and w.chest_age()>w.CHEST_OPENS-.05,"it opened by itself after %.2f"%w.chest_age())
  assert(w.since_clear()<0 and w.chest_held>100 and is_equal_approx(snappedf(w.boss_at-w.stage_from,.001),snappedf(apart,.001)))
  w.mark(w.HURRY)
  for i in 20: w.tick(DT)
  assert(w.chest_age()>w.CHEST_OPENS+.2,"his tap did not open it")
  var after:=0
  while w.since_clear()<0 and after<3000:
   w.health=5
   w.tick(DT)
   after+=1
  assert(after<3000)
 # A tap at any other time does nothing.
 var c:=after_boss(2)
 for age in [0.0,2.0,6.0,8.6,9.4]:
  c.time=c.cleared_at+age
  var was:float=c.cleared_at
  c.hurry()
  assert(c.cleared_at==was,"a tap at %.1f"%age)
 # Before any boss has fallen the drawing asks for the times all the same.
 var fresh:=Battle.new(0,true)
 fresh.showy=true
 assert(fresh.ranks.is_empty() and Jackpot.lid_at(fresh)>0 and Jackpot.stop_at(fresh)>Jackpot.lid_at(fresh) and Jackpot.hop(fresh)>Jackpot.call_at(fresh))
 # Straight to the chest (Stephen, 147): the word goes, the chest falls, the score runs
 # while it pays, bronze to the metal of her rank, then the coins, then the gates.
 for rank in 4:
  var b:=after_boss(rank,true)
  assert(b.CHEST_LANDS>3.1 and b.CHEST_LANDS<3.6,"the chest comes right after the word")
  assert(is_equal_approx(b.rest(),b.CHEER_REST+b.SHOW_REST+b.CHEST_MORE[rank]-2.0))
  assert(Jackpot.hop(b)<b.rest() and Jackpot.hop(b)>b.rest()-.8,"the gates come %.2f, the coins are in at %.2f"%[b.rest(),Jackpot.hop(b)])
  assert(Jackpot.run_at(b)>Jackpot.lid_at(b)+.3,"the score comes before the lid is open")
  assert( Jackpot.full_at(b)<=Jackpot.stop_at(b) and Jackpot.call_at(b)<Jackpot.hop(b))
  b.wave_score=b.banked
  assert(Jackpot.counted(b,Jackpot.run_at(b))==Jackpot.first(b) and Jackpot.counted(b,Jackpot.full_at(b))==b.banked)
  assert(Jackpot.metal(b,Jackpot.run_at(b))==0 and Jackpot.metal(b,Jackpot.full_at(b))==3-rank)
  var shells:Array=Jackpot.rockets(b)
  assert(shells.size()>=5 and shells.size()<=32,"%d rockets"%shells.size())
  for n in shells.size(): assert(shells[n][0]>=b.CHEST_OPENS and shells[n][0]<Jackpot.hop(b) and (n==0 or shells[n][0]>=shells[n-1][0]))
  var coins:int=b.coins
  var ticks:=0
  while b.since_clear()<0:
   if ticks%6==0: b.mark(b.HURRY)
   b.health=5
   b.tick(DT)
   ticks+=1
   assert(ticks<3000)
  assert(ticks/60.0>6.0 and ticks/60.0<11.0,"with taps %.1f s"%(ticks/60.0))
  assert(b.ranks[-1]==rank and b.coins==coins)
  print("SABC"[rank]," straight ",snappedf(b.CHEST_POPS+b.CHEST_PAYS[rank]+b.CHEST_REST,.1)," s, with taps ",snappedf(ticks/60.0,.1)," s, rockets ",shells.size())
 # Older recordings know nothing of it.
 c.showy=false
 assert(c.chest_age()<0 and is_equal_approx(c.rest(),c.CHEER_REST+c.SHOW_REST))
 print("chest ok")
 quit()
