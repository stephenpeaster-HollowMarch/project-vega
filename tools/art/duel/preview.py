# The Time Crisis scene as a moving preview: still key pictures, live targets, sound.
import numpy as np, math, random, subprocess, sys, os
from PIL import Image, ImageDraw, ImageFont
from multiprocessing import Pool
S='/tmp/claude-0/s/083671405296/scratchpad'; R='/home/user/project-vega'; W,H,FPS=540,960,30
D=S+'/tcart/'; OUT=D+'fr'
K={i:Image.open(D+'k%s.jpg'%i).convert('RGB') for i in (1,2,3,4,5)}; K[0]=Image.open(D+'k0.jpg').convert('RGB')
sheet=Image.open(R+'/tools/bridge3d/spots.png').convert('RGBA'); CELL=[sheet.crop((512*(i%2),512*(i//2),512*(i%2)+512,512*(i//2)+512)) for i in range(4)]
FT=ImageFont.truetype(R+'/assets/arcade/pixel.ttf',34); FB=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',19)
def tint(im,c):
    a=np.asarray(im).astype(float); l=(a[...,:3]@[.3,.59,.11])/255; c=np.array(c)
    out=np.where(l[...,None]>.8,.35*c+165,np.where(l[...,None]>.4,c,c*.32)); return Image.fromarray(np.dstack([out.clip(0,255),a[...,3]]).astype('uint8'),'RGBA')
HUES=[None,(255,140,20),(255,48,34)]
ART={(k,h):(CELL[k] if HUES[h] is None else tint(CELL[k],HUES[h])) for k in (0,1) for h in range(3)}
# shot: picture, start, end, zoom from-to, centre from-to (in its own pixels), shake
SH=[(0,0,1.25,1.0,2.1,(240,497),(262,330),3),(1,1.25,4.05,1.02,1.24,(378,690),(378,600),7),(2,4.05,7.45,1.20,1.04,(378,600),(378,660),2),(3,7.45,9.75,1.02,1.22,(378,672),(330,700),3),
    (4,9.75,12.5,1.30,1.03,(330,760),(378,690),9),
    (3,13.3,15.6,1.02,1.22,(378,672),(330,700),3),(5,15.6,18.0,1.22,1.05,(378,650),(378,672),14)]
# target: shot, place, opens, lives, tapped at (None: missed), size
T=[(1,(309,818),1.75,2.2,2.55,1.0),(1,(617,378),2.35,2.2,3.35,1.0),
   (2,(200,372),4.55,2.4,5.25,1.0),(2,(372,522),5.15,2.4,6.0,1.0),(2,(528,776),5.75,2.4,6.75,1.0),
   (3,(200,680),7.75,1.9,9.0,1.45),(5,(200,680),13.6,1.75,None,1.45)]
END=18.0
def ease(u): u=max(0,min(1,u)); return u*u*(3-2*u)
def cam(i,t):
    p,a,b,z0,z1,c0,c1,sh=SH[i]; u=(t-a)/(b-a); e=ease(u); w,h=K[p].size; base=max(W/w,H/h); z=base*(z0+(z1-z0)*e)
    cx=c0[0]+(c1[0]-c0[0])*e; cy=c0[1]+(c1[1]-c0[1])*e
    for q in T:
        if q[0]==i and q[4] and 0<=t-q[4]<.3: sh+=9*(1-(t-q[4])/.3)
    if i in(1,): sh+=10*max(0,math.sin(t*9))**8
    if i in(4,6): sh+=26*math.exp(-(t-a)*4)
    r=random.Random(int(t*FPS)); cx+=r.uniform(-1,1)*sh; cy+=r.uniform(-1,1)*sh
    cx=min(max(cx,W/2/z),w-W/2/z); cy=min(max(cy,H/2/z),h-H/2/z); return p,z,cx,cy
def put(im,art,x,y,size,ang=0,al=1.0):
    s=max(2,int(size)); a=art.resize((s,s),Image.LANCZOS)
    if ang: a=a.rotate(ang,resample=Image.BICUBIC)
    if al<1: a.putalpha(a.getchannel('A').point(lambda v:int(v*al)))
    im.alpha_composite(a,(0,0)) if False else im.paste(a,(int(x-s/2),int(y-s/2)),a)
def frame(n):
    t=n/FPS; i=next((k for k,s in enumerate(SH) if s[1]<=t<s[2]),None)
    im=Image.new('RGB',(W,H),(8,10,20)); d=ImageDraw.Draw(im)
    if i is None:
        for k,s in enumerate(['ONE MISSED:']): d.text((W/2,H/2),s,font=FT,fill=(255,214,80),anchor='mm')
        im.save(OUT+'/%04d.jpg'%n,quality=93); return
    p,z,cx,cy=cam(i,t); src=K[p]
    im=src.transform((W,H),Image.AFFINE,(1/z,0,cx-W/2/z,0,1/z,cy-H/2/z),Image.BICUBIC).convert('RGB')
    at=lambda q:((q[0]-cx)*z+W/2,(q[1]-cy)*z+H/2)
    # what is broken stays broken
    for q in T:
        if q[0]!=i: continue
        x,y=at(q[1]); size=118*q[5]; opens,life,tap=q[2],q[3],q[4]; age=t-opens
        if tap and t>=tap:
            h=t-tap; put(im,CELL[2],x,y,size*(.7+.3*min(1,h/.1)),q[1][0]%90)
            if h<.09:                      # her tracers come up from where she stands
                dr=ImageDraw.Draw(im); r=random.Random(int(tap*97))
                for k in range(5):
                    sx,sy=W*.5+r.uniform(-60,60),H+40; u=min(1,h/.09+.35-.05*k); v=max(0,u-.42)
                    a=(sx+(x-sx)*v,sy+(y-sy)*v); b=(sx+(x-sx)*u,sy+(y-sy)*u); dr.line([a,b],fill=(110,50,10),width=9); dr.line([a,b],fill=(255,190,50),width=6); dr.line([a,b],fill=(255,250,215),width=3)
            if h<.42:
                put(im,CELL[3],x,y,size*(1.2+2.6*min(1,h/.12)),h*40,1-max(0,(h-.18)/.24))
                r=random.Random(int(tap*31)); dr=ImageDraw.Draw(im)
                for k in range(16):
                    g=r.uniform(0,6.28); v=r.uniform(260,760); L=v*h; x2,y2=x+math.cos(g)*L,y+math.sin(g)*L+500*h*h; s=r.uniform(4,12)*(1-h/.42)
                    c=[(200,52,58),(255,196,60),(70,64,74)][k%3]; pts=[(x2+math.cos(g*3+j*2.2)*s,y2+math.sin(g*3+j*2.2)*s) for j in range(3)]; dr.polygon(pts,fill=c,outline=(40,16,14))
            if h<.12: put(im,CELL[1],x,y,size*(1.1+6*h),0,1-h/.12)
        elif age>=0 and age<life+.25:
            left=1-age/life; hue=0 if left>.5 else 1 if left>.25 else 2; grow=1+2.0*(1-min(1,age/.28))**2; late=max(0,age-life)/.25; al=min(1,age/.08)*(1-late); beat=1+.05*math.sin(t*16)
            put(im,ART[(0,hue)],x,y,size*grow*beat,math.sin(t*3)*12,al)
            if age>.2: put(im,ART[(1,hue)],x,y,size*(.62+1.25*max(0,left)),0,al)
        if tap and -.16<t-tap<.14:         # the thumb
            dr=ImageDraw.Draw(im,'RGBA'); k=1-abs(t-tap)/.16; dr.ellipse((x-34,y-34,x+34,y+34),fill=(255,255,255,int(120*max(0,k))),outline=(255,255,255,int(230*max(0,k))),width=4)
    a=np.asarray(im).astype(float)
    # flashes hide the cuts
    f=0
    for c in (1.25,4.05,7.45,9.75,15.6): f=max(f,1-(t-c)/.22 if t>=c else 0 if t<c-.07 else 1-(c-t)/.07)
    col=np.array([255,250,232.]); 
    if i==6: a=a*np.array([1.06,.80,.80]); col=np.array([255,214,200.])
    a=a*(1-max(0,min(1,f)))+col*max(0,min(1,f)); im=Image.fromarray(a.clip(0,255).astype('uint8')); d=ImageDraw.Draw(im)
    cap={0:'IN THE FIGHT',1:'1  THE CHARGE',2:'2  THE LEAP',3:'3  THE BLOW',4:'ALL HIT',5:'SAME BLOW, ONE MISSED',6:'IT LANDS: ALWAYS ONE LIFE'}[i]
    d.text((W/2,30),cap,font=FB,fill='white',anchor='mm',stroke_width=4,stroke_fill='black')
    if i==6 and t>15.9: d.text((W/2,H*.80),'-1 LIFE',font=ImageFont.truetype(R+'/assets/arcade/pixel.ttf',64),fill=(255,255,255),anchor='mm',stroke_width=6,stroke_fill=(120,0,10))
    im.save(OUT+'/%04d.jpg'%n,quality=93)
CUES=[(0,'m_boss',-13,0,1.0),(.05,'warning',-6,0,1),(.15,'dread_over',-2,0,1),(.6,'zoom_in',-5,0,1),(1.3,'d_charge',-5,0,1),(1.55,'stomp',-3,0,1),(2.25,'stomp',-4,0,1),(2.95,'stomp',-3,0,1),(3.6,'stomp',-2,0,1),(4.0,'d_blast',-4,0,1),(4.2,'heartbeat',0,0,1),(7.4,'d_blast',-4,0,1),(7.5,'heartbeat',1,0,1),(9.0,'wall_down',-2,0,1),(9.72,'d_blast',-1,0,1),(9.8,'d_fall',0,0,1),(10.3,'stomp',0,0,1),(10.5,'cheering',-9,0,1),(13.3,'heartbeat',1,0,1),(15.35,'warning',-4,0,1),(15.6,'boom',2,0,1),(15.62,'wall_down',0,0,1),(15.65,'hurt',-1,0,1),(15.7,'d_blast',-2,0,1)]
for q in T:
    CUES.append((q[2],'lock',-7,0,1))
    if q[4]: CUES+=[(q[4],'cannons',-7,0,.35),(q[4]+.05,'crunch',0,0,1),(q[4]+.05,'step%d'%(1+[2.55,3.35,5.25,6.0,6.75,9.0].index(q[4])),-4,0,1),(q[4]+.05,'slap',-6,0,1)]
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True); [os.remove(OUT+'/'+f) for f in os.listdir(OUT)]
    with Pool(4) as p: p.map(frame,range(int(END*FPS)),chunksize=8)
    SR=44100; mix=np.zeros((int(END*SR),2))
    for at,name,db,_,part in CUES:
        raw=subprocess.run(['ffmpeg','-loglevel','error','-i',R+'/assets/audio/'+name+'.ogg','-f','f32le','-ac','2','-ar',str(SR),'-'],capture_output=True).stdout
        x=np.frombuffer(raw,'<f4').reshape(-1,2).astype(float); x=x[:int(len(x)*part)] if part<1 else x; o=int(at*SR); x=x[:len(mix)-o].copy(); fade=min(len(x),1500); x[-fade:]*=np.linspace(1,0,fade)[:,None]; mix[o:o+len(x)]+=x*10**(db/20)
        if name=='m_boss': tt=np.arange(len(mix))/SR; low=np.interp(tt,[0,1.2,1.4,9.6,9.9,12.5,12.6,15.5,15.7,18],[1,1,.35,.35,1,1,.35,.35,.8,.8]); mix*=low[:,None]
    mix=np.tanh(mix*.9); import wave
    with wave.open(D+'a.wav','wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((mix*32000).astype('<i2').tobytes())
    subprocess.run(['ffmpeg','-loglevel','error','-y','-framerate',str(FPS),'-i',OUT+'/%04d.jpg','-i',D+'a.wav','-c:v','libx264','-preset','fast','-crf','23','-pix_fmt','yuv420p','-c:a','aac','-b:a','160k','-shortest','-movflags','+faststart',S+'/shots/time-crisis-preview.mp4'],check=True)
