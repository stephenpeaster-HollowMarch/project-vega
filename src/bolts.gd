extends Node2D

# The lightning of Nyx's black hole: from her cannon to the ball while it
# flies, and from the hole to the road and the raiders while it is open.
const Battle=preload("res://src/battle.gd")
const SPARK:=.045 # each shape lives this long
var from:=Vector2.ZERO
var ball:=Vector2.ZERO
var round:=0.0
var since:=-1.0
var full:=0.0 # how far her gun is charged
var land:=1.0
var ends:=1.0
var soft:Texture2D
var dice:=RandomNumberGenerator.new()

func _init():
 show_behind_parent=true
 var add:=CanvasItemMaterial.new()
 add.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
 material=add
 hide()

func show_at(b,muzzle:Vector2,at:Vector2,wide:float):
 visible=(b.well_open() or b.brewing()) and b.hero==Battle.Hero.NYX
 if not visible: return
 since=b.time-b.well_at if b.well_open() else -1.0
 full=(b.time-b.brew_at)/b.WELL_BREW if b.brewing() else 0.0
 land=b.WELL_LAND
 ends=b.WELL_BLAST
 from=muzzle
 ball=at
 round=wide
 queue_redraw()

# A jagged line that keeps its two ends. bow: how far it wanders.
func bolt(a:Vector2,z:Vector2,bow:float,thick:float,tint:Color,forks:=2):
 var many:=clampi(int(a.distance_to(z)/17),4,22)
 var side:=(z-a).orthogonal().normalized()
 var line:=PackedVector2Array()
 var drift:=0.0
 for i in many+1:
  var u:=i/float(many)
  drift=clampf(drift+dice.randf_range(-1,1)*.55,-1,1)
  line.append(a.lerp(z,u)+side*drift*bow*sin(u*PI))
 draw_polyline(line,Color(tint,.16*tint.a),thick*6,true)
 draw_polyline(line,Color(tint,.45*tint.a),thick*2.6,true)
 draw_polyline(line,Color(1,.94,1,tint.a),thick,true)
 for k in forks:
  var i:=dice.randi_range(1,many-1)
  var off:=(z-a).normalized().rotated(dice.randf_range(.5,1.2)*(1 if dice.randf()<.5 else -1))*dice.randf_range(18,52)
  bolt(line[i],line[i]+off,7,thick*.55,Color(tint,tint.a*.8),0)

func light(at:Vector2,wide:Vector2,tint:Color): draw_texture_rect(soft,Rect2(at-wide,wide*2),false,tint)

func _draw():
 dice.seed=hash(int(since/SPARK))
 var violet:=Color(.66,.34,1.0)
 if since<0:
  dice.seed=hash(int(full*44))
  # Light from all around runs into the muzzle, faster and denser every moment.
  light(ball,Vector2.ONE*(26+92*full*full),Color(.55,.22,1.0,.35+.55*full))
  for i in 26:
   var u:=fposmod(full*(3.0+2.5*full)+i*.6180,1.0)
   var way:=Vector2.from_angle(i*2.39996+full*2.2)
   var spot:Vector2=ball+way*(16+130*(1-u))*Vector2(1,.8)
   light(spot,Vector2.ONE*(3+9*u)*(.6+.7*full),Color(.80,.55,1.0,sin(u*PI)*(.35+.65*full)))
  for k in int(1+4*full):
   var way:=Vector2.from_angle(dice.randf()*TAU)
   bolt(ball+way*(24+64*full*dice.randf()),ball,9,1.0+1.3*full,Color(violet,.35+.6*full),1)
  light(ball,Vector2.ONE*(8+20*full),Color(1,.92,1,.5+.5*full))
  return
 if since<land:
  var fly:=since/land
  # The shot: her muzzle flares, the ball boils, and the line to it crackles.
  light(from,Vector2.ONE*(150*exp(-since*7)+20),Color(.8,.55,1.0,.95*exp(-since*4)))
  light(ball,Vector2.ONE*(66+54*fly),Color(.55,.22,1.0,.75))
  for i in 9:
   var u:=1-i*.05
   var back:=from.lerp(ball,maxf(0,u))
   light(back,Vector2.ONE*(30-2.6*i),Color(.62,.30,1.0,.42*(1-i/9.0)))
  for k in 3: bolt(from.lerp(ball,.0 if k==0 else dice.randf_range(.1,.5)),ball,16+12*k,2.6-.6*k,Color(violet,1-.25*k))
  # It licks the road beside its way.
  for k in 2: bolt(ball,ball+Vector2(dice.randf_range(-95,95),dice.randf_range(24,84)),12,1.6,Color(violet,.85),1)
  light(ball,Vector2.ONE*24,Color(1,.92,1,1))
 else:
  var strong:=smoothstep(land,land+.25,since)*(1-smoothstep(ends-.2,ends,since))
  # The moment it opens, it throws lightning everywhere.
  var burst:=exp(-(since-land)*5)
  for k in 3+int(9*burst):
   var a:=dice.randf()*TAU
   var start:=ball+Vector2(cos(a),sin(a))*round*.95
   var reach:=round*dice.randf_range(.5,1.15+1.6*burst)
   bolt(start,start+Vector2(cos(a+dice.randf_range(-.7,.7)),sin(a)*.72)*reach,15,2.1,Color(violet,strong*dice.randf_range(.5,1)))
