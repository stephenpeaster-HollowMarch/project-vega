extends CanvasLayer

# The picture of the duel (src/duel.gd): his film, full screen, and over it
# everything that answers a thumb: targets, her tracers and those of the squad,
# the hit, flying armour. On the web the browser plays the film (belleDuel in
# notes.html) and draws the list made here over it: our own video player is too
# slow for small phones. Without the film the still pictures stand in.
const Duel:=preload("res://src/duel.gd")
const Path:=preload("res://src/duel_path.gd")
const Tall:=preload("res://src/tall.gd")
const MARKS:=preload("res://assets/duel/marks.png")
var pictures:={} # fetched when a duel can come, never at the start
# Camera for each shot: closeness from and to, its middle from and to, how long, how rough.
const LENS:={
 "charge":[1.0,1.16,Vector2(378,690),Vector2(378,610),4.2,5.0],
 "broken":[1.30,1.0,Vector2(378,700),Vector2(378,672),2.0,5.0],
 "landed":[1.22,1.02,Vector2(378,650),Vector2(378,672),1.6,8.0]}
const CELL:=512.0
const WIDE:={"charge":118.0} # a target, in layout pixels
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
var heard:=0.0
var heard_part:=-1
var heard_shot:=-1
var opened:=0
var ticks:=0
var held:=false
var page # the browser's player
var filmed:=false # this duel is shown by it
var pen:=[] # what is drawn over the film, one list for both ways
var moment:=0.0 # of the film
var fade:=0.0 # white, back into the game
# Sounds: which part of the film (0 charge, 1 broken, 2 landed), second in it, name, volume, pitch.
const FROM:=[0.0,Duel.END,Duel.END+Duel.BROKEN]
const CUES:=[
 [0,.12,"d_charge",-7,.7],[0,.45,"stomp",0,.8],[0,.95,"d_blast",-1,.9],[0,1.54,"stomp",-1,.95],[0,1.92,"stomp",-1,.92],[0,2.29,"stomp",0,.9],[0,2.54,"stomp",0,.88],[0,2.92,"stomp",0,.86],[0,3.29,"stomp",1,.84],[0,3.54,"stomp",1,.82],[0,4.04,"stomp",2,.78],[0,4.25,"d_charge",-2,1.2],
 [1,.05,"cannons",-2,1.0],[1,.45,"cannons",-1,1.05],[1,.85,"cannons",0,1.1],[1,1.25,"cannons",0,1.15],[1,1.9,"crunch",0,1.2],[1,2.4,"crunch",1,1.0],[1,3.1,"wall_down",2,1.2],[1,3.12,"boom",1,1.0],
 [1,4.45,"d_blast",0,.8],[1,5.38,"boom",1,1.0],[1,5.52,"boom",2,.9],[1,6.15,"stomp",3,.6],[1,6.5,"d_blast",0,1.1],[1,7.3,"crunch",-3,.7],[1,9.3,"d_charge",-3,.6],
 [2,.05,"d_blast",-2,.9],[2,.22,"stomp",1,.85],[2,.5,"stomp",2,.8],[2,.8,"stomp",3,.75],[2,1.04,"boom",3,.8],[2,1.06,"hurt",0,.8],[2,1.15,"wall_down",1,.7],[2,2.75,"d_charge",-2,.7],[2,3.2,"stomp",4,.6]]

func _init():
 layer=3
 visible=false
 front.mouse_filter=Control.MOUSE_FILTER_IGNORE
 front.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 add_child(front)
 front.draw.connect(paint)
 if OS.has_feature("web"): page=JavaScriptBridge.get_interface("belleDuel")

func on()->bool: return b!=null and b.dueling()
# The film covers everything from the first cut on.
func covers()->bool: return on() and b.duel.part!=Duel.Part.WARNING

func scene_name()->String:
 match b.duel.part:
  Duel.Part.SHOT: return b.duel.scene()
  Duel.Part.STRIKE: return b.duel.scene()
  Duel.Part.BROKEN,Duel.Part.OVER: return "broken" if b.duel.all_hit() else "landed"
  Duel.Part.LANDED: return "landed"
 return ""

# Where a target sits on the screen, on his body in exactly this picture.
func spot_on(i:int)->Vector2:
 var d=b.duel
 if not filmed:
  var at:Vector2=(d.place(i)-middle)*zoom+Vector2(270,480)
  return Vector2(clampf(at.x,58,482),at.y)
 var way:Array=Path.AT[d.scene()][d.spot(i)]
 var n:=clampf((moment-Duel.BEGIN[d.scene()])*Path.RATE,0,way.size()/2-1)
 var k:=mini(int(n),way.size()/2-2)
 var share:=Vector2(way[k*2],way[k*2+1]).lerp(Vector2(way[k*2+2],way[k*2+3]),n-k)/1000.0
 # The film fills the screen, what sticks out is cut.
 var big:=maxf(540/Path.SHAPE.x,float(page.high())/Path.SHAPE.y)
 var at:=Vector2(270,480)+(share-Vector2(.5,.5))*Path.SHAPE*big
 return Vector2(clampf(at.x,58,482),at.y)

func width_of()->float: return WIDE[b.duel.scene()]

# The target under a thumb: the nearest open one, or -1.
func spot_at(at:Vector2)->int:
 if not on(): return -1
 var best:=-1
 var near:=maxf(TOUCH,width_of()*.62)
 for i in b.duel.hits.size():
  if not b.duel.is_open(i): continue
  var gap:=at.distance_to(spot_on(i))
  if gap<near:
   near=gap
   best=i
 return best

func wait(value:bool):
 if held==value: return
 held=value
 if filmed and page: page.hold(value)
 if value: RenderingServer.render_loop_enabled=true # the pause menu must show

func curtain(cover:bool):
 if cover==(film!=""): return
 get_viewport().disable_3d=cover
 film=scene_name() if cover else ""
 if cover:
  filmed=page!=null and bool(page.ready())
  moment=b.duel.film_at()
 else:
  RenderingServer.render_loop_enabled=true
  if filmed: page.hide()
  filmed=false
  if not held and b!=null and b.duel.part==Duel.Part.OVER: fade=1

func advance(battle,dt:float):
 b=battle
 if b!=null and b.duels:
  if page: page.load()
  if pictures.is_empty(): for name in ["charge","broken","landed"]: pictures[name]=load("res://assets/duel/%s.webp"%name)
 if held and filmed: return
 curtain(covers() and not held)
 fade=maxf(0,fade-dt*3)
 visible=(on() or fade>0) and not held
 if not visible: return
 pen=[]
 if on():
  noises()
  if film!="":
   if not filmed: aim()
   film=scene_name()
  draw()
 if fade>0: veil(Color(1,.98,.9,fade))
 if filmed and film!="":
  var d=b.duel
  moment=float(page.frame(d.film_at(),JSON.stringify(pen)))
  # Drawing the hidden game would only steal time from the film.
  var long:float=d.BROKEN if d.part==Duel.Part.BROKEN else d.LANDED
  RenderingServer.render_loop_enabled=d.part==Duel.Part.OVER or d.part in [Duel.Part.BROKEN,Duel.Part.LANDED] and d.clock>long-.2 or d.total<Duel.WARNING+.35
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
 var now:float=d.film_at()
 if d.part!=heard_part or d.shot!=heard_shot:
  if d.part==Duel.Part.WARNING:
   sound.play("freeze",-2,.9)
   sound.play("warning",-3)
   sound.play("d_charge",-5,.7)
  if d.part==Duel.Part.STRIKE: sound.play("tick",0,.5)
  heard_part=d.part
  heard_shot=d.shot
  if d.part==Duel.Part.SHOT: opened=0
 if d.part!=Duel.Part.WARNING:
  # Only what the film really runs through, nothing that is jumped over.
  if now>=heard and now-heard<.2: for cue in CUES: if heard<FROM[cue[0]]+cue[1] and now>=FROM[cue[0]]+cue[1]: sound.play(cue[2],cue[3],cue[4])
 heard=now
 # The song of the boss goes on, a little below the blows (Stephen, December 31, 171).
 sound.duck=maxf(sound.duck,4)
 var count:=0
 for i in d.hits.size(): if d.age(i)>=0: count+=1
 if count>opened and d.part==Duel.Part.SHOT: sound.play("lock",-5,1.2+.1*count)
 opened=count
 var first:int=d.first_open()
 var left:=floori(d.left(first)*6) if first>=0 else 0
 if first>=0 and left<ticks and left<3: sound.play("tick",-5,1.2+.2*(3-left))
 ticks=left
 if d.last_at!=heard_hit:
  heard_hit=d.last_at
  if d.last>=0:
   sound.play("cannons",-4,1.2)
   sound.play("crunch",-1,.9)
   sound.play("step%d"%clampi(1+d.shot*3+d.last,1,8),-3)

# The pen. Whole numbers only: it is written as text for the browser.
# [0,cell,x,y,width,turn,tint,strength] [1,colour,x,y,x,y,…] [2,colour,strength] [3,x,y,closeness]
const TINTS:=[Color.WHITE,Color(1,.62,.30),Color(1,.26,.22)]
func cell(k:int,at:Vector2,wide:float,turn:float,tint:int,strength:float):
 pen.append([0,k,roundi(at.x*10),roundi(at.y*10),roundi(wide*10),roundi(turn*1000),tint,roundi(clampf(strength,0,1)*1000)])
func shape(points:PackedVector2Array,colour:Color):
 var out:=[1,colour.to_html(false)]
 for p in points: out.append_array([roundi(p.x*10),roundi(p.y*10)])
 pen.append(out)
func veil(colour:Color): pen.append([2,colour.to_html(false),roundi(clampf(colour.a,0,1)*1000)])

func paint():
 if film!="" and filmed: return # the browser draws it
 if film!="":
  front.draw_set_transform(Vector2(270,480)-middle*zoom,0,Vector2.ONE*zoom)
  front.draw_texture_rect(pictures[film],Rect2(Vector2.ZERO,Duel.SIZE),false)
  front.draw_set_transform(Vector2.ZERO)
 for c in pen:
  match c[0]:
   0:
    var tint:Color=TINTS[c[6]]
    tint.a=c[7]/1000.0
    front.draw_set_transform(Vector2(c[2],c[3])/10,c[5]/1000.0,Vector2.ONE*c[4]/10/CELL)
    front.draw_texture_rect_region(MARKS,Rect2(-CELL*.5,-CELL*.5,CELL,CELL),Rect2(c[1]%2*CELL,c[1]/2*CELL,CELL,CELL),tint)
    front.draw_set_transform(Vector2.ZERO)
   1:
    var points:=PackedVector2Array()
    for i in range(2,c.size(),2): points.append(Vector2(c[i],c[i+1])/10)
    front.draw_colored_polygon(points,Color(c[1]))
   2: front.draw_rect(Tall.whole(),Color(Color(c[1]),c[2]/1000.0))

static func rnd(i:int,salt:float)->float: return fposmod(sin(i*12.9898+salt*78.233)*43758.5453,1.0)

func draw():
 var d=b.duel
 if d.part==Duel.Part.WARNING:
  # The light goes, only he stays: then the cut.
  veil(Color(.10,0,.03,.30*clampf(d.clock/.35,0,1)))
  var white:=smoothstep(d.WARNING-.10,d.WARNING,d.clock)
  if white>0: veil(Color(1,.98,.9,white))
  return
 # A hit shakes the picture.
 var since:float=d.total-d.last_at
 if filmed:
  var rough:=9*(1-since/.28) if since<.28 else 0.0
  if d.part==Duel.Part.LANDED: rough=maxf(rough,22*exp(-absf(d.clock-d.HURTS)*7)+12*exp(-d.clock*6))
  var beat:=floori(d.total*30)
  pen.append([3,roundi(sin(beat*12.9)*rough*10),roundi(sin(beat*78.2+1)*rough*10),roundi(1000+rough*4)])
 if d.part==Duel.Part.SHOT:
  for i in d.hits.size(): target(i)
  for i in d.hits.size(): if d.hits[i]>=0: struck(i)
 if d.part==Duel.Part.STRIKE and d.clock<d.SEEN:
  # Which one it was. It stays red until the cut.
  veil(Color(.85,.02,.05,.20))
  cell(0,spot_on(d.missed),width_of()*(1+.25*d.clock/d.SEEN),0,2,1)
 # White only where the film is really cut.
 var jump:bool=not filmed or d.part==Duel.Part.SHOT and (d.enter()>0 or d.shot==0)
 jump=jump or d.part in [Duel.Part.BROKEN,Duel.Part.LANDED]
 var flash:=1-clampf(d.clock/.22,0,1)
 if jump and flash>0: veil(Color(1,.84,.78,flash) if film=="landed" else Color(1,.98,.9,flash))
 var out:float=(d.clock-(d.BROKEN if film=="broken" else d.LANDED)+.14)/.14
 if d.part in [Duel.Part.BROKEN,Duel.Part.LANDED] and out>0: veil(Color(1,.98,.9,clampf(out,0,1)))
 if d.part==Duel.Part.OVER: veil(Color(1,.98,.9,1))

func target(i:int):
 var d=b.duel
 var age:float=d.age(i)
 if age<0 or d.hits[i]>=0: return
 var at:=spot_on(i)
 var left:float=d.left(i)
 var tint:=0 if left>.5 else 1 if left>RED_AT else 2
 var wide:=width_of()*(1+.05*sin(d.total*16))
 # It opens huge, so the eye is there at once, and closes onto him.
 var grow:=1+2.2*pow(1-clampf(age/.22,0,1),2)
 var strength:=smoothstep(0,.07,age)
 cell(0,at,wide*grow,sin(d.total*3)*.2,tint,strength)
 if age>.14: cell(1,at,wide*(.60+1.25*left),0,tint,strength)

func struck(i:int):
 var d=b.duel
 var h:float=d.clock-d.hits[i]
 var at:=spot_on(i)
 var wide:=width_of()
 if h<1.2: cell(2,at,wide*lerpf(.6,1.05,clampf(h/.1,0,1)),i*1.7,0,1-smoothstep(.9,1.2,h))
 # A volley from her in the middle and the whole squad on both sides.
 if h<.16:
  for k in 11:
   var from:=Vector2(270+(k-5)*62+(rnd(k+i*7,1)-.5)*40,1010+Tall.spare)
   var u:=clampf((h-.006*absf(k-5))/.075+.30,0,1)
   var v:=maxf(0,u-.38)
   if u<1 or h<.10: tracer(from.lerp(at,v),from.lerp(at+Vector2(rnd(k,5)-.5,rnd(k,6)-.5)*wide*.5,u),1.5 if k==5 else 1.0)
 if h>.5: return
 # Armour flies.
 for k in 14:
  var way:=Vector2.RIGHT.rotated(rnd(k+i*31,2)*TAU)
  var p:=at+way*lerpf(240,760,rnd(k+i*31,3))*h+Vector2(0,620*h*h)
  var s:=lerpf(5,15,rnd(k+i*31,4))*(1-h/.5)
  if s<1: continue
  var piece:=PackedVector2Array()
  for j in 4: piece.append(p+Vector2.RIGHT.rotated(way.angle()*3+h*14+j*1.7)*s*(1.0 if j%2==0 else .55))
  shape(piece,Color("280f10"))
  for j in 4: piece[j]=p+(piece[j]-p)*.66
  shape(piece,[Color("c9343a"),Color("ffc53d"),Color("4a4450")][k%3])
 cell(3,at,wide*(1.1+2.3*clampf(h/.11,0,1)),h*.7+i,0,1-smoothstep(.16,.40,h))
 if h<.13: cell(1,at,wide*(1.1+7*h),0,0,1-h/.13)

func tracer(from:Vector2,to:Vector2,thick:=1.0):
 if from.distance_squared_to(to)<4: return
 var side:=(to-from).normalized().orthogonal()*thick
 for layer_ in [[7.0,Color("6e3209")],[4.6,Color("ffbe32")],[2.0,Color("fffad7")]]:
  shape(PackedVector2Array([from,to+side*layer_[0]-(to-from)*.12,to,to-side*layer_[0]-(to-from)*.12]),layer_[1])
