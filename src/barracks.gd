extends RefCounted

# THE BARRACKS (Stephen and his sister, queue 96). After the treasure chest she
# can spend her coins on special soldiers: two join at once, and from then on
# some of the soldier packs on the belts bring one more. After that comes one
# single power gate, no longer rows of them. Only rules here, the picture is in
# barracks_view.gd. SWITCHED OFF (battle.hires) until he has seen it.
const LASTS:=14.0 # then it goes on by itself
const POOR:=5.0 # nothing she could pay: a look at what she could have
const TAP:=130 # how a tap is recorded: 0 laser, 1 mortar, 2 go on
const PRICES:=[85,65]
const DEARER:=1.5 # every further pair
const JOIN:=2
const RARE:=5 # one pack in so many holds a special soldier
var bought:=[0,0]
var bought_at:=[-10.0,-10.0]
var refused_at:=-10.0

func price(kind:int)->int: return roundi(PRICES[kind]*pow(DEARER,bought[kind])/5.0)*5
func pays(b,kind:int)->bool: return b.coins>=price(kind) and b.heavies.count[kind]<b.heavies.MOST
func owned()->bool: return bought[0]+bought[1]>0

# Seconds since it opened, or -1.
func age(b)->float:
 if not b.hires or not b.shop or not b.fierce or b.stage<1 or b.result!="": return -1.0
 var t:float=b.time-b.cleared_at-b.rest_before()
 return t if t>=0 and t<LASTS else -1.0
func open(b)->bool: return age(b)>=0

func tap(b,what:int):
 if not open(b): return
 if what==2:
  if age(b)>.4: b.skip(LASTS-age(b))
  return
 if not pays(b,what):
  refused_at=b.time
  return
 b.coins-=price(what)
 bought[what]+=1
 bought_at[what]=b.time
 b.heavies.join(b,what,JOIN)
 b.new_row() # the gate behind it knows what is left in the purse

func tick(b):
 if not open(b): return
 var last:float=maxf(bought_at[0],bought_at[1])
 # Nothing left she can pay: no use in waiting.
 if not pays(b,0) and not pays(b,1) and age(b)>(POOR if last<b.cleared_at else 0.0) and b.time-last>1.6: b.skip(LASTS-age(b))

# Does this pack hold one, and which.
func inside(turn:int)->int:
 if not owned() or (turn*7+3)%RARE!=0: return -1
 if bought[0]==0: return 1
 if bought[1]==0: return 0
 return (turn/RARE)%2
