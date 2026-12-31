"""The shield of the approved picture bursts: its own glass in splinters, flying away from the clamp on his forearm.
film_break.py <bridge> <out> foot tall x how_far(0..1)"""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0,'tools/art'); import film_picture as fp
a=sys.argv; foot,tall,x,far=(float(v) for v in a[3:7]); W,H=1080,1920; rng=np.random.default_rng(11)
b=fp.place(a[1],a[2],foot,tall,x,with_shield=False); k=tall/865; size=round(1024*k); ox,oy=round(x-512*k),round(foot-945*k)
c,al,g,glow=fp.shield(size); D=np.array([660*size/1024,490*size/1024])
# splinters with straight edges, small ones at the blow, large ones outside; each seed is stretched away from the disc
yy,xx=np.mgrid[0:size,0:size]; n0=46; q=rng.uniform(-np.pi,np.pi,n0); d0=size*(.02+.50*np.linspace(0,1,n0)**1.15); seeds=D+np.stack([np.cos(q)*d0*.62,np.sin(q)*d0],1)
best=np.full((size,size),1e18); cell=np.zeros((size,size),int)
for i,(sx,sy) in enumerate(seeds):
    u=(seeds[i]-D)/max(np.hypot(*(seeds[i]-D)),1); ex,ey=xx-sx,yy-sy; v=ex*ex+ey*ey; m=v<best; best[m]=v[m]; cell[m]=i
cell[al<.4]=-1
base=Image.fromarray(b.clip(0,255).astype(np.uint8)).convert('RGBA'); K=1
step=((xx+yy*.6)//(size*.055)%3==0)[...,None]
flat=np.where(step,np.array([176,222,250.]),np.array([112,176,232.]))
bright=(c.min(2)>205)&(g>.3); gg=np.where(bright,0,g)
solid=np.clip(al*(1-gg)+al*gg*.50,0,1); tone=c*(1-gg[...,None])+gg[...,None]*flat
rgba=np.dstack([tone.clip(0,255),solid*255]).astype(np.uint8); pieces=[]
for q in np.unique(cell):
    if q<0: continue
    m=cell==q; n=m.sum()
    if n<60: continue
    y0,y1=np.where(m.any(1))[0][[0,-1]]; x0,x1=np.where(m.any(0))[0][[0,-1]]; p=rgba[y0:y1+1,x0:x1+1].copy(); mm=m[y0:y1+1,x0:x1+1]; p[...,3]=np.where(mm,p[...,3],0)
    # a white broken edge
    e=np.asarray(Image.fromarray((mm*255).astype(np.uint8)).filter(ImageFilter.MinFilter(5)))>0; edge=mm&~e; p[edge]=(236,252,255,245)
    mid=np.array([(x0+x1)/2,(y0+y1)/2]); d=mid-D; dist=np.hypot(*d); u=d/max(dist,1); pieces.append((rng.random(),p,mid,u,dist))
for near,p,mid,u,dist in sorted(pieces,key=lambda v:v[0]):
    grow=1+far*(.15+.85*near**2); im=Image.fromarray(p,'RGBA'); im=im.resize((max(2,round(im.width*grow)),max(2,round(im.height*grow))),1).rotate(rng.uniform(-75,75)*far,expand=True,resample=Image.BICUBIC)
    go=D+u*(dist*(1+1.05*far)+far*size*(.08+.16*near))+np.array([0,far*size*.02]); pos=(round(ox+go[0]-im.width/2),round(oy+go[1]-im.height/2))
    m2=(pos[0]+im.width/2,pos[1]+im.height/2); skip=False
    for fx,fy,rx,ry in ((512,262,.085,.085),(345,600,.085,.085),(665,470,.10,.10),(505,425,.07,.05)):
        if abs(m2[0]-(ox+fx*k))<rx*size+im.width*.40 and abs(m2[1]-(oy+fy*k))<ry*size+im.height*.40: skip=True
    if skip: continue   # face, mouth of the cannon, clamp and chest marks stay free
    im.putalpha(im.getchannel('A').filter(ImageFilter.GaussianBlur(.9)))
    L=Image.new('RGBA',(W,H)); L.paste(im,pos); base.alpha_composite(L)
# small sparks of glass
d=ImageDraw.Draw(base)
for i in range(90):
    t=rng.uniform(-np.pi,np.pi); q=size*(.06+.55*far*rng.random()**.6); s=rng.uniform(3,13); X,Y=ox+D[0]+np.cos(t)*q*1.05,oy+D[1]+np.sin(t)*q; w=rng.uniform(0,6.28)
    d.polygon([(X+np.cos(w+j)*s*f,Y+np.sin(w+j)*s*f) for j,f in ((0,1),(1.7,.45),(3.1,.9),(4.6,.4))],fill=(214,246,255,255),outline=(44,120,190,255))
# the flash: spikes that shoot out round the clamp plate, the plate itself stays free
X,Y=ox+665*size/1024,oy+470*size/1024; L=Image.new('RGBA',(W*2,H*2)); e=ImageDraw.Draw(L); n=13
for i in range(n):
    q=i*2*np.pi/n+.16; r0=size*.088; r1=size*(.150+.055*((i*7)%5)/4); w=.085
    P=lambda R,A:(2*(X+np.cos(A)*R),2*(Y+np.sin(A)*R))
    e.polygon([P(r0,q-w),P(r1,q),P(r0,q+w)],fill=(255,255,255,255),outline=(60,150,214,255),width=5)
base.alpha_composite(L.resize((W,H),1))
base.convert('RGB').save(a[2],quality=95)
