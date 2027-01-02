# dollrun.sh today|A|B : Vega on the real bridge, right and left -> /dev/shm/shots/doll_<name>
S=/tmp/claude-0/s/083671405296/scratchpad; P=/home/user/project-vega; N=/dev/shm/kit/Doll_$1; mkdir -p $N; cd /dev/shm/kit
[ -f $N/project.godot ] || cp -r PodLook/. $N/
cp $P/src/*.gd $N/src/; cp $P/tools/bridge3d/*.gd $P/tools/bridge3d/*.gdshader $P/tools/bridge3d/*.gdshaderinc $P/tools/bridge3d/*.json $N/stage/; cp $S/dc/vegarun3.gd $N/tests/
if [ $1 != today ]; then cp $S/stride3/$1/vega_run.json $N/stage/vega_run.json; python3 - $N $S/stride3/$1 <<'P'
import sys
p=sys.argv[1]+'/stage/film.gd'; s=open(p).read()
def rep(a,b):
    global s
    assert s.count(a)==1,(a[:60],s.count(a)); s=s.replace(a,b)
rep(' var key:="%s_%d"%[name,index]\n',' var key:="%s_%d"%[name,index]\n if name=="run" and who=="vega" and not rows.has(key): rows[key]=ImageTexture.create_from_image(Image.load_from_file("'+sys.argv[2]+'/vega_run_%d.png"%index))\n')
rep('var at:=fposmod(since*STRIDE*.5,many)','var at:=fposmod(since*STRIDE*.5*many/8.0,many)')
i=s.index('const STEPS:={'); j=s.index('}',i)+1
s=s[:i]+'const STEPS:={"right_in":[["right",13],["right",14],["right",15]],"right_out":[["right",1],["right",2],[],[]],"left_in":[["left",5],["left",6],["left",7]],"left_out":[["left",9],["left",10],[],[]]}'+s[j:]
if sys.argv[2].rsplit("/",1)[-1][0]=="W": s=s.replace('"left_in":[["left",5],["left",6],["left",7]],"left_out":[["left",9],["left",10],[],[]]','"left_in":[["left",13],["left",14],["left",15]],"left_out":[["left",1],["left",2],[],[]]') # MIRRORED
open(p,'w').write(s)
# Her own tracer leaves along the barrel (two fresh looks, January 2: shots flew up to 150 degrees off it). Who is hit is not touched.
g=sys.argv[1]+'/src/gunfire.gd'; s=open(g).read(); up={'WA':39.0,'WB':55.0}.get(sys.argv[2].rsplit('/',1)[-1],0.0)
if up:
    rep("func goal(b,scene,muzzle:Vector3,lead:bool)->Vector2:\n","""func goal(b,scene,muzzle:Vector3,lead:bool)->Vector2:
 var to:=goal_of(b,scene,muzzle,lead)
 var how:String=scene.film.state if scene.film else "idle"
 if not lead or b.hero!=Battle.Hero.VEGA or not (how.begins_with("right") or how.begins_with("left")): return to
 var from:Vector2=scene.on_glass(muzzle)
 var barrel:=Vector2(cos(deg_to_rad(%s))*(1 if how.begins_with("right") else -1),-sin(deg_to_rad(%s)))
 var best:float=absf(barrel.angle_to(to-from))
 for k in mini(b.impact_count,Battle.MAX_TRACERS):
  var him:Vector2=scene.enemy_screen(Battle.enemy_x(b.impact_ids[k],true),b.impact_y[k])
  if absf(barrel.angle_to(him-from))<best:
   best=absf(barrel.angle_to(him-from))
   to=him
 # He is seen to be hit by it: the one nearest to where the barrel points, and it leaves the cannon at most fifty degrees off it (today up to 145).
 var off:=barrel.angle_to(to-from)
 return to if absf(off)<.87 else from+barrel.rotated(signf(off)*.87)*maxf(160.0,(to-from).length())

func goal_of(b,scene,muzzle:Vector3,lead:bool)->Vector2:
"""%(up,up))
    open(g,'w').write(s)
P
fi
[ -d $N/.godot/imported ] || { echo "NOT IMPORTED: run kit/setup.sh first"; exit 1; } # IMPORTED
G=$S/godot/Godot_v4.7.2-stable_linux.x86_64; export XDG_DATA_HOME=/dev/shm/hd$1 XDG_CONFIG_HOME=/dev/shm/hd$1 XDG_CACHE_HOME=/dev/shm/hd$1; rm -rf /dev/shm/shots/doll_$1
OUT=/dev/shm/shots/doll_$1 timeout -s KILL 400 xvfb-run -a -s "-screen 0 800x1300x24" $G --path $N --audio-driver Dummy --fixed-fps 60 --resolution 720x1280 -s tests/vegarun3.gd 2>&1 | grep "^done\|SCRIPT\|SHADER\|ERROR\|at: .*res:" | head -12; echo end
