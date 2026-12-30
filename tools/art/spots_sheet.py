# The four drawings for the tap targets, cut from art/bosses/shield/marks.jpg.
import cv2,numpy as np,os
R=os.path.dirname(os.path.abspath(__file__))+'/../../'
a=cv2.imread(R+'art/bosses/shield/marks.jpg').astype(np.float32); a=cv2.resize(a,(1024,1024),interpolation=cv2.INTER_AREA)
b,g,r=a[...,0],a[...,1],a[...,2]
al=1-np.clip((b-np.maximum(r,g)-20)/150,0,1); al=np.clip((al-.12)/.80,0,1)
c=a.copy(); c[...,0]=np.minimum(b,np.maximum(r,g)*.95)
c=np.where(al[...,None]<.98,np.minimum(c/np.maximum(al[...,None],.35)*.9+0,255),c)
# colour flows out under the edge, so nothing blue shines through when it is small
m=(al>.95).astype(np.float32); f=np.zeros_like(c); left=np.ones_like(m)
for s in (2,6,20):
    w=cv2.GaussianBlur(m,(0,0),s); v=cv2.GaussianBlur(c*m[...,None],(0,0),s)/np.maximum(w,1e-4)[...,None]; k=np.clip(w*30,0,1)*left; f+=v*k[...,None]; left-=k
c=np.where(al[...,None]>.95,c,f)
out=np.dstack([c,al*255]).clip(0,255).astype(np.uint8)
# every drawing exactly in the middle of its cell, rings filling it
cells=[]
for i in range(4):
    y,x=(i//2)*512,(i%2)*512; p=out[y:y+512,x:x+512]; ys,xs=np.where(p[...,3]>60)
    if i==2: ys,xs=np.array([ys.min(),ys.max()]),np.array([xs.min(),xs.max()])
    cx,cy=(xs.min()+xs.max())/2,(ys.min()+ys.max())/2; h=max(xs.max()-xs.min(),ys.max()-ys.min())/2+6; s=250/h
    cells.append(cv2.warpAffine(p,np.float32([[s,0,256-cx*s],[0,s,256-cy*s]]),(512,512),flags=cv2.INTER_AREA))
o=np.vstack([np.hstack(cells[:2]),np.hstack(cells[2:])]); cv2.imwrite(R+'tools/bridge3d/spots.png',o,[cv2.IMWRITE_PNG_COMPRESSION,9])
