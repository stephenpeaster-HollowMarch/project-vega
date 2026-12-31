extends RefCounted

# The picture of the barracks (src/barracks.gd) and the round buttons of the two
# special attacks above UNLEASH. Little text: two cards, two prices, one button.
const WHO:=[preload("res://assets/barracks/laser.webp"),preload("res://assets/barracks/mortar.webp")]
const ICON:=[preload("res://assets/barracks/laser_icon.webp"),preload("res://assets/barracks/mortar_icon.webp")]
const NAMES:=["HEAVY LASER","BACK MORTAR"]
const TINTS:=[Color("4fe6ff"),Color("ffb347")]
const INK:=Color("0b1526")
const GO:=Rect2(150,742,240,70)
static func card(kind:int)->Rect2: return Rect2(18+kind*257,232,247,476)

static func hit(b,pos:Vector2)->int:
 if not b.barracks.open(b): return -1
 for kind in 2: if card(kind).has_point(pos): return kind
 return 2 if GO.grow(14).has_point(pos) else -1

static func box(on:CanvasItem,r:Rect2,fill:Color,rim:Color,wide:float):
 var c:=16.0
 var p:=PackedVector2Array([r.position+Vector2(c,0),Vector2(r.end.x,r.position.y),Vector2(r.end.x,r.end.y-c),r.end-Vector2(c,0),Vector2(r.position.x,r.end.y),r.position+Vector2(0,c),r.position+Vector2(c,0)])
 on.draw_colored_polygon(p,fill)
 on.draw_polyline(p,rim,wide,true)

static func words(on,at:Vector2,text:String,size:int,tint:Color,font:Font,rim:=8):
 on.draw_string_outline(font,at-Vector2(270,0),text,HORIZONTAL_ALIGNMENT_CENTER,540,size,rim,Color(INK,tint.a))
 on.draw_string(font,at-Vector2(270,0),text,HORIZONTAL_ALIGNMENT_CENTER,540,size,tint)

# A pack that brings one of them shows his face beside its number, in a round
# badge like the button of his attack. It is rare, so it glints.
func rider(on,kind:int,at:Vector2,r:float,show:float,time:float):
 var beat:=.5+.5*sin(time*4+kind)
 on.reactions.glow(on,at,Vector2.ONE*r*4.2,Color(TINTS[kind],(.40+.25*beat)*show))
 on.draw_circle(at,r+3,Color(INK,show),true,-1,true)
 on.draw_circle(at,r,Color(INK.lerp(TINTS[kind],.34),show),true,-1,true)
 var pic:Texture2D=ICON[kind]
 var wide:=1.0
 var tall:=float(pic.get_width())/pic.get_height()
 if tall>1:
  wide=1/tall
  tall=1.0
 var ring:=PackedVector2Array()
 var cut:=PackedVector2Array()
 for i in 28:
  var d:=Vector2.from_angle(TAU*i/28)
  ring.append(at+d*r)
  cut.append(Vector2(.5,.5)+d*.5*Vector2(wide,tall))
 on.draw_colored_polygon(ring,Color(1,1,1,show),cut,pic)
 on.draw_arc(at,r,0,TAU,36,Color(TINTS[kind].lerp(Color.WHITE,.35*beat),show),maxf(2,r*.13),true)

func draw(on,b,jackpot,font:Font,spare:float):
 var s=b.barracks
 var age:float=s.age(b)
 if age<0: return
 var show:=smoothstep(0,.25,age)*(1-smoothstep(s.LASTS-.3,s.LASTS,age))
 on.draw_rect(Rect2(-20,-spare-20,580,1000+spare*2),Color(.02,.04,.10,.62*show))
 words(on,Vector2(270,196),"RECRUIT",58,Color(Color("ffd35a"),show),font,14)
 for kind in 2:
  var pays:bool=s.pays(b,kind)
  var r:=card(kind)
  var slide:=(1-pow(1-clampf((age-.08*kind)/.32,0,1),3))
  r.position.x+=(1-slide)*(-300 if kind==0 else 300)
  var since:float=b.time-s.bought_at[kind]
  var glad:=1-clampf(since/.5,0,1)
  var tint:Color=TINTS[kind] if pays or since<1.6 else Color("6a7488")
  box(on,r,Color(INK.lerp(tint,.14+.5*glad),.94*show),Color(tint,show),4.0)
  # He stands in his own light, and hops when he is hired.
  var hop:=absf(sin(clampf(since/.55,0,1)*PI))*34 if since<.55 else 2.5*sin(b.time*2.3+kind)
  var foot:=Vector2(r.get_center().x,r.end.y-104)
  on.reactions.glow(on,foot-Vector2(0,150),Vector2(290,390),Color(tint,(.34+.4*glad)*show))
  on.draw_set_transform(foot+Vector2(0,2),0,Vector2(1,.24))
  on.draw_circle(Vector2.ZERO,84,Color(0,0,0,.45*show))
  on.draw_set_transform(Vector2.ZERO)
  var pic:Texture2D=WHO[kind]
  var tall:=318.0
  var wide:=tall*pic.get_width()/pic.get_height()
  var ink:=Color(1,1,1,show) if pays or since<1.6 else Color(.50,.53,.60,show)
  on.draw_texture_rect(pic,Rect2(foot.x-wide*.5,foot.y-tall+8-hop,wide,tall),false,ink)
  words(on,Vector2(r.get_center().x,r.end.y-68),NAMES[kind],25,Color(Color.WHITE if pays or since<1.6 else Color("a9b0bf"),show),font)
  if b.heavies.count[kind]>=b.heavies.MOST: words(on,Vector2(r.get_center().x,r.end.y-22),"FULL",34,Color("a9b0bf"),font)
  else: jackpot.price(on,Vector2(r.get_center().x,r.end.y-32),s.price(kind),44,pays,b.time+kind*.7)
  if since<1.3: words(on,Vector2(r.get_center().x,r.position.y+70-20*smoothstep(0,.3,since)),"+%d"%s.JOIN,64,Color(Color("8dffb0"),1-smoothstep(.9,1.3,since)),font,14)
 # On she goes, by a tap or by itself.
 var beat:=1+.03*sin(b.time*5)
 var g:=Rect2(GO.get_center()-GO.size*.5*beat,GO.size*beat)
 box(on,g,Color(Color("0f6b3c"),show),Color(Color("8dffb0"),show),4)
 var left:float=1-age/s.LASTS
 on.draw_rect(Rect2(g.position.x+18,g.end.y-10,(g.size.x-36)*left,4),Color(Color("8dffb0"),show))
 words(on,g.get_center()+Vector2(0,13),"GO",42,Color(1,1,1,show),font)

# THE SPECIAL ATTACKS: round, above UNLEASH, filling up while they fight.
const HIGH:=816.0
static func round_at(b,kind:int)->Vector2:
 return Vector2(494 if kind==1 or b.heavies.count[1]==0 else 414,HIGH)
static func volley_at(b,pos:Vector2)->int:
 for kind in 2: if b.heavies.count[kind]>0 and pos.distance_to(round_at(b,kind))<40: return kind
 return -1
# The filled part of a round button. Its wave is flatter where there is little to
# fill and dies away at the rim, so it never cuts the edge (Codex, December 31).
static func liquid(at:Vector2,r:float,full:float,time:float)->PackedVector2Array:
 var line:=at.y+r-2*r*full
 var high:=minf(2.2,.5*r*minf(full,1-full))
 var p:=PackedVector2Array()
 var a:=asin(clampf((line-at.y)/r,-1,1))
 for i in 25: p.append(at+Vector2.from_angle(lerpf(a,PI-a,i/24.0))*r)
 for i in range(1,8): p.append(Vector2(lerpf(p[24].x,p[0].x,i/8.0),line+high*sin(PI*i/8.0)*sin(time*5+i*1.3)))
 return p
func buttons(on,b):
 for kind in 2:
  if b.heavies.count[kind]==0: continue
  var at:=round_at(b,kind)
  var full:float=b.heavies.charge[kind]
  var ready:bool=b.heavies.ready(kind)
  var tint:Color=TINTS[kind]
  var r:=34.0*(1+(.07*sin(b.time*8) if ready else 0.0))
  if ready: on.reactions.glow(on,at,Vector2.ONE*(150+22*sin(b.time*8)),Color(tint,.75))
  on.draw_circle(at,r+4,INK)
  on.draw_circle(at,r,Color("39404f") if not ready else tint.darkened(.25))
  # The colour rises in it like a liquid.
  if not ready and full>.01 and full<.98: on.draw_colored_polygon(liquid(at,r,full,b.time),Color(tint.darkened(.35),.95))
  on.draw_arc(at,r,0,TAU,40,Color(tint,1.0 if ready else .55),3.5,true)
  on.draw_texture_rect(ICON[kind],Rect2(at-Vector2.ONE*r*.88,Vector2.ONE*r*1.76),false,Color.WHITE if ready else Color(.74,.77,.84))
  if b.heavies.count[kind]>1:
   on.draw_circle(at+Vector2(r*.75,r*.72),12,INK)
   on.draw_string(on.display_font,at+Vector2(r*.75-20,r*.72+6),"%d"%b.heavies.count[kind],HORIZONTAL_ALIGNMENT_CENTER,40,16,Color.WHITE)
