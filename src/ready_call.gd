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
 if visible: queue_redraw()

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
 var size:=WIDE/PANEL.size.x*pop
 var corner:=middle-PANEL.get_center()*size
 # Its light falls on the road and on her panel beside it, more the fuller it is.
 var glow:=(.62+.12*sin(now*6.5)+.38*jolt if lit else (.50+.10*sin(now*9) if working else .26*full*full))+.5*pressed
 draw_texture_rect(light,Rect2(corner-Vector2.ONE*SPILL*size,(SHEET+Vector2.ONE*SPILL*2)*size),false,Color(1,1,1,minf(1,glow)))
 # The empty button sleeps in the dark behind its glass.
 var awake:=1.0 if lit or working else .0
 draw_texture_rect(button,Rect2(corner,SHEET*size),false,Color(.62,.70,.92).lerp(Color.WHITE,awake))
 var at:=now*(RATE if lit or working else RATE*.7)
 if not (lit or working): glass(corner,size,at,1.0,Color(.20,.23,.36))
 elif working: glass(corner,size,at,1.0,Color(.30,.30,.40))
 # What she has earned burns in it. One picture runs softly into the next.
 var part:=1.0 if lit else full
 for k in 2: glass(corner,size,at+k,part,Color(1,1,1,1.0 if k==0 else smoothstep(0,1,fposmod(at,1))))
 # The jump, and the press, flare up out of the film itself.
 var flare:=maxf(.55*jolt,pressed)
 if flare>.02: glass(corner,size,at,1.0,Color(3,3,3,flare*.7))
