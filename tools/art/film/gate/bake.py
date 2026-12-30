"""The war fortress: cuts it from its green ground into stage/gate.png. The
second half of the job is stage/fortress.gdshader."""
import cv2, numpy as np
from scipy import ndimage as N
x=cv2.imread('tools/art/film/gate/fortress.jpg').astype(np.float32); d=np.sqrt(((x-np.array([40,200,0.]))**2).sum(2)); a=np.clip((d-46)/52,0,1)
# The bushes are green too, but nowhere near as bright.
edge=N.binary_dilation(a<.5,iterations=2); b,g,r=cv2.split(x); lim=np.maximum(r,b)*1.02+4; g=np.where(edge,np.minimum(g,lim),g); x=np.dstack([b,g,r])
ys,xs=np.where(a>.5); y0,y1=ys.min()-4,ys.max()+5; x=x[y0:y1]; a=a[y0:y1]; W=1152; k=W/x.shape[1]; H=int(round(x.shape[0]*k/4))*4
pm=x*a[...,None]; pm=cv2.resize(pm,(W,H),interpolation=cv2.INTER_AREA); al=cv2.resize(a,(W,H),interpolation=cv2.INTER_AREA); m=(al>.6).astype(np.float32); c=pm*m[...,None]; fill=np.zeros_like(pm); left=np.ones(al.shape,np.float32)
for s in (2,6,20):
    w=cv2.GaussianBlur(m,(0,0),s); v=cv2.GaussianBlur(c,(0,0),s)/np.maximum(w,1e-4)[...,None]; q=np.clip(w*30,0,1)*left; fill+=v*q[...,None]; left-=q
rgb=np.where(al[...,None]>.02,pm/np.maximum(al,.02)[...,None],fill); rgb=rgb*al[...,None]+fill*(1-al[...,None])
cv2.imwrite('tools/bridge3d/gate.png',np.dstack([rgb,al*255]).clip(0,255).astype(np.uint8),[cv2.IMWRITE_PNG_COMPRESSION,9])
print('size',W,H,'threshold',round((645-y0)*k/H,4),'opening',round(510*k/W,4),round(836*k/W,4))
