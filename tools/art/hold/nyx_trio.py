import fcntl as _f,sys as _s
_l=open('/dev/shm/nyxfilm_B.lock','a')
try: _f.flock(_l,_f.LOCK_EX|_f.LOCK_NB)
except OSError: _s.exit('STILL FILMING: a film is cut only from finished pictures')
import sys,glob,os,subprocess,shutil
from PIL import Image,ImageDraw,ImageFont
OUT=sys.argv[1]; names=[('today','TODAY',(255,214,90)),('B','NEW: SHE AIMS AT THE ENEMY',(140,255,170))]
L=[sorted(glob.glob('/dev/shm/shots/nyx_%s/*.jpg'%n)) for n,_,_ in names]; N=min(map(len,L)); D='/dev/shm/duo_nyx'; shutil.rmtree(D,ignore_errors=True); os.makedirs(D); F=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',21); n=0
def show(k,hold,note):
    global n
    o=Image.new('RGB',(932,760),(8,10,22)); d=ImageDraw.Draw(o)
    for i,(_,t,c) in enumerate(names):
        a=Image.open(L[i][k]); o.paste(a.crop((60,300,660,1160)).resize((462,662),Image.LANCZOS),(i*470,44)); w=d.textlength(t,font=F); d.text((i*470+231-w/2,10),t,font=F,fill=c)
    note=(note+'   ' if note else '')+'new: a rough 3D stand-in, nothing is drawn yet'; w=d.textlength(note,font=F); d.text((466-w/2,722),note,font=F,fill=(255,255,255))
    for _ in range(hold): o.save(D+'/%04d.jpg'%n,quality=94); n+=1
for k in range(0,N): show(k,1,'')
for k in range(4,N): show(k,2,'HALF SPEED')
r=int(2.85e6*8/(n/30)/1000); subprocess.run(['ffmpeg','-y','-v','error','-framerate','30','-i',D+'/%04d.jpg','-c:v','libx264','-preset','medium','-b:v',f'{r}k','-maxrate',f'{r*2}k','-bufsize',f'{r*2}k','-pix_fmt','yuv420p','-movflags','+faststart',OUT],check=True)
os.makedirs('/dev/shm/rev_nyx',exist_ok=True); [os.remove(f) for f in glob.glob('/dev/shm/rev_nyx/*')]
for m,s in enumerate(range(0,N,9)):
    o=Image.new('RGB',(3*538,3*438))
    for j in range(9):
        if s+j<N: o.paste(Image.open(D+'/%04d.jpg'%(s+j)).resize((534,436)),((j%3)*538,(j//3)*438))
    o.save('/dev/shm/rev_nyx/sheet_%02d.jpg'%m,quality=90)
print(N,n,'pictures',round(n/30,1),'s',os.path.getsize(OUT))
