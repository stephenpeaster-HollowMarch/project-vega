import cv2, numpy as np, glob, sys, os
from multiprocessing import Pool
D='/tmp/claude-0/s/083671405296/scratchpad/ideas/p2/'; P=200
SC={'p4':.72,'sweep1':.89,'sweep2':.89,'chop1':.71*4/3,'chop2':.71*4/3,'lunge1':.877,'lunge2':.684,'lunge3':.877} # size of him in the clip against the standing clips
LEAN=1. # how far from a slanting cut the blade is measured
K=np.array([0,1.5,4,7,10.5,15.]); C=np.array([[8,18,205],[14,44,255],[34,92,255],[104,168,255],[196,232,255],[236,250,255.]]) # bgr, laser edge to core
def key(f):
    a=cv2.imread(f).astype(np.float32); b,g,r=a[...,0],a[...,1],a[...,2]; mx=np.maximum(b,r); al=1-np.clip((g-mx-10)/120,0,1); g2=np.minimum(g,mx*1.02)
    hot=(np.minimum(np.minimum(b,g),r)>222).astype(np.uint8); hot=cv2.morphologyEx(hot,cv2.MORPH_OPEN,np.ones((5,5),np.uint8)); near=cv2.GaussianBlur(cv2.dilate(hot,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(61,61))).astype(np.float32),(0,0),5); lim=b+.46*np.maximum(r-b,0)+6
    g2=np.where((r>120)&(g>lim),g2*(1-near)+np.minimum(g2,lim)*near,g2); sick=np.clip((g2-.86*r)/(.08*r+1),0,1)*np.clip((.62*g2-b)/(.12*g2+1),0,1)*(r>60); g2=g2*(1-sick)+np.minimum(g2,b+.42*np.maximum(r-b,0))*sick; o=np.clip(np.dstack([b,g2,r])/np.maximum(al[...,None],.4),0,255)
    nn,lb,st,_=cv2.connectedComponentsWithStats((al>.25).astype(np.uint8)); kp=np.zeros(nn,np.float32); kp[1+np.argmax(st[1:,4])]=1; al=al*np.maximum(cv2.GaussianBlur(cv2.dilate(kp[lb],np.ones((9,9))),(0,0),2),near); return o,al
def blade(o,al,s):
    m=((o.min(2)>205)&(al>.9)).astype(np.uint8); m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((7,7),np.uint8)); nn,lb,st,_=cv2.connectedComponentsWithStats(m)
    if nn<2: return None
    j=1+np.argmax(st[1:,4]); 
    if st[j,4]<900*s*s: return None
    y,x=np.where(lb==j); p=np.stack([x,y],1).astype(np.float32); c=p.mean(0); w,v=np.linalg.eigh(np.cov((p-c).T)); ax=v[:,1]; t=(p-c)@ax; q=(p-c)@v[:,0]
    return dict(c=c,ax=ax,t0=t.min(),t1=t.max(),q=v[:,0],hw=float(np.percentile(np.abs(q),96)),thin=float(np.sqrt(w[0]/w[1])))
def sides(b,h,w):
    e={}
    for s,t in ((-1,b['t0']),(1,b['t1'])):
        x,y=b['c']+b['ax']*t; e[s]=min(x,y,w-1-x,h-1-y)
    return e
def one(a):
    p,i,f=a; s=SC.get(p,1); o,al=key(f); b=blade(o,al,s); h,w=al.shape
    if b is None: return i,None
    e=sides(b,h,w); return i,dict(b,e=e,cut=min(e.values())<9*s,side=-1 if e[-1]<e[1] else 1,len=b['t1']-b['t0'])
def write(a):
    p,i,f,b,full=a; s=SC.get(p,1); o,al=key(f); h,w=al.shape; H,W=h+2*P,w+2*P; O=np.zeros((H,W,3),np.float32); A=np.zeros((H,W),np.float32); O[P:P+h,P:P+w]=o; A[P:P+h,P:P+w]=al
    if b and b['cut'] and full:
        ax=b['ax']*b['side']; tip0=b['c']+b['ax']*(b['t1'] if b['side']==1 else b['t0']); base=b['c']+b['ax']*(b['t0'] if b['side']==1 else b['t1']); rim=9*s; n=np.array([-ax[1],ax[0]]); vs=np.arange(-70,71).astype(np.float32); pr=[]
        en=np.array([1.,0]) if min(tip0[0],w-1-tip0[0])<min(tip0[1],h-1-tip0[1]) else np.array([0,1.]); lean=LEAN*min(abs(n@en)/max(abs(ax@en),.2),2.5)*(b['hw']+rim)
        for back in (6*s+lean,11*s+lean,16*s+lean):
            uu=np.linalg.norm(tip0-base)-back; L=base[None]+ax[None]*uu+n[None]*vs[:,None]; q=cv2.remap(al,L[None,:,0].astype(np.float32),L[None,:,1].astype(np.float32),cv2.INTER_LINEAR)[0]*(cv2.remap(o[...,2],L[None,:,0].astype(np.float32),L[None,:,1].astype(np.float32),cv2.INTER_LINEAR)[0]>205); z=q>.55; lo=hi=70
            while lo>0 and z[lo-1]: lo-=1
            while hi<140 and z[hi+1]: hi+=1
            pr.append((vs[lo],vs[hi]))
        lo,hi=np.median(np.array(pr),0); hw=max((hi-lo)/2,6*s); base=base+n*(lo+hi)/2; T=2.1*hw; end=max(full,b['len']+(rim if b['thin']<.16 else 1.9*hw))+rim
        Y,X=np.mgrid[0:H,0:W].astype(np.float32); X-=P; Y-=P; u=(X-base[0])*ax[0]+(Y-base[1])*ax[1]; v=np.abs((X-base[0])*-ax[1]+(Y-base[1])*ax[0]); out=np.maximum.reduce([3-X,X-(w-4),3-Y,Y-(h-4)]) # how far outside the film
        c1=max(abs(ax[0]),.15) if min(tip0[0],w-1-tip0[0])<min(tip0[1],h-1-tip0[1]) else max(abs(ax[1]),.15)
        k=np.maximum(out+7,0)/c1; sx,sy=X-ax[0]*k,Y-ax[1]*k; ext=cv2.remap(o,sx.astype(np.float32),sy.astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)
        dt=np.minimum(hw-v,(hw*(end-u)/T-v)*T/np.hypot(T,hw)); col=np.stack([np.interp(dt/s,K,C[:,n]) for n in range(3)],-1); mix=np.clip((dt/s-5)/5,0,1)[...,None]; col=col*(1-mix)+np.where(ext.min(2,keepdims=True)>150,ext,col)*mix
        on=np.clip((out+4)/8,0,1)*(u>0); a2=np.clip(dt+.5,0,1); glow=np.exp(-np.maximum(-dt,0)/(7*s))*.5*(dt<0)*np.clip((end+rim-u)/rim,0,1)
        na=np.maximum(a2,glow); nc=np.where(dt[...,None]>-.5,col,np.array([28,58,255.])); O=O*(1-on[...,None])+nc*on[...,None]; A=A*(1-on)+na*on
    os.makedirs(D+'done/'+p,exist_ok=True); cv2.imwrite(D+f'done/{p}/{i:03d}.png',np.dstack([O,A*255]).clip(0,255).astype(np.uint8),[cv2.IMWRITE_PNG_COMPRESSION,1]); return i
def cut(names):
    with Pool(4) as Q:
        for p in names:
            F=sorted(glob.glob(D+f'f/{p}/*.png')); R=dict(Q.map(one,[(p,i,f) for i,f in enumerate(F)])); good=[i for i,b in R.items() if b and not b['cut'] and b['thin']<.32]; L=[R[i]['len'] for i in good]; cut=[i for i,b in R.items() if b and b['cut']]
            J=[(p,i,f,R[i],float(np.interp(i,good,L)) if good else 0) for i,f in enumerate(F)]; list(Q.imap(write,J,chunksize=4)); print(p,'cut',len(cut),cut[:3],cut[-2:],'full length',round(float(np.median(L)),1) if L else None)

if __name__=='__main__': cut(sys.argv[1:])
