#!/usr/bin/env python3
"""Follows the spots of the duel through every picture of the film. Points measured
by eye are the anchors, optical flow fills in what lies between, and the drift is
spread out so that every anchor is met exactly.
  track.py <folder of pictures> <out.json> [check.mp4]"""
import cv2, json, numpy as np, sys, subprocess, os
D=sys.argv[1]; N=len([f for f in os.listdir(D) if f.endswith('.jpg')]); G=lambda n: cv2.imread('%s/%03d.jpg'%(D,n))
gray={n:cv2.cvtColor(G(n),cv2.COLOR_BGR2GRAY) for n in range(1,N+1)}
diff=[0,0]+[float(np.abs(gray[n].astype(int)-gray[n-1]).mean()) for n in range(2,N+1)]
CUTS=[n for n in range(2,N+1) if diff[n]>28]; print('cuts before',CUTS)
A,B,C=3,98,194 # fast running reads like a cut too, so these are set by eye
SPOTS={
 'start':{'chest':{6:(240,330),20:(261,384),34:(261,384),46:(262,382),58:(236,375),72:(238,374),84:(265,364),90:(228,370),B-1:(277,391)},
          'shoulder':{6:(157,308),20:(185,322),34:(166,330),46:(185,322),58:(172,322),72:(191,330),78:(154,303),84:(142,290),90:(111,235),B-1:(62,268)}},
 'charge':{'collar':{104:(200,385),112:(195,385),122:(195,385),134:(200,385),146:(212,345),158:(208,318),170:(208,315),182:(205,305),192:(202,295)},
           'shoulder':{104:(270,300),112:(255,300),122:(270,300),134:(268,295),146:(278,275),158:(285,262),170:(290,265),182:(290,262),192:(285,260)},
           'knee':{104:(320,478),112:(320,470),134:(300,515),146:(322,462),158:(327,450),170:(343,450),182:(368,440),192:(372,435)}},
 'blow':{'chest':{195:(212,477),204:(228,474),214:(256,474),224:(279,474),234:(305,477),244:(322,475),254:(329,475),264:(336,475),276:(345,475),288:(348,475)},
         'stump':{204:(48,395),214:(40,400),224:(65,395),234:(85,395),244:(100,415),254:(105,415),264:(110,410),276:(125,420),288:(140,420)},
         'head':{195:(252,290),204:(252,290),214:(258,290),224:(263,290),234:(265,285),244:(268,280),254:(268,275),264:(272,275),276:(270,275),288:(275,275)}}}
RANGE={'start':(A,B-1),'charge':(B,C-1),'blow':(C,N)}
def flow(p,n,m,r=34):
    mask=np.zeros_like(gray[n]); cv2.circle(mask,(int(p[0]),int(p[1])),r,255,-1)
    q=cv2.goodFeaturesToTrack(gray[n],40,.01,4,mask=mask)
    if q is None: return p
    t,s,_=cv2.calcOpticalFlowPyrLK(gray[n],gray[m],q,None,winSize=(31,31),maxLevel=4); k=s.ravel()==1
    if k.sum()<4: return p
    return tuple(np.array(p)+np.median((t-q).reshape(-1,2)[k],axis=0))
out={'size':[480,848],'fps':24,'cuts':[A,B,C],'pictures':N,'spots':{}}
for shot,spots in SPOTS.items():
    a,b=RANGE[shot]; out['spots'][shot]={}
    for name,keys in spots.items():
        ks=sorted(k for k in keys if a<=k<=b); path={}
        for i,k in enumerate(ks):
            end=ks[i+1] if i+1<len(ks) else k; p=keys[k]; raw=[p]
            for n in range(k,end): p=flow(p,n,n+1); raw.append(p)
            if end>k:
                miss=np.array(keys[end])-np.array(raw[-1])
                for j,q in enumerate(raw): path[k+j]=np.array(q)+miss*j/(end-k)
            else: path[k]=np.array(p)
        for n in range(a,b+1): path.setdefault(n,path[ks[0]] if n<ks[0] else path[ks[-1]])
        P=np.array([path[n] for n in range(a,b+1)]); K=np.array([1,2,3,2,1])/9; Q=np.pad(P,((2,2),(0,0)),'edge'); P=np.stack([np.convolve(Q[:,i],K,'valid') for i in (0,1)],1)
        out['spots'][shot][name]=[[round(float(x)/480,4),round(float(y)/848,4)] for x,y in P]
json.dump(out,open(sys.argv[2],'w'),separators=(',',':')); 
# The same for the game: whole thousandths of the picture, x and y in turn.
gd='extends RefCounted\n\n# Made by tools/art/duel/track.py. Where each spot of his body is in every picture of the film.\nconst RATE:=%d.0\nconst SHAPE:=Vector2(%d,%d)\nconst AT:={\n'%(out['fps'],*out['size'])
gd+=',\n'.join(' "%s":{'%s+',\n  '.join('"%s":[%s]'%(n,','.join('%d,%d'%(round(x*1000),round(y*1000)) for x,y in p)) for n,p in q.items())+'}' for s,q in out['spots'].items())+'}\n'
open('src/duel_path.gd','w').write(gd); print(os.path.getsize(sys.argv[2]),'bytes')
if len(sys.argv)>3:
    w=subprocess.Popen(['ffmpeg','-loglevel','error','-y','-f','rawvideo','-pix_fmt','bgr24','-s','480x848','-r','24','-i','-','-c:v','libx264','-pix_fmt','yuv420p','-crf','24',sys.argv[3]],stdin=subprocess.PIPE)
    for n in range(A,N+1):
        im=G(n); shot=next(s for s,(a,b) in RANGE.items() if a<=n<=b)
        for name,path in out['spots'][shot].items():
            x,y=path[n-RANGE[shot][0]]; c=(int(x*480),int(y*848)); cv2.circle(im,c,34,(0,0,0),7); cv2.circle(im,c,34,(60,210,255),4); cv2.putText(im,name,(c[0]-26,c[1]-42),0,.5,(255,255,255),2)
        w.stdin.write(im.tobytes())
    w.stdin.close(); w.wait()
