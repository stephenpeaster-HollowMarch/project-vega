"""Bakes assets/arcade/button.png, 5 columns x 2 rows of 341 x 300: the one green
arcade button, dark above and lit below, from up to fully pressed. Every step is
the same painting: the cap slides down into the same metal ring.
Run from the repository root."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
P=Image.open('assets/arcade/pieces.png').convert('RGBA'); W,H=341,300
cell=[P.crop((k*341,0,k*341+341,300)) for k in range(3)]
def arr(m): return np.asarray(m).astype(np.float32)
up=arr(cell[0]); a=up[...,3]>120; ys,xs=np.where(a); ring=arr(cell[2]); yr,xr=np.where(ring[...,3]>120)
print('ring up',xs.min(),xs.max(),ys.max(),'ring pressed',xr.min(),xr.max(),yr.min(),yr.max())
# the pressed painting's ring, laid exactly over the other one: only its hidden back part is used
sx=(xs.max()-xs.min())/(xr.max()-xr.min()); r=cell[2].resize((round(W*sx),round(H*sx)),Image.LANCZOS); back=Image.new('RGBA',(W,H)); back.paste(r,(round(xs.min()-xr.min()*sx),round(ys.max()-yr.max()*sx))); back=arr(back)
CY,RX,RY=148.0,113.0,70.0
yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
def oval(cx,cy,rx,ry,soft=1.2): return np.clip((1-np.sqrt(((xx-cx)/rx)**2+((yy-cy)/ry)**2))*min(rx,ry)/soft+.5,0,1)
def over(b,t,m):
    al=t[...,3:]/255*m[...,None]; ba=b[...,3:]/255; oa=al+ba*(1-al); c=(t[...,:3]*al+b[...,:3]*ba*(1-al))/np.maximum(oa,1e-4); return np.dstack([c,oa*255])
def green(q): return np.clip((q[...,1]-np.maximum(q[...,0],q[...,2])-6)/18,0,1)
out=Image.new('RGBA',(W*5,H*2))
for row in (0,1):
    q=arr(cell[row]); low=np.where((q[...,3]>200)&(yy>200))[1]; CX=(low.min()+low.max())/2; hole=oval(CX,CY,RX,RY); mine=np.roll(back,round(CX-(xs.min()+xs.max())/2),1)
    # the cap: everything above the front edge of the hole
    front=CY+RY*np.sqrt(np.clip(1-((xx-CX)/RX)**2,0,1)); cap=((np.abs(xx-CX)<=RX)&(yy<=front)).astype(np.float32); cap=np.asarray(Image.fromarray((cap*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.8))).astype(np.float32)/255
    for k,down in enumerate((0,10,19,27,33)):
        if down==0: f=q
        else:
            side=np.clip((RX+16-np.abs(xx-CX))/8,0,1)*np.clip((132-yy)/22,0,1); hid=np.maximum(cap,side)[...,None]; pm=lambda z: np.dstack([z[...,:3]*z[...,3:]/255,z[...,3:]]); mix=pm(q)*(1-hid)+pm(mine)*hid; base=np.dstack([mix[...,:3]*255/np.maximum(mix[...,3:],1),mix[...,3:]])
            # a dark well where the cap was
            well=np.zeros_like(q); well[...,:3]=(14,34,22) if row==0 else (22,92,34); well[...,3]=255; base=over(base,well,hole*.92)
            m=np.roll(q,down,0); mc=np.roll(cap,down,0); mc[:down]=0; upper=(yy<CY).astype(np.float32); keep=np.maximum(hole,upper*oval(CX,CY-60,RX+2,RY+62)); f=over(base,m,mc*keep)
            if row==1: pass
        out.paste(Image.fromarray(f.clip(0,255).astype(np.uint8)),(k*W,row*H))
out.save('assets/arcade/button.png')
