# How far has it turned in every picture of the film?
import cv2, numpy as np, glob, sys, json
S='work/turn/'
out={}
for n in sys.argv[1:]:
    F=[cv2.imread(f) for f in sorted(glob.glob(S+f'f_{n}/*.png'))]; k=(255,0,200) if False else None
    def key(a):
        b,g,r=[a[...,i].astype(int) for i in range(3)]; return ((np.minimum(r,b)-g)<60) if n=='capsule' else ((g-np.maximum(r,b))<40)
    m=key(F[0]); ys,xs=np.where(m); y0,y1=ys.min(),ys.max(); H=y1-y0
    band=dict(barrel=(.25,.95),vault=(.15,.9),capsule=(.80,.97),bomb=(.74,.95),heart=(.80,.97),orb=(.74,.97))[n]; a,b=int(y0+band[0]*H),int(y0+band[1]*H)
    xs=np.where(m[a:b].any(0))[0]; c=(xs.min()+xs.max())/2; R=(xs.max()-xs.min())/2*(.92 if n in('barrel','vault') else 1)
    dis=cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM); dis.setFinestScale(0); w=[]
    for p,q in zip(F,F[1:]):
        f=dis.calc(cv2.cvtColor(p,cv2.COLOR_BGR2GRAY),cv2.cvtColor(q,cv2.COLOR_BGR2GRAY),None)[a:b]
        g=cv2.Sobel(cv2.cvtColor(p,cv2.COLOR_BGR2GRAY),cv2.CV_32F,1,0)[a:b]; x=np.arange(f.shape[1])[None].repeat(b-a,0); s=(np.abs(x-c)<.55*R)&(np.abs(g)>60)&m[a:b]
        w.append(np.median(f[...,0][s]/np.sqrt(np.maximum(R*R-(x[s]-c)**2,1))) if s.sum()>30 else np.nan)
    w=np.array(w); w=np.where(np.isnan(w),np.nanmedian(w),w); w=np.convolve(np.pad(w,3,mode='edge'),np.ones(7)/7,'valid'); t=np.degrees(np.cumsum(w)); print(n,len(F),'total',round(t[-1]),'per step',np.degrees(w)[::12].round(1),'c',round(c),'R',round(R)); out[n]=[0]+(t/t[-1]).tolist()
json.dump(out,open(S+'angle.json','w'))
