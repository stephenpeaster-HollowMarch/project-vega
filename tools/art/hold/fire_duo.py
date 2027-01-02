import fcntl as _f,sys as _s
_l=open('/dev/shm/firelook_1.lock','a')
try: _f.flock(_l,_f.LOCK_EX|_f.LOCK_NB)
except OSError: _s.exit('STILL FILMING: a film is cut only from finished pictures')
# fire_duo.py OUT: the fire today beside new, full speed and then half -> OUT and /dev/shm/rev_fire
import sys,glob,os,subprocess,shutil
from PIL import Image,ImageDraw,ImageFont
OUT=sys.argv[1]; names=[('0','TODAY',(255,214,90)),('1','NEW: THE FIRE HITS IT',(140,255,170))]
L=[sorted(glob.glob('/dev/shm/shots/fire%s/*.jpg'%n)) for n,_,_ in names]; A=int(sys.argv[2]) if len(sys.argv)>2 else 0; L=[l[A:] for l in L]; N=min(map(len,L)); D='/dev/shm/duo_fire'; shutil.rmtree(D,ignore_errors=True); os.makedirs(D)
F=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',22); n=0
def show(k,hold,note):
    global n
    o=Image.new('RGB',(932,800),(8,10,22)); d=ImageDraw.Draw(o)
    for i,(_,t,c) in enumerate(names):
        a=Image.open(L[i][k]); W,H=a.size; o.paste(a.crop((0,int(H*.06),W,int(H*.06)+int(W*720/462))).resize((462,720),Image.LANCZOS),(i*470,40)); w=d.textlength(t,font=F); d.text((i*470+231-w/2,8),t,font=F,fill=c)
    if note: w=d.textlength(note,font=F); d.text((466-w/2,768),note,font=F,fill=(255,255,255))
    for _ in range(hold): o.save(D+'/%04d.jpg'%n,quality=94); n+=1
for k in range(N): show(k,1,'')
for k in range(N): show(k,2,'HALF SPEED')
r=int(2.85e6*8/(n/30)/1000); subprocess.run(['ffmpeg','-y','-v','error','-framerate','30','-i',D+'/%04d.jpg','-c:v','libx264','-preset','medium','-b:v',f'{r}k','-maxrate',f'{r*2}k','-bufsize',f'{r*2}k','-pix_fmt','yuv420p','-movflags','+faststart',OUT],check=True)
R='/dev/shm/rev_fire'; os.makedirs(R,exist_ok=True); [os.remove(f) for f in glob.glob(R+'/*') if os.path.isfile(f)]
for m,s in enumerate(range(0,N,12)):
    o=Image.new('RGB',(4*470,3*404))
    for j in range(12):
        if s+j<N: o.paste(Image.open(D+'/%04d.jpg'%(s+j)).resize((466,400)),((j%4)*470,(j//4)*404)); ImageDraw.Draw(o).text(((j%4)*470+4,(j//4)*404+380),str(A+s+j),fill=(255,255,0))
    o.save(R+'/sheet_%02d.jpg'%m,quality=90)
print(N,n,'pictures',round(n/30,1),'s',os.path.getsize(OUT))
