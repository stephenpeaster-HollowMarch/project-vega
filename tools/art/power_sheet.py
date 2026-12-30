# The drawn beam and the drawn ball of gathered power (art/effects/power).
# Beam: eight strips that join top to bottom. Ball: eight pictures.
import sys, os, subprocess, tempfile
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from toon_fire import key,size,bleed
from PIL import Image
import numpy as np
R='/home/user/project-vega/'; A=R+'art/effects/power/'
def loop(d,step,count):
    n=len(os.listdir(d)); small=[np.asarray(Image.open(f'{d}/{i+1:03d}.png').convert('RGB').resize((60,60))).astype(float) for i in range(n)]
    s=min(range(6,n-step*count-1),key=lambda s:abs(small[s]-small[s+step*count]).mean()); return [key(Image.open(f'{d}/{s+k*step+1:03d}.png')) for k in range(count)]
o=np.zeros((1280,1536,4))
with tempfile.TemporaryDirectory() as t:
    for n in ('beam','ball'): os.mkdir(f'{t}/{n}'); subprocess.run(['ffmpeg','-v','error','-y','-i',A+n+'.mp4',f'{t}/{n}/%03d.png'],check=True)
    for k,a in enumerate(loop(f'{t}/beam',2,8)):
        h,w=a.shape[:2]; a=a[:,round(w*.22):round(w*.78)]; m=110; p=np.dstack([a[...,:3]*a[...,3:]/255,a[...,3]]); f=np.linspace(0,1,m)[:,None,None]; top=p[:m]*f+p[h-m:]*(1-f); p=np.vstack([top,p[m:h-m]]); al=p[...,3:]; a=np.dstack([np.where(al>1,p[...,:3]*255/np.maximum(al,1),0),al]); o[:512,k*192:k*192+192]=size(a,192,512)
    for k,a in enumerate(loop(f'{t}/ball',3,8)): o[512+k//4*384:896+k//4*384,k%4*384:k%4*384+384]=size(a,384,384)
Image.fromarray(bleed(o).astype('uint8')).save(R+'tools/bridge3d/power.png',optimize=True)
