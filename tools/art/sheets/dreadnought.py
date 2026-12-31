#!/usr/bin/env python3
"""The Dreadnought's two sheets of phase 2, put together: his approved views and the frames of the sword films of December 31
instead of the small poses the picture model got wrong (fists, a sword handle)."""
import numpy as np, sys
from PIL import Image
D='/tmp/claude-0/s/083671405296/scratchpad/ideas/p2/done/'; V='art/bosses/dreadnought/views/'
def view(n):   # a view on its own light grey becomes a picture that multiplies onto the sheet
    a=np.asarray(Image.open(V+n+'.jpg').convert('RGB')).astype(float); g=np.median(a[:30].reshape(-1,3),0); m=np.clip(a/g,0,1.12); d=np.abs(m-1).max(2); m=np.where((d<.06)[...,None],1,m); y=np.where((d>.12).sum(1)>3)[0]; x=np.where((d>.12).sum(0)>3)[0]
    return m[y[0]:y[-1]+1,x[0]:x[-1]+1]
def lay(sheet,m,x,foot,k):
    h,w=round(m.shape[0]*k),round(m.shape[1]*k); c=np.dstack([np.asarray(Image.fromarray(m[...,i].astype(np.float32)).resize((w,h),Image.LANCZOS)) for i in range(3)]); x=min(max(int(x-w/2),8),sheet.shape[1]-w-8); y=int(foot-h); sheet[y:y+h,x:x+w]=np.clip(sheet[y:y+h,x:x+w]*c,0,255)
def pose(sheet,p,i,x,foot,high):
    a=Image.open(D+f'{p}/{i:03d}.png'); al=np.asarray(a)[...,3]; bx=Image.fromarray(((al>60)*255).astype(np.uint8)).getbbox(); a=a.crop(bx); k=high; a=a.resize((round(a.width*k),round(a.height*k)),Image.LANCZOS); x=max(int(x-a.width/2),8); y=int(foot-a.height); b=np.asarray(a).astype(float); al=b[...,3:]/255; sheet[y:y+a.height,x:x+a.width]=sheet[y:y+a.height,x:x+a.width]*(1-al)+b[...,:3]*al
def blank(sheet,x0,y0,x1,y1): sheet[y0:y1,x0:x1]=np.median(sheet[4:40].reshape(-1,3),0)
def make(kind,src,out):
    s=np.asarray(Image.open(src).convert('RGB')).astype(float).copy(); H,W=s.shape[:2]; print(W,H)
    if kind=='shield':
        blank(s,int(W*.598),0,int(W*.779),int(H*.60)); blank(s,0,int(H*.60),int(W*.345),H)
        P=[('sguard',30,.30),('smarch',30,.30),('sc',35,.42),('sc',43,.42),('ws',30,.47),('ws',53,.47)]
    else:
        blank(s,0,0,W,int(H*.795-H*.0)); src2=np.asarray(Image.open(src).convert('RGB')).astype(float); a=int(H*.60); s[a:int(H*.795)]=src2[a:int(H*.795)]; blank(s,0,a,int(W*.335),H); blank(s,0,0,W,a)
        for n,x,k in (('p2-bare-front',.108,1),('p2-quarter',.312,1),('p2-side',.505,1),('p2-back',.893,1)): lay(s,view(n),W*x,H*.555,.645)
        P=[('idleb',20,.36),('runb',30,.36),('sa',10,.42),('sb',44,.42),('wb',26,.52),('wb',44,.52)]
    for j,(p,i,k) in enumerate(P): pose(s,p,i,W*(.06+.112*(j%3)),H*(.80 if j<3 else .985),k*1.12)
    Image.fromarray(s.clip(0,255).astype(np.uint8)).save(out,quality=95)
if __name__=='__main__': make(*sys.argv[1:])
