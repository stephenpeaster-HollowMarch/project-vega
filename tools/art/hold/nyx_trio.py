import sys,glob,os,subprocess,shutil
from PIL import Image,ImageDraw,ImageFont
OUT=sys.argv[1]; names=[('today','TODAY',(255,214,90)),('B','1: LIVELY',(140,255,170)),('C','2: CALMER',(140,220,255))]
L=[sorted(glob.glob('/dev/shm/shots/nyx_%s/*.jpg'%n)) for n,_,_ in names]; N=min(map(len,L)); D='/dev/shm/duo_nyx'; shutil.rmtree(D,ignore_errors=True); os.makedirs(D); F=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',21); n=0
def show(k,hold,note):
    global n
    o=Image.new('RGB',(1212,668),(8,10,22)); d=ImageDraw.Draw(o)
    for i,(_,t,c) in enumerate(names):
        a=Image.open(L[i][k]); o.paste(a.crop((60,300,660,1160)).resize((400,573),Image.LANCZOS),(i*406,44)); w=d.textlength(t,font=F); d.text((i*406+200-w/2,10),t,font=F,fill=c)
    note=(note+'   ' if note else '')+'1 and 2: a rough 3D stand-in, nothing is drawn yet'; w=d.textlength(note,font=F); d.text((606-w/2,628),note,font=F,fill=(255,255,255))
    for _ in range(hold): o.save(D+'/%04d.jpg'%n,quality=94); n+=1
for k in range(0,N): show(k,1,'')
for k in range(4,N): show(k,2,'HALF SPEED')
r=int(2.5e6*8/(n/30)/1000); subprocess.run(['ffmpeg','-y','-v','error','-framerate','30','-i',D+'/%04d.jpg','-c:v','libx264','-preset','medium','-b:v',f'{r}k','-maxrate',f'{r*2}k','-bufsize',f'{r*2}k','-pix_fmt','yuv420p','-movflags','+faststart',OUT],check=True)
os.makedirs('/dev/shm/rev_nyx',exist_ok=True); [os.remove(f) for f in glob.glob('/dev/shm/rev_nyx/*')]
for m,s in enumerate(range(0,N,9)):
    o=Image.new('RGB',(3*796,3*438))
    for j in range(9):
        if s+j<N: o.paste(Image.open(D+'/%04d.jpg'%(s+j)).resize((792,436)),((j%3)*796,(j//3)*438))
    o.save('/dev/shm/rev_nyx/sheet_%02d.jpg'%m,quality=90)
print(N,n,'pictures',round(n/30,1),'s',os.path.getsize(OUT))
