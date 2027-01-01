# go.sh [all]: key poses, with all: every picture too
S=/tmp/claude-0/s/083671405296/scratchpad; cd $S/kit; cp $S/a3/*.gd VisA/tests/; export XDG_DATA_HOME=$S/ha XDG_CONFIG_HOME=$S/ha XDG_CACHE_HOME=$S/ha OUT=$S/a3/out; G=$S/godot/Godot_v4.7.2-stable_linux.x86_64
rm -rf $S/a3/out; timeout 170 xvfb-run -a -s "-screen 0 700x700x24" $G --path VisA --audio-driver Dummy --resolution 480x480 -s tests/sheet.gd -- $1 2>&1 | grep "^done\|SCRIPT\|at: .*res:\|Parse" | head
python3 -I - <<'P'
from PIL import Image,ImageDraw
S='/tmp/claude-0/s/083671405296/scratchpad/a3/'
N=["stance","sink","wound up","hips first","blade passes","contact","over-swing","caught","push up","stance"]
import glob
T=len(glob.glob(S+'out/k*.png')); N+=['']*9; W=5 if T<=10 else 7
o=Image.new('RGB',(W*380,2*380)); d=ImageDraw.Draw(o)
for i in range(T):
    im=Image.open(S+'out/k%d.png'%i).convert('RGB').resize((378,378)); o.paste(im,(i%W*380,i//W*380)); d.text((i%W*380+6,i//W*380+6),'K%d %s'%(i,N[i]),fill=(180,0,0))
o.save(S+'keys.jpg',quality=90)
P
