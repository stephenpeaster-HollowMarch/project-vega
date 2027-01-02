import sys,glob,os,subprocess,shutil
from PIL import Image,ImageDraw,ImageFont
OUT=sys.argv[1]; names=[('today','TODAY',(255,214,90)),('WB','NEW: AIMED UP THE ROAD',(140,255,170))]
L=[sorted(glob.glob('/dev/shm/shots/doll_%s/*.jpg'%n)) for n,_,_ in names]; N=min(map(len,L)); D='/dev/shm/duo_vega'; shutil.rmtree(D,ignore_errors=True); os.makedirs(D); F=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',21); n=0
def show(k,hold,note):
    global n
    o=Image.new('RGB',(968,840),(8,10,22)); d=ImageDraw.Draw(o)
    for i,(_,t,c) in enumerate(names):
        a=Image.open(L[i][k]); o.paste(a.crop((110,215,610,1075)).resize((480,826),Image.LANCZOS).crop((0,0,480,792)),(i*488,44)); w=d.textlength(t,font=F); d.text((i*488+240-w/2,10),t,font=F,fill=c)
    if note: w=d.textlength(note,font=F); d.rectangle((484-w/2-10,800,484+w/2+10,832),fill=(8,10,22)); d.text((484-w/2,804),note,font=F,fill=(255,255,255))
    for _ in range(hold): o.save(D+'/%04d.jpg'%n,quality=94); n+=1
for k in range(0,N): show(k,1,'')
for k in range(4,N): show(k,2,'HALF SPEED')
r=int(2.8e6*8/(n/30)/1000); subprocess.run(['ffmpeg','-y','-v','error','-framerate','30','-i',D+'/%04d.jpg','-c:v','libx264','-preset','medium','-b:v',f'{r}k','-maxrate',f'{r*2}k','-bufsize',f'{r*2}k','-pix_fmt','yuv420p','-movflags','+faststart',OUT],check=True)
os.makedirs('/dev/shm/rev_vega',exist_ok=True); [os.remove(f) for f in glob.glob('/dev/shm/rev_vega/*')]
for m,s in enumerate(range(0,N,12)):
    o=Image.new('RGB',(4*460,3*400))
    for j in range(12):
        if s+j<N: o.paste(Image.open(D+'/%04d.jpg'%(s+j)).resize((456,396)),((j%4)*460,(j//4)*400)); ImageDraw.Draw(o).text(((j%4)*460+4,(j//4)*400+4),str(s+j),fill=(255,255,0))
    o.save('/dev/shm/rev_vega/sheet_%02d.jpg'%m,quality=90)
print(N,n,'pictures',round(n/30,1),'s',os.path.getsize(OUT))
