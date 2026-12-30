extends RefCounted

# Records every frame of a fight on the owner's own devices, see
# docs/optimization.md. Three numbers a frame: how long it took, how much of
# that was our own work, and how many things were drawn. They leave in pieces
# while nothing special happens, so the recording never causes what it measures.
const PIECE:=1500
const MOST:=9000
enum Now {OVERDRIVE=1,BREWING=2,WELL=4,BLAST=8,BOSS=16,SWORD=32,AIMING=64,FILM=128,GATES=256}
const BUSY:=Now.OVERDRIVE|Now.BREWING|Now.WELL|Now.BLAST|Now.AIMING|Now.FILM
var page # the web page takes the pieces
var frames:=PackedByteArray() # three numbers of 16 bits: 10 us, 10 us, count
var many:=0
var marks:=[] # [frame, what is going on, step of sharpness]
var going:=-1
var last:=0
var began:=0
var calm:=0
var test:="" # which take of the speed test this is

func _init():
 if OS.has_feature("web"): page=JavaScriptBridge.get_interface("belleTrace")

func wanted()->bool: return page!=null and page.on

static func now_going(b,film:bool)->int:
 var out:=0
 if b.boost>0: out|=Now.OVERDRIVE
 if b.brewing(): out|=Now.BREWING
 if b.well_open(): out|=Now.WELL
 if b.time-b.blast_at>=0 and b.time-b.blast_at<1.0: out|=Now.BLAST
 if b.boss>0: out|=Now.BOSS
 if b.bout>0: out|=Now.SWORD
 if b.aiming(): out|=Now.AIMING
 if film: out|=Now.FILM
 if not b.powers.offers.is_empty(): out|=Now.GATES
 return out

# Called once for every frame of a running fight.
func frame(game):
 var us:=Time.get_ticks_usec()
 var gap:=us-last if last>0 else 0
 last=us
 if gap<=0 or gap>3000000: return # the first one, or a pause
 if many==0: began=us
 var what:=now_going(game.b,game.cutscene.holds())
 if what!=going or marks.is_empty():
  marks.append([many,what,game.quality.step])
  going=what
 add(gap,game.busy_us,roundi(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
 calm=0 if what&BUSY else calm+1
 if test=="" and (many>=PIECE and calm>90 or many>=MOST): hand_over(game)

func add(gap:int,work:int,drawn:int):
 var at:=frames.size()
 frames.resize(at+6)
 frames.encode_u16(at,mini(65535,gap/10))
 frames.encode_u16(at+2,clampi(work/10,0,65535))
 frames.encode_u16(at+4,clampi(drawn,0,65535))
 many+=1

# A pause is no slow frame.
func rest(): last=0

func hand_over(game):
 if many>0 and page!=null:
  page.put(JSON.stringify({"kind":"test" if test!="" else "fight","take":test,"hero":game.selected,"level":game.level,"stage":game.b.stage,"at":game.b.time,
   "began_us":began,"now_us":Time.get_ticks_usec(),"many":many,"marks":marks,"squad":game.b.recruits,"enemies":game.b.alive(),"view":str(game.get_viewport().get_visible_rect().size),
   "canvas":str(DisplayServer.window_get_size())}),Marshalls.raw_to_base64(frames))
 clear()

func clear():
 frames.clear()
 many=0
 marks=[]
 going=-1
 calm=0
 last=0

func mark(name:String):
 if page!=null: page.mark(name)
