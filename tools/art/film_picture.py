"""Start pictures for the duel films: the approved robot, pixel for pixel, on the empty bridge.
cut(view) -> RGBA of him alone. place(bridge, view, shield, foot, tall, out)"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from collections import deque
import os
FLAT,LEAN=(float(v) for v in os.environ.get('SUN','.27,1.55').split(','))   # how long and how slanted the shadows are
V='art/bosses/dreadnought/views/'
def cut(f=V+'p2-bare-front.jpg'):
    a=Image.open(f).convert('RGB'); x=np.asarray(a).astype(float); bg=np.median(np.concatenate([x[:40].reshape(-1,3),x[-40:].reshape(-1,3)]),0)
    d=np.abs(x-bg).max(2); near=(d<17)
    # outside: background reached from the edge, and closed holes that are plainly background
    lab=np.zeros(near.shape,int); n=0; H,W=near.shape; big=np.zeros(near.shape,bool)
    for sy in range(0,H,3):
        for sx in range(0,W,3):
            if near[sy,sx] and not lab[sy,sx]:
                n+=1; q=deque([(sy,sx)]); lab[sy,sx]=n; c=[]
                while q:
                    y,z=q.popleft(); c.append((y,z))
                    for u,v in ((y+1,z),(y-1,z),(y,z+1),(y,z-1)):
                        if 0<=u<H and 0<=v<W and near[u,v] and not lab[u,v]: lab[u,v]=n; q.append((u,v))
                if len(c)>45 and (len(c)>1200 or np.mean([d[u] for u in c])<7): yy,xx=zip(*c); big[list(yy),list(xx)]=True
    grown=np.asarray(Image.fromarray((big*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5)))>0
    soft=np.clip((d-8)/60,0,1); al=np.where(big,0,np.where(grown,soft,1.0)); al=np.asarray(Image.fromarray((al*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.5))).astype(float)/255
    yy,xx=np.mgrid[0:H,0:W]; spots=np.zeros(near.shape,bool)
    for cx,cy,rr in ((118,408,20),(270,605,11),(748,605,13)): spots|=(xx-cx)**2+(yy-cy)**2<rr*rr
    body=(yy>640)|(xx>330)                       # not the blade, not the sparks round the stump
    left=(d<34)&(x.min(2)>180)&(al>.05)&(spots|(grown&body)); al=np.where(left,0,al)
    c=(x-bg*(1-al[...,None]))/np.maximum(al[...,None],.15); return Image.fromarray(np.dstack([c.clip(0,255),al*255]).astype(np.uint8),'RGBA')
def shield(size):
    """the approved shield as light and glass: (solid colour, solid alpha, glass alpha, glow), same frame as the robot"""
    m=Image.open('art/bosses/dreadnought/hold/shield-master.png'); k=.6076*.9*size/1024; X,Y=660*size/1024,490*size/1024
    L=Image.new('RGBA',(size,size)); L.paste(m.resize((round(m.width*k),round(m.height*k)),1),(round(X-480.2*k),round(Y-516.8*k))); p=np.asarray(L).astype(float); c,al=p[...,:3],p[...,3]/255
    blur=lambda q,r:np.asarray(Image.fromarray((q.clip(0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))).astype(float)/255
    g=np.clip(1-abs(c-np.array([146,192,240])).sum(2)/60,0,1); g=np.asarray(Image.fromarray((g*255).astype(np.uint8)).filter(ImageFilter.MedianFilter(7))).astype(float)/255; g=blur(g,.8)
    glow=blur(np.clip((c.min(2)-185)/50,0,1)*al*(1-g),size/170); return c,al,g,glow
def place(bridge,out,foot=1500,tall=1060,x=540,with_shield=True,view=V+'p2-bare-front.jpg',W=1080,H=1920):
    """foot: where he stands on the picture, tall: horns to toes in pixels, x: his middle"""
    B=Image.open(bridge).convert('RGB').resize((W,H),1); r=cut(view); k=tall/865; size=round(1024*k); r=r.resize((size,size),1); ox,oy=round(x-512*k),round(foot-945*k)
    b=np.asarray(B).astype(float); sh=Image.new('L',(W*2,H*2),0); d=ImageDraw.Draw(sh); e=lambda cx,cy,rx,ry,v:d.ellipse([2*(ox+(cx-rx)*k),2*(oy+(cy-ry)*k),2*(ox+(cx+rx)*k),2*(oy+(cy+ry)*k)],fill=v)
    # his own shape, shield and blade included, lies flat on the road, away from the sun at the upper left
    full=np.asarray(r)[...,3].copy()
    if with_shield: full=np.maximum(full,(shield(size)[1]*150).astype(np.uint8))
    if not os.environ.get('BLADE_SHADOW'): full[round(585*k):,:round(262*k)]=0   # the plasma blade is light, it throws no shadow
    # The sun stands in front of him at the upper left, so it falls behind him to the right: one shape, one tone.
    m=Image.fromarray(full).crop((0,0,size,round(945*k))); h2=round(945*k*FLAT); lean=LEAN; m=m.resize((size,h2),1); wide=size+round(h2*lean)
    m=m.transform((wide,h2),Image.AFFINE,(1,lean,-lean*h2,0,1,0)); s2=Image.new('L',(W,H),0); s2.paste(m,(ox,round(foot-22*k)-h2)); d=ImageDraw.Draw(s2)
    for cx,w2 in ((292,122),(732,122)): d.ellipse([ox+(cx-w2)*k,oy+898*k,ox+(cx+w2+14)*k,oy+953*k],fill=255)   # under the soles
    s2=s2.filter(ImageFilter.GaussianBlur(3)).point(lambda v:255 if v>118 else round(v*2.16)); far=np.asarray(s2.filter(ImageFilter.GaussianBlur(1.0))).astype(float)/255*.58; under=far
    sh=np.maximum(far,under)[...,None]; b=b*(1-sh*np.array([.86,.80,.66]))
    I=Image.fromarray(b.clip(0,255).astype(np.uint8)).convert('RGBA'); I.alpha_composite(Image.new('RGBA',(W,H)),(0,0)); L=Image.new('RGBA',(W,H)); L.paste(r,(ox,oy)); I.alpha_composite(L); b=np.asarray(I.convert('RGB')).astype(float)
    # the blade lights the road under it
    if with_shield:
        c,al,g,glow=shield(size); f=lambda q:np.asarray(Image.fromarray(q.clip(0,255).astype(np.uint8))); pad=np.zeros((H,W)); 
        def put(q):
            o=np.zeros((H,W)+q.shape[2:]); y0,x0=max(0,oy),max(0,ox); y1,x1=min(H,oy+size),min(W,ox+size); o[y0:y1,x0:x1]=q[y0-oy:y1-oy,x0-ox:x1-ox]; return o
        c,al,g,glow=put(c),put(al),put(g),put(glow); warm=np.clip((np.minimum(b[...,0],b[...,1])-b[...,2]-60)/60,0,1)[...,None]*(np.clip(b[...,1]/200,0,1)[...,None])
        tint=(b*np.array([.70,.80,.94])+np.array([0,14,40.]))*(1-warm)+(b*np.array([.97,.95,1.])+np.array([0,8,20.]))*warm; o=np.where((al>0)[...,None],g[...,None]*tint+(1-g[...,None])*(c*.94+b*.06),b); b=o*al[...,None]+b*(1-al[...,None])
        b=255-(255-b)*(1-np.clip(glow*1.2,0,1)[...,None]*np.array([.28,.60,.76]))
    Image.fromarray(b.clip(0,255).astype(np.uint8)).save(out,quality=95); return b
if __name__=='__main__':
    import sys; a=sys.argv; place(a[1],a[2],*[float(v) for v in a[3:6]],with_shield=len(a)<7 or a[6]!='bare')
