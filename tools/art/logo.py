"""BULLET BELLES for the score screens (Stephen, December 31): art/arcade/logo/bullet-belles-1.jpg
without its black ground becomes assets/arcade/logo.png."""
import os
from collections import deque
import numpy as np
from PIL import Image
R=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
im=np.asarray(Image.open(os.path.join(R,'art/arcade/logo/bullet-belles-1.jpg')).convert('RGB')).astype(int)
dark=im.max(axis=2)<34; h,w=dark.shape; out=np.zeros((h,w),bool); q=deque()
for x in range(w): q.extend([(0,x),(h-1,x)])
for y in range(h): q.extend([(y,0),(y,w-1)])
while q:
    y,x=q.popleft()
    if 0<=y<h and 0<=x<w and dark[y,x] and not out[y,x]: out[y,x]=True; q.extend([(y+1,x),(y-1,x),(y,x+1),(y,x-1)])
# the closed gaps between the letters are ground too, not their dark outline
from itertools import product
seen=out.copy()
for y0,x0 in product(range(150,610,6),range(60,1290,6)):
    if dark[y0,x0] and not seen[y0,x0]:
        group=[]; q=deque([(y0,x0)])
        while q:
            y,x=q.popleft()
            if 0<=y<h and 0<=x<w and dark[y,x] and not seen[y,x]: seen[y,x]=True; group.append((y,x)); q.extend([(y+1,x),(y-1,x),(y,x+1),(y,x-1)])
        a=np.array(group); 
        if len(group)>60 and im[a[:,0],a[:,1]].max(axis=1).mean()<12: out[a[:,0],a[:,1]]=True
a=np.where(out,0,255).astype(np.uint8); rgba=np.dstack([im.astype(np.uint8),a]); pic=Image.fromarray(rgba,'RGBA'); box=pic.getbbox(); print('box',box)
pic=pic.crop(box); k=660/pic.width; pic=pic.resize((660,round(pic.height*k)),Image.LANCZOS); pic.save(os.path.join(R,'assets/arcade/logo.png')); print(pic.size)
