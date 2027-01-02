extends RefCounted

# Every round leaves a real barrel in the world and flies on its own clock.
# Vega's squad fires a storm of tracers, Nyx's squad fires plasma bolts.
# All of it runs on battle time, so a paused frame holds every round in place.
const Battle=preload("res://src/battle.gd")
const TRACER_TIME:=.085
const PLASMA_TIME:=.13

var last_shot:=0
var serial:=0
# Share of squad rounds drawn. Slow phones draw fewer of the small ones.
var density:=1.0
# Draws everything from here on. Rounds cost nothing after they are fired.
const Embers=preload("res://src/embers.gd")
var embers:Embers

func hashed(i:int,salt:float)->float: return fposmod(sin(i*12.9898+salt*78.233)*43758.5453,1.0)

# Her own rounds wait for their moment: each one leaves the barrel where it is then.
var waiting:=PackedFloat64Array()

func capture(b,x:float,scene):
 # Rounds are fixed to the glass. While the picture moves in on the last boss
 # none are drawn, they would hang in the air.
 if scene.looming>.02:
  waiting.clear()
  last_shot=b.shot_number
  return
 var plasma:bool=b.hero==Battle.Hero.NYX
 if last_shot!=b.shot_number:
  waiting.clear()
  for n in (3 if b.shot_interval()>.1 else 1) if not plasma else 1: waiting.append(b.time+n*b.shot_interval()/3.0)
 while not waiting.is_empty() and waiting[0]<=b.time+.004:
  waiting.remove_at(0)
  if b.result=="" and not scene.holds_fire(b.hero): add(b,scene,scene.muzzle_world(x,b.hero),0,plasma,true)
 if last_shot==b.shot_number: return
 last_shot=b.shot_number
 var beat:float=b.shot_interval()
 # A staggered crackle from the visible rifles.
 var shown:=mini(b.firing_squad,scene.ALLIES_SHOWN)
 var guns:=mini(shown,maxi(4,roundi(14*density)))
 var bursts:=2 if beat>.1 else 1
 # The raiders that this volley fells flare up a moment later.
 for i in mini(b.impact_count,3):
  var id:int=b.impact_ids[i]
  var spot:Vector2=scene.enemy_screen(Battle.enemy_x(id,true),b.impact_y[i])
  embers.fire(spot,spot,b.time+.04,.001,id,Embers.Style.HIT,lerpf(.78,1.32,smoothstep(250,610,spot.y)),Color("d6acff") if plasma else Color("ffbf42"))
 for n in bursts:
  for k in guns:
   var i:=(k*5+last_shot*3+n*7)%shown
   if not scene.absent(i%scene.ALLIES_SHOWN): add(b,scene,scene.ally_muzzle_world(i),hashed(serial,1.0)*beat*.9,plasma,false)

func add(b,scene,muzzle:Vector3,delay:float,plasma:bool,lead:bool):
 serial+=1
 var from:Vector2=scene.on_glass(muzzle)
 if from.x<-80 or from.x>620: return
 # A flamethrower throws no shells (Stephen, December 30).
 var shells:bool=b.cores.arm!=b.cores.FIRE
 if lead and not plasma and shells and Embers.painted: scene.eject(b.time+delay,serial)
 var style:int=Embers.Style.LEAD_PLASMA if plasma and lead else Embers.Style.PLASMA if plasma else Embers.Style.LEAD if lead else Embers.Style.SQUAD
 var tint:=(Color("c77dff") if plasma else Color("ffc93c")) if lead else (Color("6fd8ff") if plasma else Color("ffd77a"))
 var to:=goal(b,scene,muzzle,lead)
 var size:=clampf(to.y/420.0,.55,1.2)
 var slot:int=embers.fire(from,to,b.time+delay,(PLASMA_TIME if plasma else TRACER_TIME)*(1.0 if lead else 1.15),serial,style,size,tint,shells)
 if lead: fresh.append([slot,to,size,style,b.time+delay])

# The star stays at the end of her barrel while she runs, turns and hops. It hung in the air where the barrel had been (found by a fresh
# reviewer, January 1). Called once a picture, after she has taken her pose.
const STAR_TIME:=.06
var fresh:=[] # her last rounds: place in the list, goal, size, kind, when fired
func follow(b,x:float,scene):
 if fresh.is_empty(): return
 if scene.holds_fire(b.hero):
  # The star of the last shot goes out, it does not swing over her head.
  for one in fresh: embers.carry(one[0],Vector2(-900,-900),Vector2(-901,-900),0,one[3])
  fresh.clear()
  return
 var from:Vector2=scene.on_glass(scene.muzzle_world(x,b.hero))
 for k in range(fresh.size()-1,-1,-1):
  var one:Array=fresh[k]
  if b.time-one[4]>STAR_TIME or b.time<one[4]-1.0: fresh.remove_at(k)
  else: embers.carry(one[0],from,one[1],one[2],one[3])

# Where this round lands on the screen.
func goal(b,scene,muzzle:Vector3,lead:bool)->Vector2:
 var spread:=Vector2(hashed(serial,3)-.5,hashed(serial,4)-.5)
 if b.fired_lane!=1:
  return scene.supply_target(b.fired_lane,b.belt.last_hit.y if b.belt and b.belt.last_hit else 354.0)+spread*Vector2(30,34)
 if b.aimed_foe: return scene.enemy_screen(b.aimed_foe.x,b.aimed_foe.y)+spread*Vector2(16,20)
 if b.impact_count>0:
  var hit:=(0 if lead else serial)%mini(b.impact_count,Battle.MAX_TRACERS)
  return scene.enemy_screen(Battle.enemy_x(b.impact_ids[hit],true),b.impact_y[hit])+spread*Vector2(16,20)
 if b.warded and (b.is_down() or b.armored()) and scene.sword:
  # It all breaks on his shield, or on him while it still grows.
  if scene.sword.behind_shield(b): return scene.on_shield(.5+spread.x*(.5 if lead else 1.0),.5+spread.y*(.5 if lead else 1.0))
  return scene.boss_focus+spread*Vector2(120,110)
 if b.boss_damage>0: return scene.boss_focus+scene.boss_runs*(TRACER_TIME+.05)+spread*Vector2(86,74)*(.35 if lead else 1.0)
 return scene.enemy_screen(270+(hashed(serial,2)-.5)*110,330)+spread*Vector2(16,20)
