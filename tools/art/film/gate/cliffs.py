"""The fortress with its cliffs (Stephen, December 31, number 166: "Yes, build it like this"): cuts the painting
art/places/tunnel/cliffs.jpg from its green ground into stage/gate.png. The fortress in it is the same as before, to the
pixel: it sits at OFF and takes SIZE of the picture, which stage/fortress.gdshader and bridge.gd need."""
import cv2,numpy as np,sys,os
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'../boss')); import hd
x=cv2.imread('art/places/tunnel/cliffs.jpg'); W,H=1792,768
x=hd.grow(x).astype(np.float32) # twice as large and sharp
b,g,r=cv2.split(x); away=g-np.maximum(r,b) # how much of the green ground shines through
ground=cv2.GaussianBlur(away,(0,0),1.2); a=1-np.clip((ground-70)/130,0,1)
# The bushes are green too, but never that pure; nothing inside them may turn see-through.
solid=cv2.morphologyEx((a>.6).astype(np.uint8),cv2.MORPH_CLOSE,np.ones((9,9),np.uint8)); n,lab,st,_=cv2.connectedComponentsWithStats(1-solid)
for i in range(1,n):
    if st[i,4]<400 and away[lab==i].mean()<150: a[lab==i]=1 # a gap in the railing stays a gap
c=(x-(1-a[...,None])*np.float32([0,255,0]))/np.maximum(a[...,None],.05)
edge=cv2.dilate((a<.97).astype(np.uint8),np.ones((7,7),np.uint8))>0; lim=np.maximum(c[...,2],c[...,0])*1.04+4; c[...,1]=np.where(edge,np.minimum(c[...,1],lim),c[...,1]); c=c.clip(0,255)
pm=cv2.resize(c*a[...,None],(W,H),interpolation=cv2.INTER_AREA); al=cv2.resize(a,(W,H),interpolation=cv2.INTER_AREA)
m=(al>.6).astype(np.float32); k=pm*m[...,None]; fill=np.zeros_like(pm); left=np.ones(al.shape,np.float32)
for s in (2,6,20):
    w=cv2.GaussianBlur(m,(0,0),s); v=cv2.GaussianBlur(k,(0,0),s)/np.maximum(w,1e-4)[...,None]; q=np.clip(w*30,0,1)*left; fill+=v*q[...,None]; left-=q
rgb=np.where(al[...,None]>.02,pm/np.maximum(al,.02)[...,None],fill); rgb=rgb*al[...,None]+fill*(1-al[...,None])
al[al<.03]=0
cv2.imwrite('tools/bridge3d/gate.png',np.dstack([rgb,al*255]).clip(0,255).astype(np.uint8),[cv2.IMWRITE_PNG_COMPRESSION,9]); print(W,H)
sea=np.full((H,W,3),(190,140,40),np.float32); cv2.imwrite(sys.argv[1],(rgb*al[...,None]+sea*(1-al[...,None])).clip(0,255).astype(np.uint8)) if len(sys.argv)>1 else None
