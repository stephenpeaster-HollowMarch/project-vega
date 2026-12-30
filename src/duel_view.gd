extends CanvasLayer

# The picture of the duel (src/duel.gd): full screen shots of him, and over them
# everything that answers a thumb: targets, her tracers, the hit, flying armour,
# glass. Shots are key pictures moved by a camera until the films are made.
const Duel:=preload("res://src/duel.gd")
const Tall:=preload("res://src/tall.gd")
const MARKS:=preload("res://assets/duel/marks.png")
const PICTURES:={"charge":preload("res://assets/duel/charge.webp"),"start":preload("res://assets/duel/start.webp"),"blow":preload("res://assets/duel/blow.webp"),"broken":preload("res://assets/duel/broken.webp"),"landed":preload("res://assets/duel/landed.webp")}
# Camera for each shot: closeness from and to, its middle from and to, how long, how rough.
const LENS:={
 "charge":[1.0,1.16,Vector2(378,690),Vector2(378,610),4.2,5.0],
 "start":[1.0,1.32,Vector2(378,672),Vector2(366,640),3.6,2.0],
 "blow":[1.0,1.15,Vector2(378,672),Vector2(350,680),3.4,2.5],
 "broken":[1.30,1.0,Vector2(330,760),Vector2(378,672),2.0,5.0],
 "landed":[1.22,1.02,Vector2(378,650),Vector2(378,672),1.6,8.0]}
const CELL:=512.0
const WIDE:=122.0 # a target, in layout pixels
const BIG:=1.4 # the one of the last shot
const TOUCH:=76.0 # what a thumb may miss by
const RED_AT:=.25
var sound
var front:=Control.new()
var b
var film:="" # the picture on screen
var zoom:=1.0
var middle:=Vector2.ZERO
var ready_at:=-1.0
var heard_hit:=-10.0
var heard_part:=-1
var heard_shot:=-1
var opened:=0
var ticks:=0
var held:=false

func _init():
 layer=3
 visible=false
 front.mouse_filter=Control.MOUSE_FILTER_IGNORE
 front.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 add_child(front)
 front.draw.connect(paint)

func on()->bool: return b!=null and b.dueling()
# The film covers everything from the first cut on.
func covers()->bool: return on() and b.duel.part!=Duel.Part.WARNING

func scene_name()->String:
 match b.duel.part:
  Duel.Part.SHOT: return b.duel.scene()
  Duel.Part.BROKEN,Duel.Part.OVER: return "broken" if b.duel.all_hit() else "landed"
  Duel.Part.LANDED: return "landed"
 return ""

func on_screen(p:Vector2)->Vector2:
 var at:=(p-middle)*zoom+Vector2(270,480)
 return Vector2(clampf(at.x,58,482),at.y)

func width_of()->float: return WIDE*(BIG if b.duel.scene()=="blow" else 1.0)

# The target under a thumb: the nearest open one, or -1.
func spot_at(at:Vector2)->int:
 if not on(): return -1
 var best:=-1
 var near:=maxf(TOUCH,width_of()*.62)
 for i in b.duel.hits.size():
  if not b.duel.is_open(i): continue
  var gap:=at.distance_to(on_screen(b.duel.place(i)))
  if gap<near:
   near=gap
   best=i
 return best

func wait(value:bool):
 held=value

func advance(battle,_dt:float):
 b=battle
 var cover:=covers() and not held
 if cover!=(film!=""):
  get_viewport().disable_3d=cover
  film=scene_name() if cover else ""
 visible=on() and not held
 if not visible: return
 front.position=Vector2(0,Tall.spare) if false else Vector2.ZERO
 noises()
 if cover: aim()
 front.queue_redraw()

func aim():
 film=scene_name()
 var lens:Array=LENS[film]
 var t:float=b.duel.clock
 var u:=smoothstep(0,1,clampf(t/lens[4],0,1))
 var high:=960.0+2*Tall.spare
 zoom=maxf(540/Duel.SIZE.x,high/Duel.SIZE.y)*lerpf(lens[0],lens[1],u)
 var rough:float=lens[5]
 var since:float=b.duel.total-b.duel.last_at
 if since<.3: rough+=9*(1-since/.3)
 if film=="charge": rough+=12*pow(maxf(0,sin(t*8.4)),8)
 if film in ["broken","landed"]: rough+=30*exp(-t*4)
 var beat:=floori(b.duel.total*30)
 middle=(lens[2] as Vector2).lerp(lens[3],u)+Vector2(sin(beat*12.9)*rough,sin(beat*78.2+1)*rough)
 var half:=Vector2(270,high*.5)/zoom
 middle=middle.clamp(half,Duel.SIZE-half)

func noises():
 if not sound: return
 var d=b.duel
 if d.part!=heard_part or d.shot!=heard_shot:
  match d.part:
   Duel.Part.WARNING:
    sound.play("freeze",-2,.9)
    sound.play("warning",-3)
    sound.play("d_charge",-5,.7)
   Duel.Part.SHOT:
    sound.play("d_blast",-5,1.0+.08*d.shot)
    if d.scene() in ["start","charge"]: sound.play("stomp",-1,.8)
    if d.scene()=="blow": sound.play("heartbeat",0)
   Duel.Part.BROKEN:
    sound.play("d_blast",0,.8)
    sound.play("d_fall",0)
    sound.play("wall_down",0,.8)
    sound.play("cheering",-8)
   Duel.Part.LANDED:
    sound.play("boom",2,.8)
    sound.play("wall_down",1,1.3)
    sound.play("hurt",0,.8)
  heard_part=d.part
  heard_shot=d.shot
  opened=0
 sound.duck=maxf(sound.duck,12)
 var count:=0
 for i in d.hits.size(): if d.age(i)>=0: count+=1
 if count>opened and d.part==Duel.Part.SHOT: sound.play("lock",-5,1.2+.1*count)
 opened=count
 var first:int=d.first_open()
 var now:=floori(d.left(first)*6) if first>=0 else 0
 if first>=0 and now<ticks and now<3: sound.play("tick",-5,1.2+.2*(3-now))
 ticks=now
 if d.last_at!=heard_hit:
  heard_hit=d.last_at
  if d.last>=0:
   sound.play("cannons",-5,1.2)
   sound.play("crunch",-1,.9)
   sound.play("step%d"%clampi(1+d.shot*3+d.last,1,8),-3)

func cell(k:int,at:Vector2,wide:float,turn:float,tint:Color):
 front.draw_set_transform(at,turn,Vector2.ONE*wide/CELL)
 front.draw_texture_rect_region(MARKS,Rect2(-CELL*.5,-CELL*.5,CELL,CELL),Rect2(k%2*CELL,k/2*CELL,CELL,CELL),tint)
 front.draw_set_transform(Vector2.ZERO)

static func rnd(i:int,salt:float)->float: return fposmod(sin(i*12.9898+salt*78.233)*43758.5453,1.0)

func paint():
 if not on(): return
 var d=b.duel
 var whole:=Tall.whole()
 if d.part==Duel.Part.WARNING:
  # The light goes, only he stays: then the cut.
  var u:float=clampf(d.clock/.35,0,1)
  front.draw_rect(whole,Color(.10,0,.03,.30*u))
  var white:=smoothstep(d.WARNING-.10,d.WARNING,d.clock)
  if white>0: front.draw_rect(whole,Color(1,.98,.9,white))
  return
 front.draw_set_transform(Vector2(270,480)-middle*zoom,0,Vector2.ONE*zoom)
 front.draw_texture_rect(PICTURES[film],Rect2(Vector2.ZERO,Duel.SIZE),false)
 front.draw_set_transform(Vector2.ZERO)
 if d.part==Duel.Part.SHOT:
  for i in d.hits.size(): target(i)
  for i in d.hits.size(): if d.hits[i]>=0: struck(i)
 var flash:=1-clampf(d.clock/.22,0,1)
 if flash>0: front.draw_rect(whole,Color(1,.84,.78,flash) if film=="landed" else Color(1,.98,.9,flash))
 if d.part==Duel.Part.SHOT and d.shot==d.SHOTS.size()-1 or d.part==Duel.Part.SHOT:
  if d.all_hit() and d.clock>=d.LEAST-.07 and d.total-d.last_at>=d.REST-.07: front.draw_rect(whole,Color(1,.98,.9,.7))
 var out:float=(d.clock-(d.BROKEN if film=="broken" else d.LANDED)+.14)/.14
 if d.part in [Duel.Part.BROKEN,Duel.Part.LANDED] and out>0: front.draw_rect(whole,Color(1,.98,.9,clampf(out,0,1)))

func target(i:int):
 var d=b.duel
 var age:float=d.age(i)
 if age<0 or d.hits[i]>=0: return
 var at:=on_screen(d.place(i))
 var left:float=d.left(i)
 var tint:=Color.WHITE if left>.5 else Color(1,.62,.30) if left>RED_AT else Color(1,.26,.22)
 var wide:=width_of()*(1+.05*sin(d.total*16))
 # It opens huge, so the eye is there at once, and closes onto him.
 var grow:=1+2.2*pow(1-clampf(age/.28,0,1),2)
 tint.a=smoothstep(0,.07,age)
 cell(0,at,wide*grow,sin(d.total*3)*.2,tint)
 if age>.18: cell(1,at,wide*(.60+1.25*left),0,tint)

func struck(i:int):
 var d=b.duel
 var h:float=d.clock-d.hits[i]
 var at:=on_screen(d.place(i))
 var wide:=width_of()
 cell(2,at,wide*lerpf(.6,1.05,clampf(h/.1,0,1)),d.place(i).x,Color.WHITE)
 # Her rounds and those of her squad come up from below the picture.
 if h<.10:
  for k in 5:
   var from:=Vector2(270+(rnd(k+i*7,1)-.5)*190,1000+Tall.spare)
   var u:=clampf(h/.075+.30-.05*k,0,1)
   var v:=maxf(0,u-.42)
   tracer(from.lerp(at,v),from.lerp(at,u))
 if h>.5: return
 # Armour flies.
 for k in 18:
  var way:=Vector2.RIGHT.rotated(rnd(k+i*31,2)*TAU)
  var p:=at+way*lerpf(240,760,rnd(k+i*31,3))*h+Vector2(0,620*h*h)
  var s:=lerpf(5,15,rnd(k+i*31,4))*(1-h/.5)
  if s<1: continue
  var shape:=PackedVector2Array()
  for j in 4: shape.append(p+Vector2.RIGHT.rotated(way.angle()*3+h*14+j*1.7)*s*(1.0 if j%2==0 else .55))
  front.draw_colored_polygon(shape,Color("280f10"))
  for j in 4: shape[j]=p+(shape[j]-p)*.66
  front.draw_colored_polygon(shape,[Color("c9343a"),Color("ffc53d"),Color("4a4450")][k%3])
 cell(3,at,wide*(1.1+2.3*clampf(h/.11,0,1)),h*.7+i,Color(1,1,1,1-smoothstep(.16,.40,h)))
 if h<.13: cell(1,at,wide*(1.1+7*h),0,Color(1,1,1,1-h/.13))

func tracer(from:Vector2,to:Vector2):
 if from.distance_squared_to(to)<4: return
 var side:=(to-from).normalized().orthogonal()
 for layer_ in [[7.0,Color("6e3209")],[4.6,Color("ffbe32")],[2.0,Color("fffad7")]]:
  front.draw_colored_polygon(PackedVector2Array([from,to+side*layer_[0]-(to-from)*.12,to,to-side*layer_[0]-(to-from)*.12]),layer_[1])
