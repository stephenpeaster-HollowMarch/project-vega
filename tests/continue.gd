extends SceneTree
# CONTINUE (Stephen, January 1, 183 and 184): she gets up where she fell, the same wave goes on, and it costs half the score.
const Battle:=preload("res://src/battle.gd")
const DT:=1.0/60

func fresh(level:int)->Battle:
 var b=Battle.new(Battle.Hero.VEGA,true)
 b.set_level(level)
 for what in ["second_wind","hive","yard","shop","guns","drops","fair","bites","swift","payout","brews","wears","rally","warded","elites","showy","keen","fairer","straight","patient","sparing","taps_boss","slow","late_gates","one_ward","grabs","duels","mild","squadrons","hires","step_back"]: b.set(what,b.fierce)
 return b

func fall(b:Battle):
 b.recruits=0
 b.health=1
 b.hurt(1,270)
 assert(b.result=="Vega fell")

func _init():
 for level in 3:
  for stage in 3:
   for with_boss in [false,true]:
    var b:=fresh(level)
    for i in 60*20: b.tick(DT)
    if stage>0:
     for k in stage:
      b.advance_stage()
      b.health=5
      for i in 60*12: b.health=5; b.recruits=maxi(40,b.recruits); b.result=""; b.tick(DT)
    if with_boss:
     b.time=b.boss_at
     for i in 60*9: b.health=5; b.recruits=maxi(40,b.recruits); b.result=""; b.tick(DT)
    b.bonus_points+=5000
    fall(b)
    var was:={"stage":b.stage,"time":b.time,"boss":b.boss,"score":b.score(),"ranks":b.ranks.size(),"powers":str(b.powers.owned)}
    # It stands still for as long as the cabinet is up.
    for i in 600: b.tick(DT)
    assert(b.time==was.time)
    b.get_up()
    assert(b.result=="" and b.health==5 and b.recruits>=b.HELP and b.continues==1)
    assert(b.stage==was.stage and b.time==was.time and b.boss==was.boss and b.ranks.size()==was.ranks and str(b.powers.owned)==was.powers)
    assert(b.score()==was.score/2)
    # For a moment nothing can touch her, then it is as dangerous as ever.
    var left:=b.recruits
    var until:=b.time+b.SPARED-.1
    while b.time<until: b.tick(DT); assert(b.health==5 and b.recruits>=left and b.result=="")
    while b.shielded and b.time<until+2: b.tick(DT)
    assert(not b.shielded)
    # Twice in one run, half of what is left then.
    b.bonus_points+=3000
    fall(b)
    var again:=b.score()
    b.get_up()
    assert(b.continues==2 and b.score()==again/2 and b.stage==was.stage)
 # Whoever has won does not get up again.
 var won:=fresh(1)
 won.result="Bridge secured"
 won.get_up()
 assert(won.result=="Bridge secured" and won.continues==0)
 print("She gets up in every wave and boss fight, on all three levels: same moment, half the score.")
 quit()
