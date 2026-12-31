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
    y0,y1=np.where(m.any(1))[0][[0,-1]]; x0,x1=np.where(m.any(0))[0][[0,-1]]; pad=9
    y0,y1,x0,x1=max(0,y0-pad),min(size-1,y1+pad),max(0,x0-pad),min(size-1,x1+pad)
    if min(y1-y0,x1-x0)<26: continue
    mm=Image.fromarray((m[y0:y1+1,x0:x1+1]*255).astype(np.uint8)); Z=3; big=(mm.width*Z,mm.height*Z)
    q3=np.asarray(mm.resize(big,Image.BICUBIC).filter(ImageFilter.GaussianBlur(9)),float); full=np.clip((q3-118)/20,0,1); inner=np.clip((q3-118-58)/20,0,1); core=np.clip((q3-118-104)/20,0,1)
    pic=np.asarray(Image.fromarray(rgba[y0:y1+1,x0:x1+1],'RGBA').resize(big,Image.BICUBIC),float).copy()
    pc,pa=pic[...,:3],pic[...,3]/255; near0=pa<.3; pc[near0]=(150,206,240)
    pa=np.maximum(pa,.45); light=(inner-core)[...,None]; pc=pc*(1-light)+np.array([222,248,255.])*light; pa=np.maximum(pa,inner-core)
    ink=(full-inner)[...,None]; pc=pc*(1-ink)+np.array([18,40,74.])*ink; pa=np.maximum(pa,full-inner)*full
    p=np.dstack([pc,pa*255]).clip(0,255).astype(np.uint8)
    mid=np.array([(x0+x1)/2,(y0+y1)/2]); d=mid-D; dist=np.hypot(*d); u=d/max(dist,1); pieces.append((rng.random(),p,mid,u,dist))
for near,p,mid,u,dist in sorted(pieces,key=lambda v:v[0]):
    grow=1+far*(.15+.85*near**2); im=Image.fromarray(p,'RGBA'); im=im.rotate(rng.uniform(-75,75)*far,expand=True,resample=Image.BICUBIC); im=im.resize((max(2,round(im.width*grow/3)),max(2,round(im.height*grow/3))),1)
    go=D+u*(dist*(1+1.05*far)+far*size*(.08+.16*near))+np.array([0,far*size*.02]); pos=(round(ox+go[0]-im.width/2),round(oy+go[1]-im.height/2))
    m2=(pos[0]+im.width/2,pos[1]+im.height/2); skip=False
    for fx,fy,rx,ry in ((512,262,.085,.085),(345,600,.085,.085),(665,470,.10,.10),(505,425,.07,.05)):
        if abs(m2[0]-(ox+fx*k))<rx*size+im.width*.40 and abs(m2[1]-(oy+fy*k))<ry*size+im.height*.40: skip=True
    if skip: continue   # face, mouth of the cannon, clamp and chest marks stay free
    L=Image.new('RGBA',(W,H)); L.paste(im,pos); base.alpha_composite(L)
# small sparks of glass
d=ImageDraw.Draw(base)
for i in range(90):
    t=rng.uniform(-np.pi,np.pi); q=size*(.06+.55*far*rng.random()**.6); s=rng.uniform(3,13); X,Y=ox+D[0]+np.cos(t)*q*1.05,oy+D[1]+np.sin(t)*q; w=rng.uniform(0,6.28)
    d.polygon([(X+np.cos(w+j)*s*f,Y+np.sin(w+j)*s*f) for j,f in ((0,1),(1.7,.45),(3.1,.9),(4.6,.4))],fill=(214,246,255,255),outline=(44,120,190,255))
# long small splinters shoot outward from the clamp on all sides: here the shield was. The plate and the arm stay clean.
X,Y=ox+665*size/1024,oy+470*size/1024; L=Image.new('RGBA',(W*3,H*3)); e=ImageDraw.Draw(L); n=int(26-10*min(far,1))
for i in range(n):
    q=i*2*np.pi/n+rng.uniform(-.10,.10); r0=size*(.095+.10*far*rng.random()+(.05 if far>1 else 0)); ln=size*rng.uniform(.022,.060); w=size*rng.uniform(.007,.014); u=np.array([np.cos(q),np.sin(q)]); v=np.array([-u[1],u[0]]); c0=np.array([X,Y])+u*r0
    if any(abs(c0[0]+u[0]*ln/2-(ox+fx*k))<rx*size and abs(c0[1]+u[1]*ln/2-(oy+fy*k))<ry*size for fx,fy,rx,ry in ((345,600,.12,.12),(512,275,.13,.13),(505,425,.085,.075))): continue
    P=lambda s,h:tuple(3*(c0+u*ln*s+v*w*h)); shape=[P(0,.1),P(.35,1),P(1,.1),P(.45,-.9)]
    e.polygon(shape,fill=(150,214,248,255)); e.polygon([shape[0],shape[1],shape[2]],fill=(226,249,255,255)); e.line(shape+shape[:2],fill=(18,40,74,255),width=7,joint='curve')
base.alpha_composite(L.resize((W,H),1))
base.convert('RGB').save(a[2],quality=95)
