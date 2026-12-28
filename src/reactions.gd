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
var right_gain:=0
var lost:=0
var injured:=0

func tick(b):
 if b.opened:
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

func volley(canvas,b,x:float,spatial:bool):
 if b.flash<=0: return
 var tint:=AMBER if b.boost>0 else CYAN
 var aim:=90+180*int(b.fired_lane)
 var rays:=mini(b.recruits+1,b.MAX_TRACERS)
 for i in rays:
  var offset:=sin(i*17.2)
  var end:=Vector2(aim+offset*22,b.target)
  if b.impact_count>0:
   var id:int=b.impact_id+i%b.impact_count
   end.x=b.enemy_x(id,spatial)
   end.y=b.impact_y[i%b.impact_count]
  var origin:=Vector2(x+offset*49,701)
  var dir:=origin.direction_to(end)
  # Short tracers keep the lane labels and the leading enemies readable.
  var length:=origin.distance_to(end)
  var lead:=lerpf(.46,1.0,clampf((.075-b.flash)/.045,0,1))
  var tip:=origin.lerp(end,lead)
  canvas.draw_line(tip-dir*minf(length*lead,62),tip,tint,2)
  if i==0:
   canvas.draw_circle(origin,4,tint)
   canvas.draw_circle(tip,3,Color.WHITE)
   if b.impact_count:
    canvas.draw_arc(end,7+7*lead,0,TAU,12,Color(AMBER,.8),2)

func badge(canvas,cx:int,y:float,caption:String,tint:Color):
 var rect:=Rect2(cx-73,y,146,40)
 canvas.draw_rect(rect,INK)
 canvas.draw_rect(Rect2(rect.position,Vector2(5,40)),tint)
 canvas.label(cx+2,y+27,caption,19,tint)

func paint(canvas,b):
 if left_until>b.time:
  badge(canvas,90,203+12*(left_until-b.time),"+%d SQUAD"%left_gain,CYAN)
 if right_until>b.time:
  var caption:="+%d SQUAD"%right_gain if right_gain else "NO SQUAD"
  badge(canvas,450,203+10*(right_until-b.time),caption,AMBER)
 if loss_until>b.time:
  badge(canvas,90,426,"−%d SQUAD"%lost,RED)
 if injury_until>b.time:
  badge(canvas,450,426,"−%d HP"%injured,RED)
  var alpha:=clampf((injury_until-b.time)*.75,0,.55)
  canvas.draw_rect(Rect2(2,95,536,762),Color(RED,alpha),6)
