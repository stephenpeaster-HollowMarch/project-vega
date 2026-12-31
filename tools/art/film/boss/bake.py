import cv2, numpy as np, subprocess, sys, json
from multiprocessing import Pool
D='/tmp/claude-0/s/083671405296/scratchpad/ideas/p2/'; OUT='/home/user/project-vega/tools/bridge3d/'; P=200; Q=.85; QV='4'
SRC={**{p:(1.0,384,711) for p in ('p1','p2','p3','idle','run')},'p4':(1/.72,405,738.75),'sweep1':(1/.89,435,710.25),'sweep2':(1/.89,435,710.25),'chop1':(.75/.71,360,994),'chop2':(.75/.71,360,994),**{p:(1/.877,568.9,697.8) for p in ('lunge1','lunge3')},'lunge2':(1/.684,556.6,562.1)}
def run(p,a,b,speed): n=max(1,int(round(abs(b-a)/speed))); return [(p,int(round(a+(b-a)*k/n))) for k in range(n)]
still=lambda p,i,n:[(p,i)]*n
C={'rise':run('p1',14,74,1.3)+run('p1',74,106,1)+still('p1',106,58)+run('p2',0,60,1.35)+run('p2',60,106,1.1)+run('p3',0,40,1.1)+run('p3',40,106,.9)+run('p4',2,38,1.5),
 'wait':[('idle',i) for i in range(106)],
 'chop':run('chop1',12,62,1.9)+run('chop2',28,44,1.6)+run('chop2',44,70,1)+run('chop2',70,28,3.5)+run('chop1',62,12,3.2),
 # 28 to draw back, 3 to hold, 14 for the swing, then he holds it and gets up again.
 'sweep':run('lunge1',10,60,1.8)+still('lunge2',2,3)+run('lunge2',6,56,3.6)+run('lunge2',56,61,1)+run('lunge3',8,82,2.4),
 'charge':run('run',0,106,1.15)}
HD=False # armed.py: the same pictures twice as large and sharp, from hd.py, swing.py and kneel.py
def load(j):
    p,i=j; x=cv2.imread(D+f'done/{p}/{i:03d}.png',-1) if not HD else cv2.imread(D+f'done_hd/{p}/{i:03d}.png',-1); assert x is not None,j; return x
at=lambda p,i: SRC.at(p,i) if hasattr(SRC,'at') else SRC[p] # armed.py: his size may change within one film
def bounds(j):
    p,i=j; a=load(j)[...,3]; f,fx,fy=at(p,i); y=np.where((a>24).any(1))[0]; x=np.where((a>24).any(0))[0]; k=1+HD; return ((x[0]/k-P-fx)*f,(y[0]/k-P-fy)*f,((x[-1]+1)/k-P-fx)*f,((y[-1]+1)/k-P-fy)*f)
def fill(rgb,a):
    m=(a>.95).astype(np.float32); c=rgb*m[...,None]; out=np.zeros_like(rgb); left=np.ones(a.shape,np.float32)
    for s in (2,6,20,70):
        w=cv2.GaussianBlur(m,(0,0),s); v=cv2.GaussianBlur(c,(0,0),s)/np.maximum(w,1e-4)[...,None]; k=np.clip(w*30,0,1)*left; out+=v*k[...,None]; left-=k
    out+=left[...,None]*np.array([20,20,60.]); return rgb*a[...,None]+out*(1-a[...,None])
def frame(j):
    (p,i),L,T,W,H=j; x=load((p,i)).astype(np.float32); f,fx,fy=at(p,i); a=x[...,3:]/255; x=np.dstack([x[...,:3]*a,a]); s=f*Q; k=1+HD
    M=np.float32([[s/k,0,-L*Q-(P+fx)*s],[0,s/k,-T*Q-(P+fy)*s]]); o=cv2.warpAffine(x,M,(W,H),flags=cv2.INTER_AREA if s/k<1 else cv2.INTER_CUBIC); a=o[...,3].clip(0,1); rgb=(o[...,:3]/np.maximum(a,.02)[...,None]).clip(0,255)
    rgb=rgb+(rgb-cv2.GaussianBlur(rgb,(0,0),1.1))*(.12 if HD else .35 if p!='p4' else .8); a=np.clip((a-.06)/.88,0,1); r=fill(rgb.clip(0,255),a).clip(0,255).astype(np.uint8); out=np.zeros((H+H//2,W,3),np.uint8); out[:H]=r; out[H:,:W//2]=(cv2.resize(a,(W//2,H//2),interpolation=cv2.INTER_AREA)*255)[...,None]; return out.tobytes()
def make(n):
    J=C[n]
    with Pool(3) as Z:
        b=np.array(Z.map(bounds,sorted(set(J)))); L,T=b[:,0].min()-4,b[:,1].min()-4; R,B=b[:,2].max()+4,b[:,3].max()+4; W=int(np.ceil((R-L)*Q/32)*32); H=int(np.ceil((B-T)*Q/32)*32)
        w=subprocess.Popen(['ffmpeg','-y','-v','error','-f','rawvideo','-pix_fmt','bgr24','-s',f'{W}x{H+H//2}','-r','24','-i','-','-c:v','libtheora','-q:v',QV,'-g','24','-pix_fmt','yuv420p','-an',OUT+f'sword_{n}.ogv'],stdin=subprocess.PIPE)
        for f in Z.imap(frame,[(j,L,T,W,H) for j in J],chunksize=4): w.stdin.write(f)
        w.stdin.close(); w.wait()
    # everything against his height from sole to horn tip (635 px), feet at zero
    json.dump({'left':L/635,'top':-T/635,'wide':W/Q/635,'high':H/Q/635,'frames':len(J)},open(D+f'meta_{n}.json','w')); print(n,len(J),W,H)
if __name__=='__main__': make(sys.argv[1])
