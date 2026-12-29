extends RefCounted

# Every round leaves a real barrel in the world and flies on its own clock.
# Vega's squad fires a storm of tracers, Nyx's squad fires plasma bolts.
# All of it runs on battle time, so a paused frame holds every round in place.
const Battle=preload("res://src/battle.gd")
const TRACER_TIME:=.085
const PLASMA_TIME:=.13
const FLASH:=.055
const SMOKE:=.55
const CASING:=.62
const LIMIT:=150

class Shot:
 var from:=Vector3.ZERO # muzzle in the world
 var x:=270.0 # target in raider columns, or a screen point for bosses and cargo
 var y:=0.0
 var kind:=0 # 0 raider, 1 boss, 2 cargo, 3 empty road
 var lane:=1
 var born:=0.0
 var flight:=.1
 var lead:=false
 var id:=0

var shots:Array[Shot]=[]
var last_shot:=0
var serial:=0
# Share of squad rounds drawn. Slow phones draw fewer of the small ones.
var density:=1.0
var near:=PackedVector2Array()
var far:=PackedVector2Array()

func hashed(i:int,salt:float)->float: return fposmod(sin(i*12.9898+salt*78.233)*43758.5453,1.0)

func capture(b,x:float,scene):
 if last_shot==b.shot_number: return
 last_shot=b.shot_number
 var plasma:bool=b.hero==Battle.Hero.NYX
 var beat:float=b.shot_interval()
 # One lead stream and a staggered crackle from the visible rifles.
 var shown:=mini(b.firing_squad,scene.ALLIES_SHOWN)
 var guns:=mini(shown,maxi(4,roundi(14*density)))
 var bursts:=2 if beat>.1 else 1
 for n in (3 if beat>.1 else 1) if not plasma else 1:
  add(b,scene,scene.muzzle_world(x,b.hero),-1,n*beat/3.0,plasma,true)
 for n in bursts:
  for k in guns:
   var i:=(k*5+last_shot*3+n*7)%shown
   add(b,scene,scene.ally_muzzle_world(i),i,hashed(serial,1.0)*beat*.9,plasma,false)
 while shots.size()>LIMIT: shots.pop_front()

func add(b,scene,from:Vector3,gun:int,delay:float,plasma:bool,lead:bool):
 serial+=1
 var shot:=Shot.new()
 shot.id=serial
 shot.from=from
 shot.born=b.time+delay
 shot.lead=lead
 shot.flight=(PLASMA_TIME if plasma else TRACER_TIME)*(1.0 if lead else 1.15)
 shot.lane=b.fired_lane
 if b.fired_lane!=1:
  shot.kind=2
  shot.y=b.belt.last_hit.y if b.belt and b.belt.last_hit else 354.0
 elif b.blocked_at==b.time:
  # The round flattens itself on the obstacle.
  shot.kind=4
  shot.x=hashed(serial,2)-.5
  shot.y=b.blocked_z
 elif b.aimed_foe:
  shot.x=b.aimed_foe.x
  shot.y=b.aimed_foe.y
 elif b.impact_count>0:
  var hit:=(0 if lead else serial)%mini(b.impact_count,Battle.MAX_TRACERS)
  shot.x=Battle.enemy_x(b.impact_ids[hit],true)
  shot.y=b.impact_y[hit]
 elif b.boss_damage>0: shot.kind=1
 else:
  shot.kind=3
  shot.x=270+(hashed(serial,2)-.5)*110
  shot.y=330
 shots.append(shot)

func goal(shot:Shot,scene)->Vector2:
 var spread:=Vector2(hashed(shot.id,3)-.5,hashed(shot.id,4)-.5)
 match shot.kind:
  1: return scene.boss_focus+spread*Vector2(86,74)*(.35 if shot.lead else 1.0)
  2: return scene.supply_target(shot.lane,shot.y)+spread*Vector2(30,34)
  4:
   # It keeps to the obstacle while that rolls on.
   var ahead:float=(shot.from.x*.35+shot.x*7.0)
   return scene.cam.unproject_position(Vector3(ahead,2.2+hashed(shot.id,4)*3.6,shot.y+.3))
 return scene.enemy_screen(shot.x,shot.y)+spread*Vector2(16,20)

func paint(canvas,b,scene,glow:Callable):
 var plasma:bool=b.hero==Battle.Hero.NYX
 var lead_tint:=Color("c77dff") if plasma else Color("ffc93c")
 var squad_tint:=Color("6fd8ff") if plasma else Color("ffe08a")
 near.clear()
 far.clear()
 var stale:=0
 var flashes:=0
 for shot in shots:
  var age:float=b.time-shot.born
  if age>CASING:
   stale+=1
   continue
  if age<0: continue
  var from:Vector2=scene.cam.unproject_position(shot.from)
  if from.x<-80 or from.x>620: continue
  if shot.lead: trail_off(canvas,shot,from,age,plasma,glow)
  if age<FLASH: flash(canvas,shot,from,age,lead_tint if shot.lead else squad_tint,glow)
  var f:=age/shot.flight
  if f>1.0:
   if f<2.6: splash(canvas,shot,goal(shot,scene),(f-1.0)/1.6,lead_tint if shot.lead else squad_tint,plasma,glow)
   continue
  var to:=goal(shot,scene)
  var tip:=from.lerp(to,f)
  var dir:=from.direction_to(to)
  # The lens shrinks everything toward the gate.
  var size:=lerpf(1.0,.42,f)
  if plasma: bolt(canvas,tip,dir,size*(1.75 if shot.lead else 1.08),lead_tint if shot.lead else squad_tint,glow)
  else:
   var tail:=tip-dir*minf(from.distance_to(tip),(150 if shot.lead else 96)*size)
   if shot.lead:
    canvas.draw_line(tail,tip,Color(1,.62,.12,.35),9*size,true)
    canvas.draw_line(tail.lerp(tip,.3),tip,Color(1,.86,.35,.95),4*size,true)
    canvas.draw_line(tail.lerp(tip,.55),tip,Color.WHITE,2.2*size,true)
   elif f<.55: near.append_array([tail,tip])
   else: far.append_array([tail,tip])
 # Squad tracers share two draw calls however large the volley is.
 if near.size()>1:
  canvas.draw_multiline(near,Color(1,.58,.10,.42),7)
  canvas.draw_multiline(near,Color(1,.93,.62,1),2.9)
 if far.size()>1:
  canvas.draw_multiline(far,Color(1,.58,.10,.38),4.5)
  canvas.draw_multiline(far,Color(1,.96,.72,1),2.0)
 while stale>0 and not shots.is_empty() and b.time-shots[0].born>CASING:
  shots.pop_front()
  stale-=1

func bolt(canvas,tip:Vector2,dir:Vector2,size:float,tint:Color,glow:Callable):
 var tail:=tip-dir*34*size
 glow.call(canvas,tip-dir*10*size,Vector2.ONE*58*size,Color(tint,.75))
 canvas.draw_line(tail-dir*24*size,tip,Color(tint,.30),13*size,true)
 canvas.draw_line(tail,tip,Color(tint,.95),9*size,true)
 canvas.draw_circle(tip,4.6*size,tint,true,-1,true)
 canvas.draw_line(tail.lerp(tip,.35),tip,Color(1,.96,1),4.2*size,true)

func flash(canvas,shot:Shot,at:Vector2,age:float,tint:Color,glow:Callable):
 var fade:=1-age/FLASH
 var size:=(1.0 if shot.lead else .42)*(.7+.5*hashed(shot.id,5))
 glow.call(canvas,at,Vector2.ONE*122*size*(.5+.5*fade),Color(tint,.95*fade))
 var turn:=hashed(shot.id,6)*TAU
 var star:=PackedVector2Array()
 for k in 12:
  var reach:=(33.0 if k%4==0 else 19.0 if k%2==0 else 6.0)*size*(.55+.45*fade)
  star.append(at+Vector2.from_angle(turn+k*TAU/12)*reach)
 canvas.draw_colored_polygon(star,Color(tint.lerp(Color.WHITE,.55),fade))
 canvas.draw_circle(at,6.5*size,Color(1,1,1,fade),true,-1,true)

# Smoke and spent brass from the lead gun.
func trail_off(canvas,shot:Shot,at:Vector2,age:float,plasma:bool,glow:Callable):
 if age<SMOKE and shot.id%2==0:
  var t:=age/SMOKE
  var tint:=Color("b9a4e6") if plasma else Color("d9d4cc")
  glow.call(canvas,at+Vector2(8*sin(shot.id*2.1)*t,-46*t),Vector2.ONE*(16+52*t),Color(tint,.26*(1-t)))
 if plasma: return
 var t:=age/CASING
 var out:=Vector2(66+34*hashed(shot.id,7),-78-46*hashed(shot.id,8))
 var spot:=at+Vector2(4,34)+out*t+Vector2(0,250)*t*t
 var axis:=Vector2.from_angle(shot.id*1.7+age*22)*4.6
 canvas.draw_line(spot-axis,spot+axis,Color(.45,.28,.06,1-t*t),5,true)
 canvas.draw_line(spot-axis,spot+axis,Color(1,.80,.32,1-t*t),3,true)

func splash(canvas,shot:Shot,at:Vector2,t:float,tint:Color,plasma:bool,glow:Callable):
 var fade:=1-t
 var size:=(1.25 if shot.lead else .66)*clampf(at.y/420.0,.55,1.2)
 glow.call(canvas,at,Vector2.ONE*(64 if plasma else 46)*size,Color(tint,.9*fade))
 if plasma:
  canvas.draw_arc(at,(5+23*sqrt(t))*size,0,TAU,20,Color(tint,fade),3.2*fade*size+.5,true)
  for k in 5:
   var drop:=Vector2.from_angle(k*TAU/5+shot.id)*(8+25*t)*size+Vector2(0,34*t*t)*size
   canvas.draw_circle(at+drop,3.1*fade*size,tint.lerp(Color.WHITE,.45),true,-1,true)
  return
 canvas.draw_circle(at,7.5*size*maxf(0,1-t*2.2),Color.WHITE,true,-1,true)
 for k in (6 if shot.lead else 3):
  var dir:=Vector2.from_angle(k*2.4+shot.id*1.3)
  var spot:=at+dir*(6+30*sqrt(t))*size+Vector2(0,30*t*t)*size
  canvas.draw_line(spot-dir*9*fade*size,spot,Color(1,.86,.45,fade),2.2*size,true)
