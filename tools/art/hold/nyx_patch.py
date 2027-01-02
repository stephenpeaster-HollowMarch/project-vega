# nyx_patch.py KIT A|B NAME: her stand-in in the film kit, A fixed a little slanted, B follows the enemy her shot flies at
import sys
N,way,name=sys.argv[1:4]
def patch(p,pairs):
    s=open(p).read()
    for a,b in pairs: assert s.count(a)==1,(a[:70],s.count(a)); s=s.replace(a,b)
    open(p,'w').write(s)
code='''
const DOLL_WAY:="%s"
var doll:Dictionary={}
var doll_ink:={}
var aim_to:=20.0
var aim_now:=20.0
var aim_at:=-1.0
var aim_mid:=20.0 # the next enemy, seen from the middle of her: on which hip she must carry it
var hip_at:=-9.0
var aim_crowd:=20.0
var turning:=false # she is lifting it over
var dip:=0.0 # how far she goes down into her knees
var since_shot:=9.0
var hip_side:=1.0 # she carries it on the side where the enemies are
func doll_open():
 doll=JSON.parse_string(FileAccess.get_file_as_string("/tmp/claude-0/s/083671405296/scratchpad/stride3/%s/doll.json"))
 for m in doll.stand+doll.run+doll.back+doll.mid: doll_ink[m.file]=ImageTexture.create_from_image(Image.load_from_file(m.file))
var drawn_at:=0.0 # where the barrel in the picture points, in degrees on the glass
var tucked:=false # its open end is behind her
func doll_lay(m:Dictionary,mirrored:bool,kick:float):
 drawn_at=float(m.glass)*(-1 if mirrored else 1)
 tucked=m.glass< -15
 var unit:float=TALL/float(doll.tall)
 paint.set_shader_parameter("sheet",doll_ink[m.file])
 paint.set_shader_parameter("rect",Vector4(1 if mirrored else 0,0,-1 if mirrored else 1,1))
 paint.set_shader_parameter("box",Vector4((-(m.x+m.w) if mirrored else m.x)*unit,-(m.y+m.h)*unit+aloft,m.w*unit,m.h*unit))
 paint.set_shader_parameter("plait",Vector4.ZERO)
 paint.set_shader_parameter("sway",Vector2(0,1-.030*kick-dip)) # each shot goes through her
 paint.set_shader_parameter("fine",3.0)
 paint.set_shader_parameter("glow",kick)
 var steep:=clampf(1-absf(float(m.glass))/40.0,0,1)*16.0 # drawn steeply the open end lies a little further along the barrel
 var along:=Vector2(sin(deg_to_rad(float(m.glass))),cos(deg_to_rad(float(m.glass))))*steep
 tip=Vector3((m.tip[0]+along.x)*unit*(-1 if mirrored else 1),(m.tip[1]+along.y)*unit+aloft,TIPS[who][0].z)
 shown=-1
func doll_aim(now:float):
 var dt:=clampf(now-aim_at,0,.1) if aim_at>=0 else 0.0
 aim_at=now
 # She turns to the enemy she hits next. When he stands clearly on her other side she changes hands; a few degrees across she manages without.
 var calm:=false
 var other:bool=aim_to*hip_side<-22.0 if state=="idle" else aim_mid*hip_side<-9.0
 # The cannon goes across in front of her, and only when the next shot is not due before she is through.
 # Down into her knees, up over her head, caught on the other hip: key pictures, and the time sits before and after them (Wren, Relay 1427).
 across=.36
 if other and not turning and now-hip_at>.8 and since_shot>=.06: # no shot of her own leaves while she lifts it: her soldiers go on firing
  hip_at=now
  turning=true
 if turning and now-hip_at>=across*.53:
  hip_side=-hip_side
  turning=false
 var p:=(now-hip_at)/across
 dip=0.0 if p<0 or p>1.5 else .075*sin(PI*p/.24) if p<.24 else .085*sin(PI*clampf((p-.76)/.55,0,1)) if p>.76 else 0.0
 if since_shot<.10: return # the shot is still leaving, nothing moves
 aim_now=move_toward(aim_now,aim_to,dt*240.0)
func hands_change()->bool: return aim_at>=hip_at and aim_at-hip_at<across
var held:=-1.0 # the direction of the drawing she runs with: it changes only when another one fits clearly better
var across:=.17
func doll_across(now:float,at:int,kick:float)->bool:
 if now-hip_at<0 or now-hip_at>=across: return false
 var p:=(now-hip_at)/across
 if p<.22 or p>=.78: return false # there she has it on her hip, on the old side and then on the new one
 var key:=0 if p<.32 or p>=.70 else 1 if p<.42 or p>=.62 else 2
 var side:=hip_side
 var kind:="stand" if state=="idle" or at<0 else "run" if (side>0)!=state.begins_with("left") else "back"
 for m in doll.mid:
  if m.kind==kind and int(m.n)==key and int(m.k)==maxi(at,0):
   doll_lay(m,side<0,kick)
   return true
 return false
func doll_stand(now:float,kick:float)->bool:
 if doll.is_empty(): doll_open()
 doll_aim(now)
 aloft=0.0
 if doll_across(now,-1,kick): return true
 var best:Dictionary=doll.stand[6]
 var at:=clampf(aim_now*hip_side,-14,60)
 for m in doll.stand: if absf(m.glass-at)<absf(best.glass-at): best=m
 doll_lay(best,hip_side<0,kick)
 return true
func doll_run(now:float,kick:float)->bool:
 if doll.is_empty(): doll_open()
 if state.ends_with("_out") and since>.07: return doll_stand(now,kick)
 doll_aim(now)
 # which way she runs and on which hip she carries it: the enemies decide the hip
 var left:=state.begins_with("left")
 aloft=flying(since+NYX_RUNS_FROM) if state in ["right","left"] else 0.0
 var at:=int(fposmod(stride_at(since+NYX_RUNS_FROM)*16.0/18.0,16)) if state in ["right","left"] else 7
 var ahead:=(hip_side>0)!=left # the weapon is on the side she runs to
 var book:Array=doll.run if ahead else doll.back
 var want:=clampf(aim_now*hip_side,-15,60)
 if doll_across(now,at,kick): return true
 var near:float=held
 var fits:=false
 for m in book: fits=fits or m.glass==held
 if not fits: near=book[0].glass
 for m in book: if absf(m.glass-want)<absf(near-want)-(3.0 if fits else 0.0): near=m.glass
 held=near
 var n:=0
 for m in book:
  if m.glass==near:
   if n==at: doll_lay(m,hip_side<0,kick)
   n+=1
 return true
'''%(way,name)
patch(N+'/stage/film.gd',[('func nyx_on(now:float,kick:float)->bool:\n',code+'func nyx_on(now:float,kick:float)->bool:\n if DOLL_WAY!="": return doll_run(now,kick)\n'),(' if stance_sheet==null: fetch_stance()\n',' if who=="nyx" and DOLL_WAY!="": return doll_stand(now,kick)\n if stance_sheet==null: fetch_stance()\n')])

# One target for both: her cannon and her own bolt. Which of them die is not touched.
patch(N+'/src/gunfire.gd',[("  var hit:=(0 if lead else serial)%mini(b.impact_count,Battle.MAX_TRACERS)\n","  var hit:=(0 if lead else serial)%mini(b.impact_count,Battle.MAX_TRACERS)\n  if lead and look_x<INF:\n   for k in mini(b.impact_count,Battle.MAX_TRACERS): if absf(Battle.enemy_x(b.impact_ids[k],true)-look_x)<absf(Battle.enemy_x(b.impact_ids[hit],true)-look_x): hit=k\n"),("func add(b,scene,muzzle:Vector3,delay:float,plasma:bool,lead:bool):\n","var look_x:=INF # the column she looks at\nfunc add(b,scene,muzzle:Vector3,delay:float,plasma:bool,lead:bool):\n")])

# While she lifts it over no shot of her own is seen: the hook is there already, for Vega.
patch(N+'/stage/bridge.gd',[("func holds_fire(pilot:int)->bool: return ","func holds_fire(pilot:int)->bool: return pilot==Battle.Hero.NYX and nyx_film!=null and nyx_film.hands_change() or ")])
