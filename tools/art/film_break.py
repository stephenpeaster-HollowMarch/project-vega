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
solid=np.clip(al*(1-g)+al*g*.62,0,1); tone=c*(1-g[...,None])+g[...,None]*(c*.70+np.array([70,120,160.])*.30)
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
    face=(ox+512*k,oy+262*k); m2=(pos[0]+im.width/2,pos[1]+im.height/2)
    if abs(m2[0]-face[0])<.13*size+im.width*.42 and abs(m2[1]-face[1])<.09*size+im.height*.42: continue   # his face stays free
    im.putalpha(im.getchannel('A').filter(ImageFilter.GaussianBlur(.9)))
    L=Image.new('RGBA',(W,H)); L.paste(im,pos); base.alpha_composite(L)
# small sparks of glass
d=ImageDraw.Draw(base)
for i in range(90):
    t=rng.uniform(-np.pi,np.pi); q=size*(.06+.55*far*rng.random()**.6); s=rng.uniform(3,13); X,Y=ox+D[0]+np.cos(t)*q*1.05,oy+D[1]+np.sin(t)*q; w=rng.uniform(0,6.28)
    d.polygon([(X+np.cos(w+j)*s*f,Y+np.sin(w+j)*s*f) for j,f in ((0,1),(1.7,.45),(3.1,.9),(4.6,.4))],fill=(214,246,255,255),outline=(44,120,190,255))
# the flash on the clamp, in drawn steps
X,Y=ox+640*size/1024,oy+508*size/1024
for rad,col in ((.082,(120,214,255,110)),(.058,(190,240,255,190)),(.034,(255,255,255,255))):
    L=Image.new('RGBA',(W*2,H*2)); e=ImageDraw.Draw(L); n=11; pts=[]
    for i in range(n*2): R=size*rad*(1.55 if i%2==0 else .72)*(1+.25*np.sin(i*2.7)); pts.append((2*(X+np.cos(i*np.pi/n+.2)*R),2*(Y+np.sin(i*np.pi/n+.2)*R)))
    e.polygon(pts,fill=col); base.alpha_composite(L.resize((W,H),1))
base.convert('RGB').save(a[2],quality=95)
