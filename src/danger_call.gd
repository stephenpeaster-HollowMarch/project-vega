extends RefCounted

# DANGER while raiders get through and she stands in a power-up lane, with arrows on
# the road to where she is needed (Stephen, December 31: "I like the arrows in C, but
# the danger in A"). Red says danger, green says go here.
const Knockout=preload("res://src/knockout.gd")
const FROM_LOST:=2 # one that slips through is no alarm yet
const HOLD:=1.25 # seconds after the last one got through
const BEAT:=.46
const ARROWS:=5
const RED:=Color("ff3b3b")
const DARK:=Color("5a0614")
const GREEN:=Color("4dff8f")
const INK:=Color("0a0d18")
var began:=-1.0

# Which way she should run: -1 left, 1 right, 0 when nothing calls her.
static func way(b)->int:
 if b.result!="" or b.lane==1 or b.boss>0 or b.breach_count<FROM_LOST: return 0
 var age:float=b.time-b.breach_at
 if age<0 or age>HOLD: return 0
 return 1 if b.lane==0 else -1

# Seconds since the call began, or -1.
func since(b)->float:
 if way(b)==0: began=-1.0
 elif began<0 or began>b.time: began=b.time
 return b.time-began if began>=0 else -1.0

# How bright arrow k is, counted from her: a light runs ahead of her.
static func run(k:int,t:float)->float:
 var off:=fposmod(t*2.2*ARROWS-k,ARROWS+1.5)
 return clampf(1.25-off*.42,.18,1)

static func arrow(at:Vector2,wide:float,tall:float,thick:float,dir:int)->PackedVector2Array:
 var p:=PackedVector2Array([Vector2(-wide*.5,-tall*.5),Vector2(-wide*.5+thick,-tall*.5),Vector2(wide*.5,0),Vector2(-wide*.5+thick,tall*.5),Vector2(-wide*.5,tall*.5),Vector2(wide*.5-thick,0)])
 for i in p.size(): p[i]=at+Vector2(p[i].x*dir,p[i].y)
 return p

func draw(c,b,field,x:float):
 var t:=since(b)
 if t<0: return
 var dir:=way(b)
 var fade:=1-smoothstep(HOLD-.3,HOLD,b.time-b.breach_at)
 # The arrows lie on the road and lead from her feet to the middle.
 for k in ARROWS:
  var lit:=run(k,t)
  var p:=arrow(Vector2(x+dir*(34+33*k),752),34,104,17,dir)
  for i in p.size(): p[i]=field.on_glass(field.actor_world(p[i].x,p[i].y))
  c.draw_colored_polygon(p,Color(GREEN,(.16+.74*lit)*fade))
  p.append(p[0])
  c.draw_polyline(p,Color(.90,1,.94,(.35+.65*lit)*fade),3,true)
 # The letters of the cabinet jump on every beat, then only their shadow stays.
 var beat:=fmod(t,BEAT)
 # Without troops she is hit herself and "-1 LIFE" stands up there: make room.
 c.draw_set_transform(Vector2(270,340 if b.recruits>0 else 424),0,Vector2.ONE*(1+.10*exp(-beat*14)))
 if beat<BEAT*.66: Knockout.pixels(c,Vector2(0,-52),"DANGER",92,Color(1,.95,.91,fade),Color(RED,fade),Color(DARK,fade))
 else: Knockout.pixels(c,Vector2(0,-52),"DANGER",92,Color(RED,.45*fade),Color(DARK,.45*fade),Color(INK,.5*fade))
 c.draw_set_transform(Vector2.ZERO)
