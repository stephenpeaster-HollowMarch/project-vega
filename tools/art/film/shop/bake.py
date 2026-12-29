"""Bakes assets/arcade/gold.png, 1024 x 384: a row of ten gold digits (cells of
100 x 128), the same in gray, 16 turning coins of 64, the same in gray.
Run from the repository root."""
import numpy as np
from PIL import Image
m=np.asarray(Image.open('tools/art/film/shop/digits.jpg').convert('RGB')).astype(np.float32)
spill=np.clip(m[...,2]-np.maximum(m[...,0],m[...,1]),0,None)/255; a=1-np.clip(spill*1.06-.03,0,1)
c=(m-(1-a)[...,None]*np.array([0,0,255.]))/np.maximum(a,.06)[...,None]; c[...,2]=np.minimum(c[...,2],np.maximum(c[...,0],c[...,1]))
p=np.dstack([c.clip(0,255)*a[...,None],a*255])
def small(q,w,h): return np.dstack([np.asarray(Image.fromarray(q[...,k].astype(np.float32)).resize((w,h),Image.LANCZOS)) for k in range(4)]).clip(0,255)
def straight(q): z=np.maximum(q[...,3:]/255,1/255); o=np.dstack([(q[...,:3]/z).clip(0,255),q[...,3:]]); o[o[...,3]<3]=0; return o.astype(np.uint8)
def dull(q,k):
    o=q.astype(np.float32); l=o[...,:3]@np.array([.3,.55,.15]); l=(l-120)*.75+k; o[...,:3]=np.stack([l*.97,l*.99,l*1.06],-1).clip(0,255); return o.astype(np.uint8)
out=np.zeros((384,1024,4),np.uint8); H,W=m.shape[:2]; wide=[]
for n in range(10):
    r,k=divmod(n,5); box=p[r*H//2:(r+1)*H//2,round(k*W/5):round((k+1)*W/5)]; ys,xs=np.where(box[...,3]>40); y0,y1,x0,x1=ys.min(),ys.max()+1,xs.min(),xs.max()+1
    h=122; w=min(96,round((x1-x0)*h/(y1-y0))); s=straight(small(box[y0:y1,x0:x1],w,h)); wide.append(w); x=n*100+(100-w)//2; out[3:3+h,x:x+w]=s; out[131:131+h,x:x+w]=dull(s,118)
print('widths',wide)
t=np.asarray(Image.open('assets/arcade/coin-turn.png').convert('RGBA')).astype(np.float32)
for n in range(16):
    f=n*4; q=t[f//8*208:f//8*208+208,f%8*208:f%8*208+208]; z=q[...,3:]/255; s=straight(small(np.dstack([q[...,:3]*z,q[...,3:]]),60,60)); g=s.astype(np.float32); g[...,:3]=(g[...,:3]*np.array([1.22,1.24,.92])+np.array([8,6,0])).clip(0,255); out[258:318,n*64+2:n*64+62]=g.astype(np.uint8); out[322:382,n*64+2:n*64+62]=dull(s,122)
Image.fromarray(out).save('assets/arcade/gold.png')
