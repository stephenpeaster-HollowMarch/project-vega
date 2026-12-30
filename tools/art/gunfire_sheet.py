# Packs the drawn tracers, muzzle flashes and metal sparks (art/effects/gunfire)
# on one sheet, cut out of the blue.
import sys, os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from toon_fire import key,size,bleed
from PIL import Image
import numpy as np
R='/home/user/project-vega/'; A=R+'art/effects/gunfire/'
# Three looks to choose from: a slim needles, b chunky bolts, c manga ink.
def tracers(o,name,wide):
    t=key(Image.open(A+name)); m=t[...,3]>120; rows=np.convolve(m.sum(1),np.ones(9)/9,'same')>30; edge=np.flatnonzero(np.diff(np.r_[0,rows,0])); runs=sorted(zip(edge[::2],edge[1::2]),key=lambda r:r[0]-r[1])[:4]; runs.sort()
    for k,(a,b) in enumerate(runs):
        mid=(a+b)//2; right=np.nonzero(m[a:b].any(0))[0][-1]+8; h=wide//2; cell=np.zeros((2*h,1024,4)); y0=max(0,mid-h); y1=min(len(t),mid+h); src=t[y0:y1,max(0,right-1024):right]; cell[y0-mid+h:y0-mid+h+src.shape[0],1024-src.shape[1]:]=src; o[k*48:k*48+48,:512]=size(cell,512,48)
def flashes(o,name,grid):
    f=key(Image.open(A+name))
    for k in range(4):
        x,y,w=grid(k); o[k//2*256:k//2*256+256,512+k%2*256:768+k%2*256]=size(f[y:y+w,x:x+w],256,256)
def sparks(o,name):
    s=key(Image.open(A+name))
    for k in range(8): x,y=k%4*336+42,(k//4+1)*252; o[516:644,k*128:k*128+128]=size(s[y:y+252,x:x+252],128,128)
big=lambda k:(k%2*512,k//2*512,512); small=lambda k:(k*336+42,0,252)
for name,t,w,f,g,s in (('gunfire','tracers.jpg',96,'flash.jpg',big,'sparks.jpg'),('gunfire_b','tracers-b.jpg',150,'flash.jpg',big,'sparks.jpg'),('gunfire_c','tracers-c.jpg',130,'sparks-c.jpg',small,'sparks-c.jpg')):
    o=np.zeros((688,1024,4)); tracers(o,t,w); flashes(o,f,g); sparks(o,s); Image.fromarray(bleed(o).astype('uint8')).save(R+f'assets/ui/{name}.png',optimize=True)
