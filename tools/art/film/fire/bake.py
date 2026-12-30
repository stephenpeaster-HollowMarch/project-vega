"""The filmed explosion: python3 bake.py <folder with fr/*.png>, from the repository root.
Puts 20 pictures of it into the upper part of tools/bridge3d/siege.png (cells of
384, five in a row, the road at 84% of the height), and 16 pictures of the
rolling ball alone, always in the middle, into tools/bridge3d/puffs.png."""
import sys,glob
import numpy as np
from PIL import Image
from scipy import ndimage as nd
F=sorted(glob.glob(sys.argv[1]+'/fr/*.png'))
def matte(n):
    p=np.asarray(Image.open(F[n]).convert('RGB')).astype(np.float32)/255
    key=np.array([np.median(p[4:60,4:60,k]) for k in range(3)]); full=key[2]-max(key[0],key[1])
    # How much of the pure blue shines through. Light that blooms onto the blue
    # stays as light: its red says how bright it is.
    s=np.clip((p[...,2]-np.maximum(p[...,0],p[...,1]))/full,0,1); a=1-np.clip(s*1.10-.06,0,1); a=a*a*(3-2*a)*.35+a*.65
    c=(p-(1-a)[...,None]*key)/np.maximum(a,.05)[...,None]; c[...,2]=np.minimum(c[...,2],np.maximum(c[...,1]*.96,c[...,0]*.30)); c=np.clip(c,0,1)
    a=np.clip((a-.08)/.92,0,1); thin=np.clip((.94-a)/.35,0,1); c[...,2]=c[...,2]*(1-thin)+np.minimum(c[...,2],c[...,1]*.55)*thin
    c[...,1]=np.maximum(c[...,1],c[...,0]*.58*thin)
    a=np.where(a<.03,0,a); h,w=a.shape; yy,xx=np.mgrid[0:h,0:w]; rim=np.minimum.reduce([xx,yy*1.0,w-1-xx,(h-1-yy)*.75])/26.; return np.dstack([c,a*np.clip(rim,0,1)])
def fit(q,box,size):
    m=np.dstack([q[...,:3]*q[...,3:],q[...,3]]); h,w=m.shape[:2]; x0,y0,x1,y1=box; P=max(0,int(-min(x0,y0))+2,int(max(x1-w,y1-h))+2); m=np.pad(m,((P,P),(P,P),(0,0)))
    r=np.dstack([np.asarray(Image.fromarray(m[...,k].astype(np.float32)).resize((size,size),Image.LANCZOS,(x0+P,y0+P,x1+P,y1+P))) for k in range(4)]).clip(0,1); a=np.maximum(r[...,3:],1/255); r[...,:3]=np.clip(r[...,:3]/a,0,1); r[r[...,3]<.012]=0; return r
sheet=np.asarray(Image.open('tools/bridge3d/siege.png').convert('RGBA')).copy(); W=768
# Fast at first, slower while it rolls and turns to smoke.
pick=[0,2,4,6,9,12,16,20,24,28,33,38,43,48,53,58,63,68,73,78]; k=.98
for i,n in enumerate(pick):
    c=fit(matte(n),(W*(.5-.5/k),W*(.95-.84/k),W*(.5+.5/k),W*(.95+.16/k)),384); g=np.mgrid[0:384,0:384]; c[...,3]*=np.clip(np.minimum.reduce([g[1],g[0],383-g[1],383-g[0]])/18.,0,1); y,x=i//5*384,i%5*384; sheet[y:y+384,x:x+384]=(c*255+.5).astype(np.uint8)
Image.fromarray(sheet).save('tools/bridge3d/siege.png')
puffs=np.zeros((1024,1024,4),np.uint8)
for i,n in enumerate([2,4,7,10,14,18,22,26,31,36,41,46,51,57,63,69]):
    q=matte(n); a=q[...,3]*(np.mgrid[0:W,0:W][0]<W*.80); m=a.sum(); yy,xx=np.mgrid[0:W,0:W]; cy,cx=(a*yy).sum()/m,(a*xx).sum()/m; r=np.sqrt((a*((yy-cy)**2+(xx-cx)**2)).sum()/m)*1.62
    d=np.hypot(yy-cy,xx-cx)/r; q=q.copy(); q[...,3]*=np.clip((1-d)/.34,0,1)**.8; c=fit(q,(cx-r,cy-r,cx+r,cy+r),252); y,x=i//4*256+2,i%4*256+2; puffs[y:y+252,x:x+252]=(c*255+.5).astype(np.uint8)
Image.fromarray(puffs).save('tools/bridge3d/puffs.png')
