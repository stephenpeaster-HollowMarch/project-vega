extends Node2D

# The button of her great power. It is always there: dark at first, its glass
# fills with filmed energy as she earns it. Full, it can hardly hold what is in
# it: it trembles, a pulse runs through it, the energy surges. While the power
# runs it drains again.
const Tall:=preload("res://src/tall.gd")
const BOX:=Rect2(263,862,274,88) # exactly where the box was
# One panel that stands still, and behind its glass a film of 48 pictures.
# See tools/art/film/unleash.
const PANEL:=Rect2(44,44,600,205) # the button itself inside its picture
const SHEET:=Vector2(688,293)
const GLASS:=Rect2(95,57,530,177) # where the film lies on that picture
const PICTURES:=48
const RATE:=14.0
const WIDE:=238.0 # on the screen
const SPILL:=120.0 # how far its light reaches, in the picture
# How it calls for her finger when it is full (queue 90): 0 as it was, 1 drawn
# lightning bites out of the glass, 2 it burns, 3 the casing bursts open. With
# 1 to 3 it is gray while it fills and grows when it is ready.
static var look:=0
const GROWN:=1.14
var back:=Node2D.new()
var front:=Node2D.new()
var arcs:Texture2D
var flames:Texture2D
var burst:Texture2D
var paint:=ShaderMaterial.new()
var fuel:=ShaderMaterial.new()
const PAINT:="""shader_type canvas_item;
uniform float gray=0.0;
uniform float violet=0.0;
void fragment(){
 vec4 c=texture(TEXTURE,UV)*COLOR;
 float l=dot(c.rgb,vec3(.34,.48,.18));
 c.rgb=mix(c.rgb,vec3(l)*vec3(.92,.96,1.04),gray);
 c.rgb=mix(c.rgb,vec3(c.g*.80,c.b*.9,c.r),violet);
 COLOR=c;
}"""

func _init():
 var code:=Shader.new()
 code.code=PAINT
 paint.shader=code
 fuel.shader=code
 back.show_behind_parent=true
 for one:Node2D in [back,front]:
  one.material=fuel
  add_child(one)
 var wet:=Shader.new()
 wet.code=FLUID
 pour.shader=wet
 fluid.material=pour
 add_child(fluid)
 fluid.draw.connect(liquid)
 back.draw.connect(behind)
 front.draw.connect(before)

# The liquid behind the glass (queue 92). It has weight: it runs on when she
# stops, washes back, throws drops, and comes to rest.
var fluid:=Node2D.new()
var pour:=ShaderMaterial.new()
var letters:Texture2D
var lean:=0.0
var lean_speed:=0.0
var stir:=0.0
var her_x:=270.0
var her_speed:=0.0
const FLUID:="""shader_type canvas_item;
uniform sampler2D letters:filter_linear;
uniform vec2 cell=vec2(0.0);
uniform vec2 share=vec2(.3333,.0625);
uniform float level=0.0;
uniform float lean=0.0;
uniform float stir=0.0;
uniform float clock=0.0;
uniform float violet=0.0;
uniform float alive=0.0;
const float WIDE=2.994;
float front(float y,float t){
 float s=.075+stir*.17;
 return lean*(y-.5)+(y*y-.35)*.20+s*(sin(y*5.2+t*5.1)+.55*sin(y*10.7-t*7.3)+.3*sin(y*17.0+t*11.0));
}
void fragment(){
 vec4 film=texture(TEXTURE,(cell+clamp(UV,vec2(.004,.01),vec2(.996,.99)))*share);
 vec4 shape=texture(letters,UV);
 float word=shape.r;
 vec2 p=vec2(UV.x*WIDE,UV.y);
 // Empty glass: gray, the word sleeps in it.
 float l=dot(film.rgb,vec3(.34,.48,.18));
 vec3 dry=vec3(.085,.095,.115)+vec3(.10,.11,.13)*step(.22,l)+word*vec3(.30,.32,.36);
 dry+=vec3(.05)*step(abs(p.x-p.y*-.45-.95),.10);
 float edge=.02+level*2.98;
 float d=edge+front(p.y,clock)-p.x;
 // Drops fly ahead of the wave and melt together with it.
 for(int i=0;i<4;i++){
  float k=float(i);
  float life=fract(clock*(.55+.13*k)+k*.37);
  float turn=floor(clock*(.55+.13*k)+k*.37);
  float h=fract(sin(turn*12.9+k*78.2)*43758.5);
  vec2 at=vec2(edge+.02+life*(.22+.34*h)*(.55+stir*1.6),.62-life*(1.5+h)*.75+life*life*1.9*.75+(h-.5)*.3);
  float r=(.075-.05*life)*(.75+stir);
  float drop=r-length(p-at);
  float m=.09;
  float u=clamp(.5+.5*(drop-d)/m,0.0,1.0);
  d=mix(d,drop,u)+m*u*(1.0-u);
 }
 float px=fwidth(p.y)*1.2;
 float wet=smoothstep(-px,px,d);
 // Flat steps: ink, cream crest, gold, deep amber that drifts in the body.
 float swirl=sin(p.x*3.1-clock*1.9+sin(p.y*6.0+clock*1.3)*.9)+.6*sin(p.x*5.7+p.y*4.0+clock*2.3);
 vec3 body=mix(vec3(.96,.55,.08),vec3(1.0,.76,.20),smoothstep(-.03,.03,swirl-.25+(.5-p.y)*1.1));
 body=mix(body,vec3(.78,.38,.05),smoothstep(-.03,.03,p.y-.80+.05*sin(p.x*6.0-clock*3.0)));
 body=mix(body,vec3(1.0,.86,.42),smoothstep(-.02,.02,.17+.04*sin(p.x*5.0+clock*2.6)-p.y)*.85);
 for(int i=0;i<9;i++){
  float k=float(i);
  float rise=fract(clock*(.16+.05*fract(k*.71))+k*.391);
  vec2 at=vec2(fract(k*.6180)*WIDE+.05*sin(clock*2.0+k),1.05-rise*1.1);
  float r=.020+.022*fract(k*.37);
  float ring=abs(length(p-at)-r);
  body=mix(body,vec3(1.0,.92,.66),smoothstep(px*1.2,0.0,ring-.006));
 }
 body=mix(body,vec3(1.0,.95,.74),1.0-smoothstep(.075-px,.075+px,d));
 body=mix(body,vec3(.20,.09,.02),1.0-smoothstep(.018-px*.5,.018+px*.5,d));
 vec3 lit=mix(body,vec3(.16,.07,.02),smoothstep(.10,.5,texture(letters,UV+vec2(-.006,-.02)).r)*.75);
 lit=mix(lit,vec3(1.0,.97,.86),smoothstep(.35,.65,word));
 lit*=mix(.95,1.06,alive);
 vec3 c=mix(dry,lit,wet);
 c=mix(c,vec3(c.g*.80,c.b*.9+.1*c.r,c.r),violet*wet);
 COLOR=vec4(mix(vec3(l)*vec3(.92,.96,1.04)*mix(.8,1.0,alive),c,shape.g),film.a);
}"""

func slosh(b,past:float):
 if past<=0 or past>.25:
  lean=0
  lean_speed=0
  return
 # She runs, the liquid stays behind. She stops, it runs on.
 var speed:=clampf((b.stand()-her_x)/past,-900,900)
 her_x=b.stand()
 var push:=(speed-her_speed)*.0022
 her_speed=speed
 lean_speed+=push*4.0
 for i in 4:
  var h:=past*.25
  lean_speed+=(-46.0*lean-2.3*lean_speed)*h
  lean+=lean_speed*h
 lean=clampf(lean,-.75,.75)
 stir=lerpf(stir,clampf(absf(lean)*.9+absf(lean_speed)*.10,.12,1),1-exp(-past*(14 if absf(lean_speed)*.1>stir else 1.6)))

func liquid():
 if look==0 or lit: return
 var at:=now*RATE*.7
 var n:=posmod(int(at),PICTURES)
 pour.set_shader_parameter("cell",Vector2(n%3,n/3))
 pour.set_shader_parameter("share",GLASS.size/film.get_size())
 pour.set_shader_parameter("level",full)
 pour.set_shader_parameter("lean",lean)
 pour.set_shader_parameter("stir",stir)
 pour.set_shader_parameter("clock",now)
 pour.set_shader_parameter("violet",float(hero==1))
 pour.set_shader_parameter("alive",float(working))
 pour.set_shader_parameter("letters",letters)
 fluid.draw_texture_rect(film,Rect2(corner_now+GLASS.position*size_now,GLASS.size*size_now),false)

var hero:=-1
var button:Texture2D
var film:Texture2D
var light:Texture2D
var ready_at:=-10.0
var used_at:=-10.0
var lit:=false
var now:=0.0

func box()->Rect2: return Rect2(BOX.position+Vector2(0,Tall.lift()),BOX.size)

# How full it is: it fills while she earns it, and empties while it runs.
static func level(b)->float:
 if b.boost>0: return b.boost/b.OVERDRIVE_TIME
 if b.brewing(): return 1.0
 if b.well_open(): return 1-.75*clampf((b.time-b.well_at)/b.WELL_BLAST,0,1)
 if b.hero==1 and b.weak(): return .25*(1-(b.time-b.blast_at)/b.WEAK_TIME)
 return b.charge

var full:=0.0
var working:=false
func sync(b,who:int,on:bool):
 var past:float=b.time-now
 now=b.time
 if ready_at>now or used_at>now:
  ready_at=-10.0
  used_at=-10.0
  lit=false
 if who!=hero:
  hero=who
  var name:String=["vega","nyx"][who]
  button=load("res://assets/ui/%s_unleash.png"%name)
  film=load("res://assets/ui/%s_unleash_glass.png"%name)
  light=load("res://assets/ui/%s_unleash_light.png"%name)
 var charged:bool=b.charge>=1
 if charged and not lit: ready_at=now
 elif lit and not charged: used_at=now
 lit=charged
 working=b.boost>0 or b.brewing() or b.well_open() or b.hero==1 and b.weak()
 # What she gains arrives as a quick surge, not as a jump.
 var aim:=level(b)
 full=aim if past<0 or past>.5 or working else lerpf(full,aim,1-exp(-past*9))
 visible=on
 if look>0:
  material=paint
  letters=load("res://assets/ui/%s_unleash_word.png"%["vega","nyx"][who])
  slosh(b,past)
  if arcs==null:
   arcs=load("res://assets/ui/unleash_arcs.png")
   flames=load("res://assets/ui/unleash_flames.png")
   burst=load("res://assets/ui/unleash_burst.png")
  var awake:=1.0 if lit or working else 0.0
  paint.set_shader_parameter("gray",.94*(1-awake))
  fuel.set_shader_parameter("violet",float(hero==1))
 if visible:
  queue_redraw()
  back.queue_redraw()
  fluid.queue_redraw()
  front.queue_redraw()

# Where the button is, how big, and how far it has woken up.
var corner_now:=Vector2.ZERO
var size_now:=1.0
func woken()->float: return smoothstep(0,.10,now-ready_at) if lit else 0.0

func behind():
 if look!=2 or not lit: return
 # The flames shoot up when it catches fire, then they keep licking.
 var age:=now-ready_at
 var rise:=1.0+.55*exp(-age*5.0)*sin(minf(age*9,PI)) if age<1 else 1.0
 rise*=(.55+.45*smoothstep(0,.16,age))*(1+.10*beat(age))
 var n:=posmod(int(now*12),16)
 var unit:=600.0/462.0*.955 # the panel is 462 wide in the film, its edge hides the foot
 var foot:=PANEL.end.y+2
 var wide:=560*unit
 # Only down to a row that the button hides, so stretching never shows.
 var tall:=372*unit*rise
 var left:=PANEL.position.x-(179.4-140)*unit+13
 var bottom:=PANEL.position.y+(432-294.5)*unit+17
 back.draw_texture_rect_region(flames,Rect2(corner_now+Vector2(left,minf(bottom,foot)-tall)*size_now,Vector2(wide,tall)*size_now),Rect2(n%4*560,n/4*400,560,372))

# Its heart: two quick knocks, then a pause.
static func beat(age:float)->float:
 var t:=fposmod(age,.95)
 return sin(PI*clampf(t/.16,0,1))+.7*sin(PI*clampf((t-.22)/.16,0,1))

# The rim of the button in its own picture, from the lower left all around, and
# which way is out.
const RIM:=[[Vector2(80,190),Vector2(150,62)],[Vector2(165,46),Vector2(330,46)],[Vector2(320,46),Vector2(480,46)],[Vector2(470,46),Vector2(630,46)],[Vector2(642,60),Vector2(642,190)],[Vector2(590,247),Vector2(430,247)],[Vector2(440,247),Vector2(270,247)],[Vector2(260,247),Vector2(90,247)]]
const STAGES:=[.05,.17,.29,.37]
func before():
 if look!=1 or not lit: return
 var age:=now-ready_at
 for slot in 6:
  # Each arc lives a third of a second and then bites somewhere else.
  var clock:=age*1.15+slot*.237
  var turn:=int(floorf(clock/.46))
  var t:=fposmod(clock,.46)
  if t>=STAGES[3]: continue
  var stage:=0
  while t>=STAGES[stage]: stage+=1
  var luck:=absi(hash([turn,slot,7]))
  var first:=age<.5
  if slot>=4 and not first and turn%2==0: continue
  var side:Array=RIM[(luck+slot)%5 if slot!=1 else 5+luck%3]
  var a:Vector2=corner_now+side[0]*size_now
  var z:Vector2=corner_now+side[1]*size_now
  var along:=(z-a)
  var span:=along.length()*(1.0+.35*float(first))
  var grow:=span/160.0
  var high:=grow*(.70+.34*float(luck/16%8)/8.0)*(1.35 if first else 1.0)
  front.draw_set_transform(a+along*.5,along.angle(),Vector2(-1 if luck/7%2==0 else 1,1))
  front.draw_texture_rect_region(arcs,Rect2(Vector2(-128*grow,-206*high),Vector2(256*grow,256*high)),Rect2(stage*256,luck/3%4*256,256,256))
 front.draw_set_transform(Vector2.ZERO)

func _draw(): draw_button(now-ready_at,now-used_at)

const JOLT_EVERY:=1.9
const JOLT:=.42

# The filmed glass, from its left end up to `part`, with a slanted front edge.
func glass(corner:Vector2,size:float,at:float,part:float,tint:Color):
 if part<=.004 or tint.a<=.01: return
 var n:=posmod(int(floorf(at)),PICTURES)
 var cell:=Vector2(n%3,n/3)*GLASS.size
 var lean:=GLASS.size.y*.46 # as slanted as the panel itself
 var right:=lerpf(-lean*.2,GLASS.size.x+lean,part)
 var points:=PackedVector2Array()
 var spots:=PackedVector2Array()
 for p in [Vector2(1,1),Vector2(minf(right,GLASS.size.x-1),1),Vector2(minf(right,GLASS.size.x-1),clampf((right-GLASS.size.x)/lean,0,1)*GLASS.size.y),Vector2(clampf(right-lean,1,GLASS.size.x-1),GLASS.size.y-1),Vector2(1,GLASS.size.y-1)]:
  var q:=Vector2(maxf(1,p.x),clampf(p.y,1,GLASS.size.y-1))
  if right<lean and p==Vector2(1,GLASS.size.y-1): q.y=clampf(right/lean,0,1)*GLASS.size.y
  if right<lean and q.x<=1 and q.y>=GLASS.size.y-1: q.y=clampf(right/lean,0,1)*GLASS.size.y
  points.append(corner+(GLASS.position+q)*size)
  spots.append((cell+q)/film.get_size())
 if absf(area(points))<1.0: return
 draw_polygon(points,PackedColorArray([tint]),spots,film)

static func area(points:PackedVector2Array)->float:
 var sum:=0.0
 for i in points.size(): sum+=points[i].cross(points[(i+1)%points.size()])
 return sum*.5

func draw_button(age:float,since:float):
 var pop:=1.0
 var jolt:=0.0
 var into:=fposmod(age,JOLT_EVERY)
 var place:=box()
 var middle:=Vector2(place.end.x-6-WIDE*.5,place.get_center().y)
 var pressed:=maxf(0,1-since/.35) if not lit else 0.0
 if lit:
  # Full: it swells up once, then its heart beats and it can hardly hold still.
  var t:=clampf(age/.42,0,1)
  pop=1+.16*exp(-6*t)*cos(t*13) if t<1 else 1.0
  var pulse:=fposmod(age+.55,JOLT_EVERY)
  for start in [0.0,.24]: pop*=1+.045*sin(PI*clampf((pulse-start)/.22,0,1))
  if into<JOLT and age>.5: jolt=pow(1-into/JOLT,2)
  middle+=Vector2(sin(now*71)+sin(now*47),cos(now*83)+cos(now*53))*(.35+1.5*jolt)
 else: pop=1-.07*sin(PI*clampf(since/.18,0,1))
 var grown:=0.0
 if look>0 and lit:
  # It jumps up to its new size, overshoots, and then its heart beats.
  grown=1-exp(-7*age)*cos(age*15)
  pop=lerpf(1.0,GROWN,grown)*(1+.035*beat(age))
  middle=Vector2(place.end.x-6-WIDE*.5*lerpf(1,GROWN,grown),place.get_center().y-7*grown)
 var size:=WIDE/PANEL.size.x*pop
 var corner:=middle-PANEL.get_center()*size
 corner_now=corner
 size_now=size
 if look==3 and lit and age>.12:
  casing(middle,age,size)
  return
 # Its light falls on the road and on her panel beside it, more the fuller it is.
 var glow:=(.62+.12*sin(now*6.5)+.38*jolt if lit else (.50+.10*sin(now*9) if working else .26*full*full))+.5*pressed
 draw_texture_rect(light,Rect2(corner-Vector2.ONE*SPILL*size,(SHEET+Vector2.ONE*SPILL*2)*size),false,Color(1,1,1,minf(1,glow)))
 # The empty button sleeps in the dark behind its glass.
 var awake:=1.0 if lit or working else .0
 draw_texture_rect(button,Rect2(corner,SHEET*size),false,Color(.62,.70,.92).lerp(Color.WHITE,awake))
 var at:=now*(RATE if lit or working else RATE*.7)
 if look>0 and not lit: return
 if not (lit or working): glass(corner,size,at,1.0,Color(.20,.23,.36))
 elif working: glass(corner,size,at,1.0,Color(.30,.30,.40))
 # What she has earned burns in it. One picture runs softly into the next.
 var part:=1.0 if lit else full
 for k in 2: glass(corner,size,at+k,part,Color(1,1,1,1.0 if k==0 else smoothstep(0,1,fposmod(at,1))))
 # The jump, and the press, flare up out of the film itself.
 var flare:=maxf(.55*jolt,pressed)
 if look>0 and lit: flare=maxf(.42*clampf(beat(age),0,1),exp(-age*5))
 if flare>.02: glass(corner,size,at,1.0,Color(3,3,3,flare*.7))

# The casing could not hold it: plates hang in the light that pours out.
func casing(middle:Vector2,age:float,size:float):
 var into:=age-.12
 var open:=1+.22*exp(-into*9)*cos(into*17)
 var wide:=600*size*1.09*open
 var tall:=wide*336/640
 var at:=middle+Vector2(-9,-13)
 at.x=minf(at.x,540-wide*.475)
 var glow:=.75+.25*clampf(beat(age),0,1)
 draw_texture_rect(light,Rect2(at-Vector2(wide,tall*1.35)*.62,Vector2(wide,tall*1.35)*1.24),false,Color(1,1,1,glow))
 var n:=posmod(int(now*12),16)
 var flash:=1+1.2*exp(-into*6)+.22*clampf(beat(age),0,1)
 draw_texture_rect_region(burst,Rect2(at-Vector2(wide,tall)*.5,Vector2(wide,tall)),Rect2(n%4*640,n/4*336,640,336),Color(flash,flash,flash))
