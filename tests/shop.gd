extends SceneTree

# The coin shop: a boss pays by rank, the gates cost coins, she keeps what she
# cannot spend, and the next wave waits until the last row has passed.
const Battle:=preload("res://src/battle.gd")
func fresh(kills:int,open:=true):
 var b=Battle.new(0,true)
 b.set_level(1)
 b.shop=open
 b.kills=kills
 b.recruits=70
 b.boss_at=0
 b.time=30
 return b
func until(b,at:float):
 while b.time-b.cleared_at<at:
  b.health=5
  b.tick(1.0/60)
func _init():
 # Better rank, more coins, and always enough for one gate.
 var last:=1000
 for kills in [4600,3800,3100,1500]:
  var b=fresh(kills)
  b.advance_stage()
  var rank:int=b.ranks[-1]
  assert(b.coins==Battle.PURSE[rank] and b.coins<=last)
  last=b.coins
  var open:=0
  for i in 3: open+=int(b.can_pay(i))
  assert(open>0,"a shop without anything to buy")
 # She pays once, may run through a dear one, and the wave comes after that.
 var b=fresh(3800)
 b.advance_stage()
 assert(b.rows()==2 and b.gate_no==0)
 var had:int=b.coins
 for i in 3: if b.can_pay(i): b.lane=i
 var cost:int=b.price(b.lane)
 var wanted:int=b.powers.offers[b.lane]
 until(b,b.rest()+Battle.GATE_AT+.05)
 assert(b.coins==had-cost and b.picked==wanted and b.powers.count(wanted)==1)
 assert(b.gate_no==1 and b.powers.offers.size()==3 and b.missed_at<0)
 b.coins=0
 until(b,b.rest()+Battle.GATE_AT+Battle.ROW_TIME+.05)
 assert(b.coins==0 and b.missed_at>0 and b.powers.offers.is_empty())
 assert(b.stage_from>b.time and b.alive()==0)
 # Three rows after the second boss, and what is left comes along.
 b.coins=40
 b.kills+=3800
 b.advance_stage()
 assert(b.rows()==3 and b.coins==40+b.coins_won and b.coins_won>0)
 assert(b.powers.price(wanted,2)>cost)
 # The same run, the same shop.
 var one=fresh(3800)
 var two=fresh(3800)
 for run in [one,two]:
  run.advance_stage()
  until(run,30)
 assert(one.coins==two.coins and one.powers.owned==two.powers.owned and one.time==two.time)
 # Without the shop a gate is free and there is one row, like before.
 var old=fresh(3800,false)
 old.advance_stage()
 assert(old.rows()==1 and old.coins==0 and old.price(0)==0 and old.rest()==Battle.CHEER_REST)
 until(old,old.rest()+Battle.GATE_AT+.05)
 assert(old.powers.offers.is_empty() and old.powers.count(old.picked)==1)
 print("Shop passed: purse by rank, prices, rows, savings and old recordings.")
 quit()
