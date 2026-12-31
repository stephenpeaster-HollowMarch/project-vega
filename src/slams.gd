extends RefCounted

# Every gain and loss of troops lands on the screen as a heavy number. All
# motion follows battle time, so a paused frame stays still.
enum Style { METEOR, STAMP, GLASS, SHATTER }
const NAMES:=["METEOR","STAMP","GLASS","SHATTER"]
const FALL:=.13
const TIME:=.95
const MERGE:=.30
const INK:=Color("0a1527")
const GAIN_AT:=Vector2(270,330)
const LOSS_AT:=Vector2(270,476)
# Gains fall, bounce and break into shards that fly to the squad. Losses
# drop straight down, over the freeze and the thrown bodies.
var style:int=Style.SHATTER
var loss_style:int=Style.METEOR
# Losses from an attack she dodged stay small and quiet.
var soft:=false
const SOFT_AT:=Vector2(270,520)

class Slam:
 var amount:=0
 var at:=-10.0
 var seed_id:=0
 var stay:=TIME # how long it is seen
 var why:="" # what is written under it
var gain:=Slam.new()
var loss:=Slam.new()
var points:=Slam.new()
var count:=0

func reset():
 gain=Slam.new()
 loss=Slam.new()
 soft=false
 points=Slam.new()
 count=0

func add(slam:Slam,amount:int,now:float):
 # A burst of small events becomes one number that keeps growing.
 if now-slam.at<MERGE: slam.amount+=amount
 else:
  slam.amount=amount
  slam.at=now
  slam.stay=TIME
  slam.why=""
  count+=1
  slam.seed_id=count

func tick(b):
 if b.gained>0: add(gain,b.gained,b.time)
 if b.scored>0: add(points,b.scored,b.time)
 # Raiders across the line have an alarm of their own.
 if b.casualties>0 and b.breach_at!=b.time:
  if b.time-loss.at>=MERGE: soft=true
  if b.wounds>0: soft=false
  add(loss,b.casualties,b.time)
  # A trap she shot or ran into says loud and clear what it cost, though no life is
  # lost (Stephen, December 31).
  if b.trap_hit==b.time:
   soft=false
   loss.stay=1.45
   loss.why="TROOPS LOST"

static func weight(amount:int)->float: return clampf(sqrt(amount/45.0),.25,1.0)

# How hard the camera should kick right now, from 0 to 1.
func force(now:float)->float:
 var most:=0.0
 for slam in [gain,loss,points]:
  if slam==loss and soft: continue
  var since:float=now-slam.at-FALL
  if since>=0 and since<.34: most=maxf(most,(.36+.44*(.5 if slam==points else weight(slam.amount)))*(1-since/.34))
 return most

func draw(canvas,now:float,quiet_gain:bool):
 if not quiet_gain: paint(canvas,gain,now,GAIN_AT,"+",Color("6ff0ff"),Color("1786ff"),Color("eafcff"))
 if not quiet_gain: paint(canvas,points,now,GAIN_AT,"+",Color("ffc62e"),Color("b34d00"),Color("fff6cf"))
 if soft: whisper(canvas,now)
 else: paint(canvas,loss,now,LOSS_AT,"−",Color("ff4b3e"),Color("8d0f1c"),Color("ffe3dc"))

# A plain small number that drops in and drifts away.
func whisper(canvas,now:float):
 var age:=now-loss.at
 if age<0 or age>=TIME or loss.amount<=0: return
 var fade:=1-smoothstep(.45,.85,age)
 var size:=int(lerpf(38,52,weight(loss.amount)))
 var text:="−%d"%loss.amount
 var width:float=canvas.display_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 var base:=SOFT_AT+Vector2(-width*.5+128,-18*(1-clampf(age/.10,0,1))+16*age)
 canvas.draw_string_outline(canvas.display_font,base,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,10,Color(INK,fade))
 canvas.draw_string(canvas.display_font,base,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(preload("res://src/palette.gd").LOSS if preload("res://src/palette.gd").strict else Color("ffc46b"),fade))

static func noise(n:int)->float: return absf(fposmod(sin(n*12.9898)*43758.5453,1.0))

func paint(canvas,slam:Slam,now:float,at:Vector2,sign_text:String,tint:Color,deep:Color,face:Color):
 var age:=now-slam.at
 var words:=face
 if slam.why!="": face=Color("ff4a3e") # red, like every other loss
 if age<0 or age>=slam.stay or slam.amount<=0: return
 var heavy:=.45 if slam==points else maxf(weight(slam.amount),.55 if slam.why!="" else 0.0)
 var fall:=clampf(age/FALL,0,1)
 var since:=maxf(0,age-FALL)
 var hit:=1-clampf(since/.34,0,1) if fall>=1 else 0.0
 var leave:=smoothstep(slam.stay-.24,slam.stay,age)
 var fade:=1-leave
 var text:=sign_text+str(slam.amount)
 var size:=int(lerpf(84,164,heavy))
 var place:=at
 var turn:=0.0
 var grow:=1.0
 var how:=loss_style if slam==loss else style
 match how:
  Style.METEOR:
   # Straight down from the sky with a burning tail.
   place.y-=(1-fall*fall)*430
   grow=1+.16*sin(clampf(since/.3,0,1)*PI*2)*hit
   if fall<1:
    for k in 7:
     var x:=at.x+(k-3)*size*.24
     canvas.draw_line(Vector2(x,place.y-size*.3-(150+90*noise(k+slam.seed_id))),Vector2(x,place.y-size*.2),Color(tint,.55),9,true)
   ring(canvas,at,tint,hit,since,size)
   sparks(canvas,at,tint,hit,since,size,slam.seed_id,24)
  Style.STAMP:
   # A steel tag punched into the road, with cracks running out of it.
   grow=lerpf(2.7,1,fall*fall)
   turn=-.10
   if fall>=1:
    cracks(canvas,at,Color(INK,.85*fade),slam.seed_id,9,size*1.7,7.0)
    cracks(canvas,at,Color(tint,.85*fade),slam.seed_id,9,size*1.7,2.5)
   ring(canvas,at,Color("ffffff"),hit,since,size)
   var wide:float=canvas.display_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5+34
   var tall:=size*.56
   canvas.draw_set_transform(place,turn,Vector2.ONE*grow)
   var tag:=PackedVector2Array([Vector2(-wide+16,-tall),Vector2(wide,-tall),Vector2(wide-16,tall),Vector2(-wide,tall)])
   canvas.draw_colored_polygon(tag,Color(INK,.94*fade*fall))
   tag.append(tag[0])
   canvas.draw_polyline(tag,Color(tint,fade*fall),7,true)
   canvas.draw_set_transform(Vector2.ZERO)
  Style.GLASS:
   # Falls from the camera's side and cracks the glass of the phone.
   grow=lerpf(6.0,1,1-pow(1-fall,2.2))
   place.y+=34*leave*leave-120*(1-fall)
   turn=lerpf(.30,-.045,fall)
   if fall>=1:
    var web:=clampf(since/.05,0,1)
    var clear:=1-smoothstep(.30,.62,since)
    cracks(canvas,at,Color(0,0,0,.45*clear),slam.seed_id,13,lerpf(230,470,heavy)*web,5.0)
    cracks(canvas,at,Color(1,1,1,.92*clear),slam.seed_id,13,lerpf(230,470,heavy)*web,2.2)
    canvas.draw_rect(Rect2(0,95,540,765),Color(tint,.26*hit*hit*heavy))
   sparks(canvas,at,Color.WHITE,hit,since,size,slam.seed_id,16)
  Style.SHATTER:
   # Drops, bounces, then flies apart.
   place.y-=(1-fall*fall)*330
   if fall>=1:
    var bounce:=clampf(since/.36,0,1)
    place.y-=absf(sin(bounce*PI*2))*62*(1-bounce)
    grow=1+.12*sin(bounce*PI*4)*(1-bounce)
   ring(canvas,at,tint,hit,since,size)
   var burst:=clampf((age-.58)/(TIME-.58),0,1)
   fade=1-smoothstep(0,.28,burst)
   if burst>0:
    for k in 34:
     var from:=at+Vector2((noise(k*3+slam.seed_id)-.5)*size*1.9,(noise(k*5+1)-.5)*size*.8)
     var go:=(from-at)*2.1*burst+Vector2(0,520*burst*burst-70*burst)
     if sign_text=="+": go=(Vector2(270,770)-from)*burst*burst+Vector2((noise(k)-.5)*240,0)*burst*(1-burst)
     var r:=(7+15*noise(k*7))*(1-.6*burst)
     var spin:=k+burst*9
     var shard:=PackedVector2Array([from+go+Vector2.from_angle(spin)*r,from+go+Vector2.from_angle(spin+2.2)*r*.8,from+go+Vector2.from_angle(spin+4.1)*r])
     canvas.draw_colored_polygon(shard,Color(face if k%3==0 else tint,1-burst*burst))
 if hit>0: canvas.reactions.glow(canvas,at,Vector2(size*4.2,size*2.6)*(1.3-.3*hit),Color(tint,.75*hit))
 if fade<=0: return
 var width:float=canvas.display_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 var base:=Vector2(-width*.5,size*.36)
 canvas.draw_set_transform(place,turn,Vector2.ONE*grow)
 canvas.draw_string_outline(canvas.display_font,base+Vector2(0,size*.06),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,int(size*.2),Color(deep,fade))
 canvas.draw_string_outline(canvas.display_font,base,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,int(size*.17),Color(INK,fade))
 canvas.draw_string_outline(canvas.display_font,base,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,int(size*.07),Color(tint,fade))
 canvas.draw_string(canvas.display_font,base,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(face.lerp(Color.WHITE,hit),fade))
 if slam.why!="":
  var long:float=canvas.display_font.get_string_size(slam.why,HORIZONTAL_ALIGNMENT_LEFT,-1,34).x
  var under:=Vector2(-long*.5,size*.36+46)
  canvas.draw_string_outline(canvas.display_font,under,slam.why,HORIZONTAL_ALIGNMENT_LEFT,-1,34,14,Color(INK,fade))
  canvas.draw_string(canvas.display_font,under,slam.why,HORIZONTAL_ALIGNMENT_LEFT,-1,34,Color(words,fade))
 canvas.draw_set_transform(Vector2.ZERO)

func ring(canvas,at:Vector2,tint:Color,hit:float,since:float,size:int):
 if hit<=0: return
 var r:=size*.5+size*2.1*sqrt(clampf(since/.34,0,1))
 canvas.draw_arc(at,r,0,TAU,48,Color(tint,hit),12*hit+1,true)
 canvas.draw_arc(at,r*.72,0,TAU,40,Color(1,1,1,hit*.8),6*hit+1,true)

func sparks(canvas,at:Vector2,tint:Color,hit:float,since:float,size:int,id:int,many:int):
 if hit<=0: return
 var t:=clampf(since/.34,0,1)
 for k in many:
  var ray:=Vector2.from_angle(k*2.39996+id)*Vector2(1,.75)
  var spot:=at+ray*(size*.5+size*(1.3+noise(k+id))*sqrt(t))+Vector2(0,120*t*t)
  canvas.draw_line(spot-ray*(24*hit+3),spot,Color(Color.WHITE if k%3==0 else tint,hit),5*hit+1.5,true)

# Jagged spokes with a few links between them, the same for one number.
func cracks(canvas,at:Vector2,tint:Color,id:int,spokes:int,length:float,width:float):
 if tint.a<=0 or length<=1: return
 var joints:Array[Vector2]=[]
 for k in spokes:
  var angle:=k*TAU/spokes+(noise(id*31+k)-.5)*.38
  var reach:=length*(.55+.45*noise(id*17+k*3))
  var last:=at
  for step in range(1,5):
   var bend:=angle+(noise(id*7+k*11+step*5)-.5)*.42
   var next:=at+Vector2.from_angle(bend)*reach*step/4.0
   canvas.draw_line(last,next,tint,maxf(1,width*(1-step*.19)),true)
   last=next
   if step==2: joints.append(next)
 for k in spokes:
  if noise(id*13+k)>.35: canvas.draw_line(joints[k],joints[(k+1)%spokes],Color(tint,tint.a*.7),maxf(1,width*.5),true)
