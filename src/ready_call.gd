extends Node2D

# The button of her great power (queue 90, 92, 95; Stephen, December 30). It is
# always there: gray glass that a golden liquid fills from the left as she earns
# it. Full, it jumps up, grows, its heart beats, and drawn lightning breaks out of
# the glass and bites into its rim. While the power runs it drains again.
const Tall:=preload("res://src/tall.gd")
const BOX:=Rect2(263,862,274,88) # exactly where the box was
# Behind the glass a film of 48 pictures. See tools/art/film/unleash. What shows
# of it, and where its letters are, is in the _word picture: tools/art/unleash_sheet.py.
const CELL:=Vector2(530,177)
const CORE:=Rect2(18,22,496,134) # the glass itself inside a picture
const PICTURES:=48
const RATE:=14.0
const WIDE:=238.0 # on the screen
const GROWN:=1.12
var hero:=-1
var film:Texture2D
var letters:Texture2D
var light:Texture2D
var arcs:=preload("res://assets/ui/unleash_arcs.png")
var ready_at:=-10.0
var used_at:=-10.0
var lit:=false
var now:=0.0
var glass:=Node2D.new()
var sparks:=Node2D.new()
var pour:=ShaderMaterial.new()
var fuel:=ShaderMaterial.new()

func box()->Rect2: return Rect2(BOX.position+Vector2(0,Tall.lift()),BOX.size)

func _init():
 var wet:=Shader.new()
 wet.code=FLUID
 pour.shader=wet
 glass.material=pour
 var code:=Shader.new()
 code.code=PAINT
 fuel.shader=code
 sparks.material=fuel
 add_child(glass)
 add_child(sparks)
 glass.draw.connect(draw_glass)
 sparks.draw.connect(draw_sparks)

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
  film=load("res://assets/ui/%s_unleash_glass.png"%name)
  letters=load("res://assets/ui/%s_unleash_word.png"%name)
  light=load("res://assets/ui/%s_unleash_light.png"%name)
  fuel.set_shader_parameter("violet",float(who==1))
  pour.set_shader_parameter("violet",float(who==1))
  pour.set_shader_parameter("letters",letters)
  pour.set_shader_parameter("share",CELL/film.get_size())
 var charged:bool=b.charge>=1
 if charged and not lit: ready_at=now
 elif lit and not charged: used_at=now
 lit=charged
 working=b.boost>0 or b.brewing() or b.well_open() or b.hero==1 and b.weak()
 # What she gains arrives as a quick surge, not as a jump.
 var aim:=level(b)
 full=aim if past<0 or past>.5 or working else lerpf(full,aim,1-exp(-past*9))
 slosh(b,past)
 visible=on
 if visible:
  queue_redraw()
  glass.queue_redraw()
  sparks.queue_redraw()

# Its heart: two quick knocks, then a pause.
static func beat(age:float)->float:
 var t:=fposmod(age,.95)
 return sin(PI*clampf(t/.16,0,1))+.7*sin(PI*clampf((t-.22)/.16,0,1))

var corner:=Vector2.ZERO
var size:=1.0
func _draw():
 var age:=now-ready_at
 var since:=now-used_at
 var place:=box()
 var pop:=1.0
 var middle:=Vector2(place.end.x-6-WIDE*.5,place.get_center().y)
 if lit:
  # It jumps up to its new size, overshoots, and then its heart beats.
  var grown:=1-exp(-7*age)*cos(age*15)
  pop=lerpf(1.0,GROWN,grown)*(1+.035*beat(age))
  middle=Vector2(place.end.x-6-WIDE*.5*lerpf(1,GROWN,grown),place.get_center().y-3*grown)
 else: pop=1-.07*sin(PI*clampf(since/.18,0,1))
 size=WIDE/CORE.size.x*pop
 corner=middle-CORE.get_center()*size
 # Its light falls on the road and on her panel beside it, more the fuller it is.
 var pressed:=maxf(0,1-since/.35) if not lit else 0.0
 var glow:=(.70+.30*beat(age) if lit else .35 if working else .12*full*full)+.5*pressed
 var halo:=Vector2(CORE.size.x*1.55,CORE.size.y*2.2)*size
 draw_texture_rect(light,Rect2(middle-halo*.5,halo),false,Color(1,1,1,minf(1,glow)))
 var at:=now*(RATE if lit or working else RATE*.7)
 var n:=posmod(int(floorf(at)),PICTURES)
 var m:=(n+1)%PICTURES
 pour.set_shader_parameter("cell",Vector2(n%3,n/3))
 pour.set_shader_parameter("next",Vector2(m%3,m/3))
 pour.set_shader_parameter("turn",smoothstep(0,1,fposmod(at,1)))
 pour.set_shader_parameter("ready",float(lit))
 pour.set_shader_parameter("flash",.30*clampf(beat(age),0,1)+1.4*exp(-age*5) if lit else 0.0)
 pour.set_shader_parameter("level",full)
 pour.set_shader_parameter("lean",lean)
 pour.set_shader_parameter("stir",stir)
 pour.set_shader_parameter("clock",now)
 pour.set_shader_parameter("alive",float(working))

func draw_glass(): glass.draw_texture_rect(film,Rect2(corner,CELL*size),false)

# The rim of the glass, from the lower left all around, and which way is out.
const RIM:=[[Vector2(26,136),Vector2(76,34)],[Vector2(86,23),Vector2(230,23)],[Vector2(215,23),Vector2(365,23)],[Vector2(355,23),Vector2(500,23)],[Vector2(513,34),Vector2(513,122)],[Vector2(474,155),Vector2(330,155)],[Vector2(340,155),Vector2(190,155)],[Vector2(180,155),Vector2(34,155)]]
const STAGES:=[.05,.17,.29,.37]
func draw_sparks():
 if not lit: return
 var age:=now-ready_at
 for slot in 6:
  # Each arc lives a third of a second and then bites somewhere else.
  var clock:=age*1.15+slot*.237
  var round:=int(floorf(clock/.46))
  var t:=fposmod(clock,.46)
  if t>=STAGES[3]: continue
  var stage:=0
  while t>=STAGES[stage]: stage+=1
  var luck:=absi(hash([round,slot,7]))
  var first:=age<.5
  if slot>=4 and not first and round%2==0: continue
  var side:Array=RIM[(luck+slot)%5 if slot!=1 else 5+luck%3]
  var a:Vector2=corner+side[0]*size
  var along:Vector2=(side[1]-side[0])*size
  var span:=along.length()*(1.0+.35*float(first))
  var grow:=span/160.0
  var high:=grow*(.70+.34*float(luck/16%8)/8.0)*(1.35 if first else 1.0)
  sparks.draw_set_transform(a+along*.5,along.angle(),Vector2(-1 if luck/7%2==0 else 1,1))
  sparks.draw_texture_rect_region(arcs,Rect2(Vector2(-128*grow,-206*high),Vector2(256*grow,256*high)),Rect2(stage*256,luck/3%4*256,256,256))
 sparks.draw_set_transform(Vector2.ZERO)

# The liquid has weight: it runs on when she stops, washes back, throws drops,
# and comes to rest.
var lean:=0.0
var lean_speed:=0.0
var stir:=0.0
var her_x:=270.0
var her_speed:=0.0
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

const PAINT:="""shader_type canvas_item;
uniform float violet=0.0;
void fragment(){
 vec4 c=texture(TEXTURE,UV)*COLOR;
 c.rgb=mix(c.rgb,vec3(c.g*.80,c.b*.9,c.r),violet);
 COLOR=c;
}"""
const FLUID:="""shader_type canvas_item;
uniform sampler2D letters:filter_linear;
uniform vec2 cell=vec2(0.0);
uniform vec2 next=vec2(0.0);
uniform float turn=0.0;
uniform float ready=0.0;
uniform float flash=0.0;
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
 vec2 at0=clamp(UV,vec2(.004,.01),vec2(.996,.99));
 vec4 film=texture(TEXTURE,(cell+at0)*share);
 vec4 shape=texture(letters,UV);
 // The glass ends in a thin line of ink. Nothing stands around it.
 float rim=(shape.b-.5)*32.0;
 // Never zero: some graphics chips answer a step of no width with nothing.
 float soft=max(fwidth(rim),.05);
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
  float round0=floor(clock*(.55+.13*k)+k*.37);
  float h=fract(sin(round0*12.9+k*78.2)*43758.5);
  vec2 at=vec2(edge+.02+life*(.22+.34*h)*(.55+stir*1.6),.62-life*(1.5+h)*.75+life*life*1.9*.75+(h-.5)*.3);
  float r=(.075-.05*life)*(.75+stir);
  float drop=r-length(p-at);
  float m=.09;
  float u=clamp(.5+.5*(drop-d)/m,0.0,1.0);
  d=mix(d,drop,u)+m*u*(1.0-u);
 }
 float px=max(fwidth(p.y)*1.2,.002);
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
  body=mix(body,vec3(1.0,.92,.66),(1.0-smoothstep(0.0,px*1.2,ring-.006)));
 }
 body=mix(body,vec3(1.0,.95,.74),1.0-smoothstep(.075-px,.075+px,d));
 body=mix(body,vec3(.20,.09,.02),1.0-smoothstep(.018-px*.5,.018+px*.5,d));
 vec3 lit=mix(body,vec3(.16,.07,.02),smoothstep(.10,.5,texture(letters,UV+vec2(-.006,-.02)).r)*.75);
 lit=mix(lit,vec3(1.0,.97,.86),smoothstep(.35,.65,word));
 lit*=mix(.95,1.06,alive);
 vec3 c=mix(dry,lit,wet);
 c=mix(c,vec3(c.g*.80,c.b*.9+.1*c.r,c.r),violet*wet);
 c=mix(vec3(l)*vec3(.92,.96,1.04)*mix(.8,1.0,alive),c,shape.g);
 if(ready>.5) c=mix(film.rgb,texture(TEXTURE,(next+at0)*share).rgb,turn)*(1.0+flash);
 c=mix(vec3(.055,.04,.05),c,smoothstep(-soft,soft,rim));
 COLOR=vec4(c,smoothstep(-soft,soft,rim+3.2));
}"""
