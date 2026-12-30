# The Queen's acid, drawn like the rest (art/effects/toon): the splash and pool
# and the falling drops, laid over the places they had on her sheet.
import sys, os, subprocess, tempfile
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from toon_fire import key,size,bleed
from PIL import Image
import numpy as np
R='/home/user/project-vega/'; A=R+'art/effects/toon/'
PICKS=[0,2,4,7,10,13,16,20,24,28,33,38]+[46,52,58,64,70,76,82,88]
s=np.asarray(Image.open(R+'tools/bridge3d/hive.png').convert('RGBA')).astype(float).copy(); s[:600]=0; s[600:800,1440:2016]=0
with tempfile.TemporaryDirectory() as t:
    subprocess.run(['ffmpeg','-v','error','-y','-i',A+'acid.mp4',f'{t}/%03d.png'],check=True)
    for k,f in enumerate(PICKS): a=key(Image.open(f'{t}/{f+1:03d}.png'))[77:414,24:456]; s[k//8*200+2:k//8*200+198,k%8*256+2:k%8*256+254]=size(a,252,196)
d=key(Image.open(A+'acid-drops.jpg')); W=d.shape[1]/8
for k in range(8):
    c=d[:,int(k*W):int(k*W+W)]; ys,xs=np.nonzero(c[...,3]>120); y0,y1=ys.min()-4,ys.max()+5; cx=(xs.min()+xs.max())//2; h=y1-y0; w=round(h*72/184); pad=np.zeros((h,c.shape[1]+2*w,4)); pad[:,w:-w]=c[y0:y1]; q=pad[:,cx+w-w//2:cx+w-w//2+w].copy()
    # The same green as the splash.
    m=q[...,3]>0; g=q[...,1][m]/255; q[m,0]=np.clip(q[m,0]*(.40+.55*np.clip((g-.78)/.2,0,1)),0,255); q[m,1]=np.clip(q[m,1]*1.16,0,255); q[m,2]*=.55
    s[602:782,1441+k*72:1511+k*72]=size(q,70,180)
Image.fromarray(bleed(s).astype('uint8')).save(R+'tools/bridge3d/hive_toon.png',optimize=True)
