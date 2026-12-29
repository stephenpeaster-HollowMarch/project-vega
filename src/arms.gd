extends RefCounted

# How the weapon cores look: the turning capsule on the road, the jet of fire,
# the lightning that jumps through the crowd, the rockets and their blasts.
# Red stays reserved for what hurts her, so nothing here is red.
const SHEET:=preload("res://assets/arcade/cores.png")
const JET:=preload("res://assets/arcade/flame.png")
const TINTS:=[Color("ffa42e"),Color("4fe6ff"),Color("5dff9a")]
var dice:=RandomNumberGenerator.new()

func capsule(canvas,at:Vector2,size:float,kind:int,turn:float,alpha:=1.0):
 var frame:=int(fposmod(turn,1.0)*16)%16
 canvas.draw_texture_rect_region(SHEET,Rect2(at-Vector2.ONE*size*.5,Vector2.ONE*size),Rect2(frame*128,kind*128,128,128),Color(1,1,1,alpha))

func ring(canvas,at:Vector2,wide:float,tint:Color,thick:float,part:=1.0):
 canvas.draw_set_transform(at,0,Vector2(1,.30))
 canvas.draw_arc(Vector2.ZERO,wide,-PI*.5,-PI*.5+TAU*part,48,Color(tint,tint.a*.35),thick*3,true)
 canvas.draw_arc(Vector2.ZERO,wide,-PI*.5,-PI*.5+TAU*part,48,tint,thick,true)
 canvas.draw_set_transform(Vector2.ZERO)

# On the road and in the air: everything that lies behind her.
func draw(canvas,b,scene,x:float,boom:Texture2D):
 var c=b.cores
 var now:float=b.time
 if c.lying: road(canvas,b,scene,c,now)
 var since:float=now-c.armed_at
 if c.armed_at<=0: return
 var feet:Vector2=scene.on_glass(scene.actor_world(x,scene.row))
 var tint:Color=TINTS[c.arm if c.arm>=0 else c.kind]
 if since<.45:
  # It bursts open in her hands.
  var t:=since/.45
  var chest:Vector2=scene.on_glass(scene.actor_world(x,scene.row)+Vector3.UP*2.9)
  canvas.reactions.glow(canvas,chest,Vector2.ONE*(140+260*t),Color(tint,(1-t)*.9))
  canvas.draw_arc(chest,30+170*t,0,TAU,48,Color(tint.lerp(Color.WHITE,.5),1-t),9*(1-t)+1,true)
 if c.arm<0: return
 # The ring around her feet shows how much is left.
 var left:float=c.left(now)
 if left>.22 or fposmod(now*5,1)<.6: ring(canvas,feet,44,Color(tint,.95),3.2,left)
 var muzzle:Vector2=scene.muzzle(x,b.hero)
 match c.arm:
  c.FIRE: fire(canvas,b,scene,c,muzzle,now,since)
  c.BOLT: lightning(canvas,b,scene,c,muzzle,now)
  c.ROCKETS: rockets(canvas,b,scene,c,muzzle,now,boom)

func road(canvas,b,scene,c,now:float):
 var age:float=now-c.dropped_at
 var tint:Color=TINTS[c.kind]
 var ground:Vector2=scene.on_glass(scene.actor_world(c.at.x,c.at.y))
 if age<c.FLY:
  # Thrown out of the falling robot, over the heads of the crowd.
  var t:float=age/c.FLY
  var start:Vector2=scene.enemy_screen(c.from.x,c.from.y)
  var at:Vector2=start.lerp(ground-Vector2(0,44),t*t*.55+t*.45)-Vector2(0,210*4*t*(1-t)*.6)
  for i in 7:
   var u:float=maxf(0,t-i*.03)
   var back:Vector2=start.lerp(ground-Vector2(0,44),u*u*.55+u*.45)-Vector2(0,210*4*u*(1-u)*.6)
   canvas.reactions.glow(canvas,back,Vector2.ONE*(58-6*i)*(.5+.5*u),Color(tint,.55*(1-i/7.0)))
  capsule(canvas,at,lerpf(26,86,t),c.kind,age*2.2)
  ring(canvas,ground,46*t,Color(tint,.7*t),2.4)
  return
 var rest:float=age-c.FLY
 var ends:float=clampf((c.LIE-rest)/2.2,0,1)
 # It blinks before it goes.
 var shown:float=1.0 if ends>=1 else .35+.65*float(fposmod(now*(5+5*(1-ends)),1)<.6)
 var land:float=maxf(0,1-rest/.3)
 canvas.draw_set_transform(ground,0,Vector2(1,.3))
 canvas.draw_circle(Vector2.ZERO,27,Color(.03,.03,.09,.38*shown),true,-1,true)
 canvas.draw_set_transform(Vector2.ZERO)
 canvas.reactions.glow(canvas,ground,Vector2(190,74),Color(tint,(.42+.10*sin(now*5)+.5*land)*shown))
 ring(canvas,ground,46+3*sin(now*4)+60*land,Color(tint,shown),2.8+3*land)
 var hover:Vector2=ground-Vector2(0,48+4*sin(now*2.6))
 canvas.reactions.glow(canvas,hover,Vector2.ONE*150,Color(tint,.50*shown))
 capsule(canvas,hover,86,c.kind,now*.42,shown)
 for i in 6:
  var t:=fposmod(now*.7+i*.37,1.0)
  var spot:Vector2=ground+Vector2(sin(i*2.4+now)*38,-96*t)
  canvas.draw_circle(spot,2.3*(1-t),Color(tint.lerp(Color.WHITE,.4),(1-t)*shown),true,-1,true)

func goal(b,scene,c,back:float)->Vector2:
 if b.boss>0: return scene.boss_focus
 var front:float=b.threats[b.head] if b.head<b.threats.size() else 380.0
 return scene.enemy_screen(b.beam_x(),clampf(front-back,260,600))

func fire(canvas,b,scene,c,muzzle:Vector2,now:float,since:float):
 var to:=goal(b,scene,c,150)
 var way:Vector2=to-muzzle
 var far:float=maxf(way.length(),150)*1.12*smoothstep(0,.25,since)*(.96+.04*sin(now*31))
 var fade:float=smoothstep(0,.35,c.HOLD-since)
 var frame:=int(now*22)%12
 canvas.reactions.glow(canvas,muzzle,Vector2.ONE*150,Color(1,.72,.25,.7*fade))
 canvas.reactions.glow(canvas,muzzle.lerp(to,.8),Vector2(far*1.5,far*1.0),Color(1,.45,.10,.42*fade))
 canvas.draw_set_transform(muzzle,way.angle()+PI*.5,Vector2.ONE)
 canvas.draw_texture_rect_region(JET,Rect2(-far*.56,-far,far*1.12,far*1.02),Rect2(frame%4*256,frame/4*256,256,256),Color(1,1,1,fade))
 canvas.draw_set_transform(Vector2.ZERO)
 # Raiders it caught burn a moment longer.
 var age:float=now-c.hit_at
 if age<.2 and b.boss<=0:
  for i in mini(9,c.hits.size()):
   var at:Vector2=scene.enemy_screen(c.hits[i].x,c.hits[i].y)
   var size:=lerpf(26,74,smoothstep(250,610,at.y))*(1.1-age*2)
   canvas.draw_texture_rect_region(JET,Rect2(at-Vector2(size*.5,size*.85),Vector2(size,size)),Rect2((frame+i*5)%4*256,(frame+i*5)%12/4*256,256,256),Color(1,1,1,.9))

# A jagged line that keeps its two ends.
func bolt(canvas,a:Vector2,z:Vector2,bow:float,thick:float,alpha:float,forks:=1):
 var many:=clampi(int(a.distance_to(z)/15),3,16)
 var side:=(z-a).orthogonal().normalized()
 var line:=PackedVector2Array()
 var drift:=0.0
 for i in many+1:
  var u:=i/float(many)
  drift=clampf(drift+dice.randf_range(-1,1)*.7,-1,1)
  line.append(a.lerp(z,u)+side*drift*bow*sin(u*PI))
 canvas.draw_polyline(line,Color(.16,.62,1.0,.22*alpha),thick*5.5,true)
 canvas.draw_polyline(line,Color(.35,.90,1.0,.75*alpha),thick*2.3,true)
 canvas.draw_polyline(line,Color(1,1,1,alpha),thick,true)
 for k in forks:
  var i:=dice.randi_range(1,many-1)
  var off:=(z-a).normalized().rotated(dice.randf_range(.5,1.2)*(1 if dice.randf()<.5 else -1))*dice.randf_range(16,46)
  bolt(canvas,line[i],line[i]+off,6,thick*.5,alpha*.8,0)

func lightning(canvas,b,scene,c,muzzle:Vector2,now:float):
 dice.seed=hash(int(now/.045))
 canvas.reactions.glow(canvas,muzzle,Vector2.ONE*(90+30*dice.randf()),Color(.35,.85,1,.75))
 # Between two strikes the muzzle only crackles.
 for k in 2: bolt(canvas,muzzle,muzzle+Vector2.from_angle(dice.randf()*TAU)*dice.randf_range(16,34),5,1.2,.8,0)
 var age:float=now-c.hit_at
 if age>.30: return
 var strong:float=1-smoothstep(.12,.30,age)
 var spots:=[]
 if b.boss>0: spots=[scene.boss_focus,scene.boss_focus+Vector2(dice.randf_range(-70,70),dice.randf_range(-60,60)),scene.boss_focus+Vector2(dice.randf_range(-90,90),dice.randf_range(-40,90))]
 else:
  var step:int=maxi(1,ceili(c.hits.size()/10.0))
  for i in range(0,c.hits.size(),step): spots.append(scene.enemy_screen(c.hits[i].x,c.hits[i].y))
 if spots.is_empty(): return
 canvas.reactions.glow(canvas,spots[0],Vector2.ONE*230,Color(.3,.8,1,.55*strong))
 bolt(canvas,muzzle,spots[0],20,4.2,strong,2)
 bolt(canvas,muzzle,spots[0],30,1.8,strong*.8,1)
 for i in spots.size():
  var near:float=smoothstep(250,610,spots[i].y)
  if i+1<spots.size(): bolt(canvas,spots[i],spots[i+1],14,lerpf(1.6,3.2,near),strong,1)
  canvas.reactions.glow(canvas,spots[i],Vector2.ONE*lerpf(44,110,near),Color(.75,.97,1,.9*strong))

func rockets(canvas,b,scene,c,muzzle:Vector2,now:float,boom:Texture2D):
 for rocket in c.flying:
  if now<rocket[0]: continue
  var to:Vector2=scene.boss_focus+Vector2((rocket[2]-270)*1.5,0) if b.boss>0 else scene.enemy_screen(rocket[2],rocket[3])
  var lean:float=(rocket[2]-270)/60.0
  var bend:Vector2=muzzle.lerp(to,.45)+Vector2(lean*95,-40)
  var t:float=(now-rocket[0])/(rocket[1]-rocket[0])
  var near:=smoothstep(250,610,to.y)
  # Smoke hangs along its way for a moment.
  for i in 8:
   var u:=i/8.0
   if u>t: break
   var old:float=(t-u)*(rocket[1]-rocket[0])
   var fade:float=1-old/.75
   if fade<=0: continue
   var size:float=(13+34*old)*lerpf(1.1,.55,u)
   canvas.draw_texture_rect_region(SHEET,Rect2(curve(muzzle,bend,to,u)-Vector2.ONE*size*.5-Vector2(0,old*16),Vector2.ONE*size),Rect2(128,384,128,128),Color(1,1,1,.75*fade))
  if t<1:
   var at:=curve(muzzle,bend,to,t)
   var ahead:=curve(muzzle,bend,to,minf(1,t+.04))
   var size:=lerpf(96,46+34*near,t)
   canvas.reactions.glow(canvas,at,Vector2.ONE*size*1.3,Color(1,.75,.30,.75))
   canvas.draw_set_transform(at,(ahead-at).angle()+PI*.5,Vector2.ONE)
   canvas.draw_texture_rect_region(SHEET,Rect2(-size*.5,-size*.5,size,size),Rect2(0,384,128,128))
   canvas.draw_set_transform(Vector2.ZERO)
   continue
  var age:float=now-rocket[1]
  if age>.62: continue
  var wide:=lerpf(74,190,near) if b.boss<=0 else 120.0
  var frame:=mini(17,int(4+age/.62*13))
  if age<.14: canvas.reactions.glow(canvas,to,Vector2.ONE*wide*2.0,Color(1,.9,.6,1-age/.14))
  canvas.draw_texture_rect_region(boom,Rect2(to-Vector2(wide*.5,wide*.80),Vector2(wide,wide)),Rect2(frame%5*384,frame/5*384,384,384),Color(1,1,1,1-smoothstep(.45,.62,age)))

func curve(a:Vector2,m:Vector2,z:Vector2,t:float)->Vector2: return a.lerp(m,t).lerp(m.lerp(z,t),t)
