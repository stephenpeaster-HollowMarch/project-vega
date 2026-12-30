extends "res://tests/pace.gd"
# What Stephen asked for on December 30, held in numbers: longer waves, raiders
# and upgrades that start thin and grow together, and the same end of the wave.
func _init():
 var old:=start(1,false,0)
 var now:=start(1,true,0)
 assert(now.wave_length()>old.wave_length()*1.2 and absf(now.boss_at-old.boss_at-20)<.01)
 # The clock of the wave creeps at first and arrives with the boss.
 var last:=0.0
 for s in range(0,93):
  var r:float=now.ripe(float(s))
  assert(r>=last and r<=float(s)+.01)
  last=r
 assert(now.ripe(30.0)<17 and absf(now.ripe(now.wave_length())-old.BOSS_AT)<.01)
 # The belts: few and small at first, everything later, never quite empty.
 var early:=0
 var late:=0
 var big:=0
 var belt=now.belt
 belt.thin_out(.38,0,57)
 for turn in 100:
  for effect in [4,12,18,33,belt.DOUBLE]:
   if belt.comes(turn,5.0,effect):
    early+=1
    if effect>15 or effect==belt.DOUBLE: big+=1
   if belt.comes(turn,60.0,effect): late+=1
 assert(late==500 and early>50 and early<160 and big==0,"early %d late %d big %d"%[early,late,big])
 # One whole first wave with each player.
 for skill in [.15,.85]:
  var b:=start(1,true,0)
  var got:=play(b,skill,3,1)
  var at:={}
  for row in got.rows: if row[1]==0: at[row[0]]=row
  assert(at.has(30) and at[30][2]<70 and at[30][3]<60 and at[30][4]==5,"after 30 s: %s"%[at.get(30)])
  assert(at.has(20) and at[20][6]==0,"a killer in the first 20 seconds")
 print("pace ok")
 quit()
