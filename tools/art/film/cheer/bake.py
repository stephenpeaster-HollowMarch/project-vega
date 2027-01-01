"""After the boss film: her pose and the way back into her stance, and the
soldiers pumping fists and clapping. bake.py <folder with f_vega/ f_nyx/ sol/>
writes tools/bridge3d/<hero>_hip.png, its page in <hero>_film.json and
allies_cheer.png (row 1 fists, row 2 clapping, eight frames of one beat each)."""
import cv2, numpy as np, glob, sys, json
from scipy import ndimage as N
from multiprocessing import Pool
D=sys.argv[1] if len(sys.argv)>1 else ''; P='tools/bridge3d/'
def key(f,gain=1.0):
    x=cv2.imread(f).astype(np.float32); b,g,r=x[...,0],x[...,1],x[...,2]; a=1-np.clip((g-np.maximum(r,b)-16)/60,0,1); lab,k=N.label(a>.4); sz=N.sum(a>.4,lab,range(1,k+1)); keep=np.isin(lab,1+np.where(sz>1500)[0]); a=np.clip((a*N.binary_dilation(keep,iterations=3)-.10)/.82,0,1)
    x[...,1]=np.minimum(g,np.maximum(r,b)+3); x=(x*gain).clip(0,255); x=(x+(x-cv2.GaussianBlur(x,(0,0),1.2))*.4).clip(0,255); m=(a>.95).astype(np.float32); c=x*m[...,None]; o=np.zeros_like(x); left=np.ones(a.shape,np.float32)
    for s in (2,6,20):
        w=cv2.GaussianBlur(m,(0,0),s); v=cv2.GaussianBlur(c,(0,0),s)/np.maximum(w,1e-4)[...,None]; q=np.clip(w*30,0,1)*left; o+=v*q[...,None]; left-=q
    return np.dstack([x*a[...,None]+o*(1-a[...,None]),a*255]).clip(0,255).astype(np.float32)
def hero(j):
    f,k,gain=j; x=key(f,gain); w=round(x.shape[1]*k); h=round(x.shape[0]*k); p=x.copy(); p[...,:3]*=p[...,3:]/255; p=cv2.resize(p,(w,h),interpolation=cv2.INTER_AREA); al=p[...,3:]; c=cv2.resize(x[...,:3],(w,h),interpolation=cv2.INTER_AREA); return np.dstack([np.where(al>8,p[...,:3]*255/np.maximum(al,1),c),al]).clip(0,255).astype(np.uint8)
def main():
    with Pool(4) as pool:
        for n,cx in (('vega',400),('nyx',380)):
            F=sorted(glob.glob(f'{D}/f_{n}/*.png')); film=cv2.imread(F[0]).shape[1]/864; unit=1.2; k=452/unit/(850*film); data=json.load(open(P+n+'_film.json')); ref=data['play']['clips']['idle'][0]; sh=cv2.imread(P+n+'_play.png',cv2.IMREAD_UNCHANGED)[ref[1]:ref[1]+ref[3],ref[0]:ref[0]+ref[2]]
            last=key(F[-1]); gain=(sh[sh[...,3]>250][:,:3].mean(0)+2)/(last[last[...,3]>250][:,:3].mean(0)+2); print(n,'gain',gain.round(3)); order=list(range(0,48,2))+list(range(48,len(F))); out=pool.map(hero,[(F[i],k,gain) for i in order],chunksize=4)
            floor,mid=1085*film*k,cx*film*k; boxes=[]; X=Y=row=0; W=2048; cut=[]
            for q in out:
                ys,xs=np.where(q[...,3]>10); x0,x1,y0,y1=max(0,xs.min()-1),min(q.shape[1],xs.max()+2),max(0,ys.min()-1),min(q.shape[0],ys.max()+2); c=q[y0:y1,x0:x1]
                if X+c.shape[1]>W: X=0; Y+=row+2; row=0
                boxes.append([int(X),int(Y),c.shape[1],c.shape[0],round(float(x0-mid),2),round(float(y0-floor),2),unit]); cut.append(c); X+=c.shape[1]+2; row=max(row,c.shape[0])
            H=(Y+row+3)//4*4; img=np.zeros((H,W,4),np.uint8)
            for b,c in zip(boxes,cut): img[b[1]:b[1]+b[3],b[0]:b[0]+b[2]]=c
            cv2.imwrite(P+n+'_hip.png',img,[cv2.IMWRITE_PNG_COMPRESSION,9]); data['hip']={'size':[W,H],'clips':{'hip':boxes[:24],'back':boxes[24:]}}; json.dump(data,open(P+n+'_film.json','w'),separators=(',',':')); print(n,img.shape,len(boxes))
        F=sorted(glob.glob(f'{D}/sol/*.png')); X=[key(f) for f in F]; sheet=np.zeros((768,2304,4),np.uint8)
        ally=cv2.imread(P+'allies.png',cv2.IMREAD_UNCHANGED); mean=ally[...,:3][ally[...,3]>250].mean(0)
        for r,(l,h) in enumerate(((0,512),(512,1024))):
            S=[x[:,l:h] for x in X]; g=[cv2.resize(s[...,3],(64,96),interpolation=cv2.INTER_AREA) for s in S]; best=min(((np.abs(g[i]-g[i+n]).mean()+.6*np.abs(g[i+1]-g[(i+n+1)]).mean(),i,n) for n in ((11,16) if r==0 else (10,14))[0:1]+tuple(range(11,17)) for i in range(4,len(g)-n-2))); _,i0,n=best; print('beat',r,'from',i0,'frames',n,'fault',round(best[0],2))
            ys,xs=np.where(S[0][...,3]>128); sole=ys.max(); al=S[0][...,3]; legs=np.where(al[sole-60:sole].max(0)>128)[0]; mid=(legs.min()+legs.max())/2; horn=np.where(al[:,int(mid)-40:int(mid)+40].max(1)>128)[0]; k=282/580*768/768; gain=(mean+2)/(S[0][...,:3][al>250].mean(0)+2); print('gain',gain.round(2))
            for c in range(8):
                s=S[i0+round(c*n/8)].copy(); s[...,:3]*=gain; pm=s.copy(); pm[...,:3]*=pm[...,3:]/255; M=np.float32([[k,0,144-mid*k],[0,k,349-sole*k]]); small=cv2.GaussianBlur(pm,(0,0),.7); q=cv2.warpAffine(small,M,(288,384),flags=cv2.INTER_AREA if False else cv2.INTER_LINEAR); a=q[...,3:]; q[...,:3]=np.where(a>4,q[...,:3]*255/np.maximum(a,1),mean); sheet[r*384:r*384+384,c*288:c*288+288]=q.clip(0,255).astype(np.uint8)
        cv2.imwrite(P+'allies_cheer.png',sheet)
if __name__=='__main__': main()
