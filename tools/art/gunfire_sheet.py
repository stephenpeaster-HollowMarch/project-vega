# Packs the drawn tracers, muzzle flashes and metal sparks (art/effects/gunfire)
# on one sheet, cut out of the blue.
import sys, os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from toon_fire import key,size,bleed
from PIL import Image
import numpy as np
R='/home/user/project-vega/'; A=R+'art/effects/gunfire/'
o=np.zeros((688,1024,4))
t=key(Image.open(A+'tracers.jpg')); m=t[...,3]>120
for k in range(4):
    top=[110,300,500,700][k]; band=m[top:top+200]; long=np.array([r.sum() for r in band]); mid=top+int(np.average(np.arange(200),weights=np.where(long>200,long,0))); right=np.nonzero(m[mid])[0][-1]+8
    cell=np.zeros((96,1024,4)); src=t[mid-48:mid+48,max(0,right-1024):right]; cell[:,1024-src.shape[1]:]=src; o[k*48:k*48+48,:512]=size(cell,512,48); print('tracer',k,mid,right)
f=key(Image.open(A+'flash.jpg'))
for k in range(4): x,y=k%2*512,k//2*512; o[k//2*256:k//2*256+256,512+k%2*256:768+k%2*256]=size(f[y:y+512,x:x+512],256,256)
s=key(Image.open(A+'sparks.jpg'))
for k in range(8): x,y=k%4*336+42,(k//4+1)*252; o[516:644,k*128:k*128+128]=size(s[y:y+252,x:x+252],128,128)
Image.fromarray(bleed(o).astype('uint8')).save(R+'assets/ui/gunfire.png',optimize=True)
