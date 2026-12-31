extends RefCounted

# HORNET SQUADRON (Stephen, December 30, queue 115). In the second level a row of
# hornets flies in over her troops, each with a bomb. A wide ring closes on every
# one of them: tapped in time it is shot down, too late the ring turns red and
# that one drops its load. Every bomb costs soldiers, never a life, and every tap
# spares some: it need not be perfect. Only rules and times here. SWITCHED OFF
# (battle.squadrons) until he has approved a picture of the hornet and played it.
const TAP:=143 # how a tap on one of them is recorded, with its place in the row
const MANY:=[3,4,5] # easy, medium, hard
const LIFE:=[1.9,1.45,1.1] # how long a ring needs to close ("you have to be pretty quick")
const COMES:=1.3 # from the horizon to their places over the troops
const APART:=.42 # one ring opens after the other
const FALL:=.65 # from the red ring to the ground
const LEAVES:=1.2
const SHARE:=.05 # of the squad, for one bomb
const POINTS:=150
const TIMES:=2 # flights in one wave
const FIRST:=14.0 # after the wave has begun, and then the pause between two
const PAUSE:=22.0
const CLEAR:=11.0 # none so close before the boss
const APRON:=84.0 # between two neighbours, in her own columns
var began:=-100.0
var level:=1
var flights:=0
var wave:=-1
var due:=INF
var shot:=[] # when each was hit, or -1
var bombs:=[] # when each bomb was let go, or -1
var landed:=[]
var lost:=0 # soldiers in this flight, for the eye

func size()->int: return shot.size()
func on(now:float)->bool: return not shot.is_empty() and now<ends()
func ends()->float: return began+COMES+APART*(size()-1)+LIFE[level]+FALL+LEAVES
func opens(i:int)->float: return began+COMES+APART*i
# 1 when the ring opens, 0 when it is red.
func left(i:int,now:float)->float: return clampf(1-(now-opens(i))/LIFE[level],0,1)
func is_open(i:int,now:float)->bool: return i>=0 and i<size() and shot[i]<0 and bombs[i]<0 and now>=opens(i)
func column(i:int)->float: return 270+(i-(size()-1)*.5)*APRON
func perfect()->bool: return not shot.is_empty() and shot.min()>=0

func clear():
 shot=[]
 bombs=[]
 landed=[]
 wave=-1
 due=INF

func begin(b):
 level=b.level
 began=b.time
 flights+=1
 lost=0
 shot=[]
 bombs=[]
 landed=[]
 for i in MANY[level]:
  shot.append(-1.0)
  bombs.append(-1.0)
  landed.append(false)

func hit(b,i:int)->bool:
 if not is_open(i,b.time): return false
 shot[i]=b.time
 b.bonus_points+=POINTS
 return true

# Nothing else asks for her thumbs at the same time.
func quiet(b)->bool: return b.boss<=0 and not b.aiming() and not b.bare() and b.obstacle_free() and b.time<b.boss_at-CLEAR

func tick(b):
 if b.stage!=1 or b.boss>0:
  if not shot.is_empty() or wave>=0: clear()
  return
 if wave!=b.stage:
  wave=b.stage
  flights=0
  due=b.stage_from+FIRST
 if on(b.time):
  for i in size():
   if shot[i]<0 and bombs[i]<0 and b.time>=opens(i)+LIFE[level]: bombs[i]=b.time
   if bombs[i]>=0 and not landed[i] and b.time>=bombs[i]+FALL:
    landed[i]=true
    lost+=b.bombed(maxi(1,ceili(b.recruits*SHARE)),column(i))
  return
 shot=[]
 if flights<TIMES and b.time>=due and b.time>=b.stage_from:
  if quiet(b):
   begin(b)
   due=ends()+PAUSE

func snapshot()->String: return "%d:%d:%d:%d"%[flights,size(),shot.filter(func(t): return t>=0).size(),lost]
