# The fire death: caught, charred, crumbled to a heap of ash (art/enemies/*/ash.mp4).
# Twenty pictures for each of the three waves, 8 in a row, on one sheet.
import sys, os, subprocess, tempfile
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from toon_fire import key,size,bleed
from PIL import Image
import numpy as np
from concurrent.futures import ProcessPoolExecutor
R='/home/user/project-vega/'; C=192
PICKS=[2,9,16,23,30,37,44,52,60,68,76,84,90,96,101,106,111,116,120,123]
# How tall he is in his film, so all three stand at the height they walk with.
def cell(job):
    who,f,k=job; a=key(Image.open(f)); n=len(a); y,x=np.mgrid[0:n,0:n]/n
    a[...,3]*=np.clip((x-.0)/.04,0,1)*np.clip((1-x)/.10,0,1)*np.clip(y/.05,0,1)
    small=size(a,C,C); y,x=np.mgrid[0:C,0:C]/C; d=((x-.5)/.36)**2+((y-.945)/.045)**2; dark=np.clip(1.25-d,0,1)*.42*255
    al=small[...,3:]/255; under=dark[...,None]/255*(1-al); tot=al+under; rgb=np.where(tot>0,small[...,:3]*al/np.maximum(tot,1e-4)+np.array([14,20,42.])*under/np.maximum(tot,1e-4),0)
    return who*20+k,np.dstack([rgb,tot[...,0]*255])
if __name__=='__main__':
    o=np.zeros((C*8,C*8,4))
    with tempfile.TemporaryDirectory() as t:
        jobs=[]
        for w,n in enumerate(('raider','mantis','worker')):
            subprocess.run(['ffmpeg','-v','error','-y','-i',R+f'art/enemies/{n}/ash.mp4',f'{t}/{w}_%03d.png'],check=True); jobs+=[(w,f'{t}/{w}_{p+1:03d}.png',k) for k,p in enumerate(PICKS)]
        with ProcessPoolExecutor(3) as ex:
            for k,c in ex.map(cell,jobs): o[k//8*C:k//8*C+C,k%8*C:k%8*C+C]=c
    Image.fromarray(bleed(o).astype('uint8')).save(R+'tools/bridge3d/ash.png',optimize=True)
