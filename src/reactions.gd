extends RefCounted

# All expiry times follow simulation time, including while paused or annotating.
const CYAN=Color("66dfff")
const AMBER=Color("ffbe62")
const RED=Color("ff6177")
const INK=Color("0a1527")
var left_until:=0.0
var right_until:=0.0
var loss_until:=0.0
var injury_until:=0.0
var left_gain:=0
var bonus_text:=""
var right_gain:=0
var lost:=0
var injured:=0

var full_until:=0.0
var last_rails:=0
var trailing_hp:=0.0
var last_time:=0.0

# A single shared falloff texture avoids full-viewport bloom on mobile.
static var halo:GradientTexture2D
func glow(canvas,point:Vector2,size:Vector2,tint:Color):
 if not halo:
  halo=GradientTexture2D.new()
  halo.width=64
  halo.height=64
  halo.fill=GradientTexture2D.FILL_RADIAL
  halo.fill_from=Vector2(.5,.5)
  halo.fill_to=Vector2(1,.5)
  halo.gradient=Gradient.new()
  halo.gradient.offsets=PackedFloat32Array([0,.25,.62,1])
  halo.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.62),Color(1,1,1,.15),Color(1,1,1,0)])
 canvas.draw_texture_rect(halo,Rect2(point-size*.5,size),false,tint)

func full_strength(time:float)->float:
 return clampf((full_until-time)/.85,0,1)

func tick(b):
 # Show recent boss damage as a trailing segment, independent of render FPS.
 if b.boss>0:
  if trailing_hp==0: trailing_hp=b.boss_max
  trailing_hp=lerpf(trailing_hp,b.boss,1-exp(-4*(b.time-last_time)))
 else: trailing_hp=0
 last_time=b.time
 if b.recruits<b.cap(): full_until=0
 elif b.gained>0 or b.rails>last_rails: full_until=b.time+.85
 last_rails=b.rails
 if b.opened:
  bonus_text=b.bonus
  right_gain=b.gained
  right_until=b.time+1.2
 elif b.gained:
  left_gain=(left_gain if b.time<left_until else 0)+b.gained
  left_until=b.time+.68
 if b.casualties:
  lost=(lost if b.time<loss_until else 0)+b.casualties
  loss_until=b.time+.85
 if b.wounds:
  injured=(injured if b.time<injury_until else 0)+b.wounds
  injury_until=b.time+.85

const Battle=preload("res://src/battle.gd")
const VIOLET=Color("d6acff")
var last_shot:=0
var hit_until:=[0.0,0.0,0.0]
var hit_color:=[CYAN,AMBER,AMBER]

func hit_strength(lane:int,time:float)->float:
 return clampf((hit_until[lane]-time)/.16,0,1)

func gate_hit(canvas,panel:Rect2,lane:int,time:float):
 var strength:=hit_strength(lane,time)
 if strength<=0: return
 var tint:Color=hit_color[lane]
 canvas.draw_rect(panel,Color(tint,.18*strength))
 canvas.draw_rect(panel.grow(5*(1-strength)),Color(tint,strength),false,3)
 var center:=Vector2(panel.get_center().x,panel.end.y)
 for i in [-2,-1,1,2]:
  var velocity:=Vector2(i*12,34-abs(i)*8)
  var spark:=center+velocity*(1-strength)
  canvas.draw_line(spark,spark+velocity*.32,Color(tint,strength),3)

# Retain hit positions beyond the brief tracer flash. Store logical
# coordinates so the moving camera can reproject a kill after queue removal.
const HIT_LIFE:=.26
const HIT_DELAY:=.04
const HIT_LIMIT:=18
var hits:=PackedVector4Array()
var hit_cursor:=0
var rays:=PackedVector2Array()

func remember_hits(b):
 if rays.is_empty(): rays.resize(10)
 # Sample a few distinct casualties even during a full-army Overdrive.
 # At 18 volleys/s the ring covers six volleys, including flight time.
 var count:=mini(b.impact_count,3)
 for i in count:
  var id:int=b.impact_ids[i]
  var hit:=Vector4(Battle.enemy_x(id,true),b.impact_y[i],b.time+HIT_DELAY,id%17)
  if hits.size()<HIT_LIMIT: hits.append(hit)
  else: hits[hit_cursor]=hit
  hit_cursor=(hit_cursor+1)%HIT_LIMIT

func draw_hits(canvas,scene,now:float,hero:int):
 var tint:=VIOLET if hero==Battle.Hero.NYX else AMBER
 for hit in hits:
  var t:float=(now-hit.z)/HIT_LIFE
  if t<0 or t>=1: continue
  var p:Vector2=scene.enemy_screen(hit.x,hit.y)
  if p.x< -48 or p.x>588: continue
  var scale_factor:=lerpf(.78,1.32,smoothstep(250,610,p.y))
  var fade:=1.-t
  var radius:=scale_factor*(6+25*(1.-fade*fade))
  var flash:=maxf(0,1.-t*2.6)
  if flash>0:
   glow(canvas,p,Vector2.ONE*scale_factor*72,Color(tint,flash*.85))
   canvas.draw_line(p-Vector2.RIGHT*radius,p+Vector2.RIGHT*radius,Color(Color.WHITE,flash),3)
   canvas.draw_circle(p,scale_factor*7*flash,Color("fff7cc",flash))
  # Stagger the directions by enemy identity. The same paused frame
  # produces the same sparks without random state or particle nodes.
  for i in 5:
   var ray:=Vector2.from_angle(hit.w*2.4+i*TAU/5)
   var tip:=p+ray*radius*(1.-.14*(i%3))+Vector2.DOWN*(t*t*29-t*14)*scale_factor
   var tail:=tip-ray*(3.+9.*fade)*scale_factor
   rays[i*2]=tail
   rays[i*2+1]=tip
  canvas.draw_multiline(rays,Color(INK,sqrt(fade)*.92),5*scale_factor)
  canvas.draw_multiline(rays,Color(tint,fade),2.6*scale_factor)

var shot_size:=.5
var origins:=PackedVector2Array()
var streaks:=PackedVector2Array()
var sparks:=PackedVector2Array()
var shot_color:=CYAN

# Record the muzzle positions once per shot. Steering, payouts and casualties
# during the flash must not bend the tracers or create extra shooters.
var gunfire:=preload("res://src/gunfire.gd").new()

func capture(b,x:float,formation):
 if last_shot==b.shot_number: return
 last_shot=b.shot_number
 if b.impact_count>0: remember_hits(b)
 if b.fired_lane!=1 or b.boss_damage>0:
  hit_until[b.fired_lane]=b.time+.16
  hit_color[b.fired_lane]=Color.WHITE if b.opened or b.gained else (AMBER if b.fired_lane!=0 else CYAN)
 shot_color=VIOLET if b.hero==Battle.Hero.NYX else (AMBER if b.boost>0 else CYAN)
 var count:=mini(b.firing_squad,Battle.MAX_TRACERS-1)
 shot_size=formation.size
 origins.resize(count+1)
 origins[0]=Vector2(x,685)
 # Sample one shooter from each band of the squad, cycling through its ranks.
 for i in count:
  var slot:=mini(floori((i+fmod(last_shot*.618,1.0))*b.firing_squad/count),formation.points.size()-1)
  origins[i+1]=formation.points[slot]+Vector2(0,-5)
 streaks.resize(origins.size()*2)
 sparks.resize(origins.size()*2)

func volley(canvas,b,scene):
 if scene:
  draw_hits(canvas,scene,b.time,b.hero)
  gunfire.paint(canvas,b,scene,glow)
  return
 if b.flash<=0 or origins.is_empty(): return
 var aim:=74+196*int(b.fired_lane)
 var age:float=Battle.FLASH_TIME-b.flash
 var lead:=clampf((age+.009)/.052,0,1)
 for i in origins.size():
  var end:=Vector2(aim+sin(i*17.2)*22,b.target)
  if b.impact_count>0:
   var id:int=b.impact_ids[i%b.impact_count%Battle.MAX_TRACERS]
   end.x=b.enemy_x(id,scene!=null)
   end.y=b.impact_y[i%b.impact_count%Battle.MAX_TRACERS]
  elif b.boss_damage>0: end.y=b.boss_visual_y()
  var origin:=origins[i]
  if scene:
   if b.impact_count>0: end=scene.enemy_screen(end.x,end.y)
   elif b.boss_damage>0:
    end=scene.boss_focus+Vector2(end.x-aim,0)
   elif b.fired_lane==1:
    end.y=scene.approach(end.y)
    end.x=scene.screen_x(end.x,end.y)
   else:
    var row:float=b.belt.last_hit.y if b.belt and b.belt.last_hit else scene.active_row
    end=scene.supply_target(b.fired_lane,row)+Vector2(sin(i*17.2)*14,0)
   if i==0:
    origin=scene.muzzle(origins[0].x,b.hero)
   else:
    # Only the nearest allies are drawn. Every tracer leaves a visible rifle.
    origin=scene.ally_muzzle(((i-1)*7+last_shot)%mini(b.firing_squad,scene.ALLIES_SHOWN))

  var dir:=origin.direction_to(end)
  var tip:=origin.lerp(end,lead)
  streaks[2*i]=tip-dir*minf(origin.distance_to(tip),(126 if scene else 52) if i else (160 if scene else 74))
  streaks[2*i+1]=tip
  sparks[2*i]=origin
  sparks[2*i+1]=origin+dir*(15 if i==0 else 8)
  if not scene and i==0 and b.impact_count and lead>.7:
   canvas.draw_arc(end,7+age*130,0,TAU,12,Color(AMBER,.8),2)
 # Keep the commander readable through volleys crossing the front rank.
 var hue:=AMBER if scene and b.hero==Battle.Hero.VEGA else shot_color
 if scene:
  canvas.draw_multiline(streaks,Color(hue,.16),6)
  canvas.draw_multiline(streaks,Color(hue,.36),3)
  if age<.055:
   var center:=sparks[0]
   var radius:=18*(1-age/.055)
   glow(canvas,center,Vector2.ONE*radius*6,Color(hue,.88))
   glow(canvas,center,Vector2(8,1)*radius,Color.WHITE)
   for j in 8:
    var ray:=Vector2.RIGHT.rotated(j*PI/4+age*8)
    canvas.draw_line(center,center+ray*radius*(1.45 if j%2 else .79),hue,3,true)
 canvas.draw_multiline(streaks,Color(hue,.42 if lead<.65 else .88),2)
 canvas.draw_line(streaks[0],streaks[1],Color.WHITE,3)
 if age<.04:
  canvas.draw_multiline(sparks,hue,4)
  canvas.draw_multiline(sparks,Color.WHITE,1)
  canvas.draw_circle(sparks[0],5,Color.WHITE)

func ability(canvas,b,x:float,scene):
 if b.boost<=0: return
 if b.hero==Battle.Hero.VEGA:
  if b.fierce: return # the whole screen shows it instead
  if scene: x=scene.actor_x(x,scene.row)
  var angle:float=b.time*4
  for side in [0,PI]:
   canvas.draw_arc(Vector2(x,710),36,angle+side,angle+side+2.2,18,AMBER,3)
 else:
  var progress:float=1-b.boost/Battle.REPULSE_TIME
  if scene and b.interrupted_strike>0 and b.boss>0:
   var fade:=1.0-progress
   for side in [-1,1]:
    var tip:Vector2=scene.cannon_screen(side)
    glow(canvas,tip,Vector2.ONE*(96+progress*54),Color(VIOLET,fade))
    canvas.draw_arc(tip,10+progress*39,0,TAU,24,Color(VIOLET,fade),3,true)
    for j in 8:
     var ray:=Vector2.from_angle(j*TAU/8+side*.18)
     var end:=tip+ray*(15+(54+j%3*9)*(1-fade*fade))
     canvas.draw_line(end-ray*14*fade,end,Color(Color.WHITE,fade),3,true)
  for i in 3:
   var y:=lerpf(684,117,progress)+i*21
   if scene: y=scene.approach(y)
   var width:float=scene.half_width(y) if scene else 130
   var center:float=scene.screen_x(270,y) if scene else 270
   var ridge:=PackedVector2Array([Vector2(center-width,y+17),Vector2(center,y-8),Vector2(center+width,y+17)])
   canvas.draw_polyline(ridge,Color(VIOLET,(1-.25*i)*(1-progress)),5)

func ready_hint(b)->String:
 if b.hero==Battle.Hero.VEGA: return "TAP OR SPACE   /   3× FIRE FOR 5 s"
 if b.boss<=0: return "TAP OR SPACE   /   PUSH BACK"
 var distance:float=b.push_distance()
 var gain:float=distance/b.boss_speed
 if distance>=Battle.PUSH_LIMIT:
  return "TAP OR SPACE   /   MAX DELAY %.1f s"%gain
 # A drone can cross while waiting for the boss to advance.
 if b.head<b.threats.size(): return "TAP OR SPACE   /   PUSH BACK"
 var wait:float=ceilf(10*(Battle.PUSH_LIMIT-distance)/b.boss_speed)/10
 return "DELAY %.1f s   /   MAX PUSH IN %.1f s"%[gain,wait]

func skill_bar(canvas,b,bar:Rect2,skill:String):
 var active:bool=b.boost>0
 var ready:bool=b.charge>=1
 var vega:bool=b.hero==Battle.Hero.VEGA
 var tint:=AMBER if vega else VIOLET
 var fill:float=b.boost/(Battle.OVERDRIVE_TIME if vega else Battle.REPULSE_TIME) if active else b.charge
 var cx:=bar.get_center().x
 canvas.draw_rect(bar,Color("22354d"))
 canvas.draw_rect(Rect2(bar.position,Vector2(bar.size.x*fill,bar.size.y)),tint.darkened(.62) if active or ready else Color("255771"))
 canvas.draw_rect(bar,tint if active or ready else Color("43809c"),false,3)
 var hint:="READY IN %d s"%maxi(1,ceili((1-b.charge)*Battle.CHARGE_TIME))
 if ready:
  hint=ready_hint(b)
  if not vega and b.boss>0:
   var fraction:float=b.push_distance()/Battle.PUSH_LIMIT
   var track:=Rect2(bar.position+Vector2(4,4),Vector2(bar.size.x-8,5))
   canvas.draw_rect(track,INK)
   canvas.draw_rect(Rect2(track.position,Vector2(track.size.x*fraction,5)),CYAN if fraction>=1 else VIOLET)
   if fraction>=1: skill="REPULSE   /   MAX"
  var glow:=.5+.35*sin(float(b.time)*5)
  canvas.draw_rect(bar.grow(4),Color(tint,glow),false,2)
 if active: hint="3× FIRE RATE   /   %.1f s"%(ceilf(b.boost*10)/10.0) if vega else "PUSHING ENEMIES BACK"
 canvas.label(cx,905,skill,23,tint if active or ready else Color.WHITE)
 canvas.label(cx,931,hint,17,Color.WHITE)

func badge(canvas,cx:int,y:float,caption:String,tint:Color):
 var rect:=Rect2(cx-73,y,146,40)
 canvas.draw_rect(rect,INK)
 canvas.draw_rect(Rect2(rect.position,Vector2(5,40)),tint)
 canvas.label(cx+2,y+27,caption,19,tint)

func paint(canvas,b):
 # On the 3D road, troop changes slam in as large numbers instead.
 if left_until>b.time and not canvas.in_3d():
  badge(canvas,90,203+12*(left_until-b.time),"+%d SQUAD"%left_gain,CYAN)
 if right_until>b.time and not (canvas.in_3d() and right_gain>0):
  var caption:="+%d SQUAD"%right_gain if right_gain else "NO SQUAD"
  badge(canvas,450,203+10*(right_until-b.time),bonus_text if bonus_text else caption,AMBER)
 if loss_until>b.time and not canvas.in_3d():
  badge(canvas,90,426,"−%d SQUAD"%lost,RED)
 if injury_until>b.time and not canvas.in_3d():
  badge(canvas,450,426,"−%d HP"%injured,RED)
  var alpha:=clampf((injury_until-b.time)*.75,0,.55)
  canvas.draw_rect(Rect2(2,95,536,762),Color(RED,alpha),false,6)
  canvas.draw_rect(Rect2(0,95,540,764),Color(RED,alpha*.25))
