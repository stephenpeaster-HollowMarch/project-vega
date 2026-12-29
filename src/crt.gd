extends RefCounted

# Every menu inside a run is written straight on the monitor: pixel letters on
# the dimmed, frozen game, an arrow at the row in hand, nothing in boxes.
const Tall:=preload("res://src/tall.gd")
const LETTERS:=preload("res://assets/arcade/letters.png")
const ORDER:=" ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789?!.-^v:+><"
const YELLOW:=Color("ffe14a")
const CYAN:=Color("7ff6ff")
const GREEN:=Color("7dff9a")
const RED:=Color("ff6f7d")
const VIOLET:=Color("d79bff")
const LEFT:=36.0
const RIGHT:=504.0
static var lines:Texture2D
static var rim:Texture2D

# align: 0 from the left, 1 around the middle, 2 up to the right.
static func text(on:CanvasItem,at:Vector2,words:String,size:float,tint:Color,align:=0):
 words=words.to_upper()
 var step:=size*.80
 var x:=at.x-(words.length()*step*.5 if align==1 else words.length()*step if align==2 else 0.0)
 for c in words:
  var k:=ORDER.find(c)
  if k>0: on.draw_texture_rect_region(LETTERS,Rect2(x-size*.10,at.y,size,size),Rect2((k%16)*64,(k/16)*64,64,64),tint)
  x+=step

# Dark, with the lines of the tube and its round edges.
static func veil(on:CanvasItem,strength:=1.0):
 if lines==null: make()
 var all:=Tall.whole()
 on.draw_rect(all,Color(.045,.022,.12,.76*strength))
 on.draw_texture_rect(lines,all,true,Color(1,1,1,strength))
 on.draw_texture_rect(rim,Rect2(0,-Tall.spare,540,960+2*Tall.spare),false,Color(1,1,1,strength))

static func make():
 var strip:=Image.create_empty(1,3,false,Image.FORMAT_RGBA8)
 for i in 3: strip.set_pixel(0,i,Color(0,0,0,[.42,.16,0.0][i]))
 lines=ImageTexture.create_from_image(strip)
 var round_edge:=Image.create_empty(54,112,false,Image.FORMAT_RGBA8)
 for y in 112:
  for x in 54:
   var u:=absf((x+.5)/27.0-1)
   var v:=absf((y+.5)/56.0-1)
   round_edge.set_pixel(x,y,Color(0,0,0,.92*clampf(pow(u,6)+pow(v,9),0,1)))
 rim=ImageTexture.create_from_image(round_edge)

static func title(on:CanvasItem,words:String,y:float,size:=68.0):
 size=minf(size,500.0/(words.length()*.80))
 text(on,Vector2(272,y+3),words,size,Color(1,.42,.08,.75),1)
 text(on,Vector2(270,y),words,size,YELLOW,1)

# Row of the list, wide enough for a thumb.
static func row(top:float,pitch:float,i:int)->Rect2: return Rect2(0,top+i*pitch,540,pitch)

static func item(on:CanvasItem,box:Rect2,words:String,value:String,tint:Color,size:float,picked:bool,clock:float):
 var y:=box.position.y+(box.size.y-size)*.5
 if picked:
  on.draw_rect(Rect2(LEFT-10,box.position.y+3,RIGHT-LEFT+20,box.size.y-6),Color(YELLOW,.15))
  # The arrow nudges, as they always did.
  text(on,Vector2(LEFT+3*sin(clock*7),y),">",size,YELLOW)
 text(on,Vector2(LEFT+size*1.25,y),words,size,Color.WHITE if picked else tint)
 if value!="": text(on,Vector2(RIGHT,y),value,size,YELLOW,2)
