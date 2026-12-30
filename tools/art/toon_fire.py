# The drawn explosion and the drawn flames (art/effects/toon), cut out of the
# blue and laid out like the sheets they replace.
import numpy as np, subprocess, tempfile, os
from PIL import Image
from scipy import ndimage as nd
R='/home/user/project-vega/'; A=R+'art/effects/toon/'; P=R+'tools/bridge3d/'
def key(im):
    a=np.asarray(im.convert('RGB')).astype(float); r,g,b=a[...,0],a[...,1],a[...,2]; ex=b-np.maximum(r,g); al=1-np.clip((ex-28)/120,0,1)
    b=np.minimum(b,np.maximum(r,g)*1.02+4); c=np.dstack([r,g,b]); soft=al<.97; idx=nd.distance_transform_edt(soft,return_distances=False,return_indices=True); s=c[tuple(idx)]; c[soft]=s[soft]*.92
    return np.dstack([np.clip(c,0,255),al*255])
def size(a,w,h):
    p=np.dstack([a[...,:3]*a[...,3:]/255,a[...,3]]); q=np.dstack([np.asarray(Image.fromarray(p[...,k].astype('float32')).resize((w,h),Image.LANCZOS)) for k in range(4)]); q=np.clip(q,0,255); return np.dstack([np.clip(np.where(q[...,3:]>1,q[...,:3]*255/np.maximum(q[...,3:],1),0),0,255),q[...,3]])
def bleed(o):
    d,i=nd.distance_transform_edt(o[...,3]<3,return_indices=True); c=o[...,:3][tuple(i)]; c[d>10]=0; o[...,:3]=np.where((o[...,3]<3)[...,None],c,o[...,:3]); return o
def main():
    with tempfile.TemporaryDirectory() as t:
        for n in ('rises','fades'): subprocess.run(['ffmpeg','-v','error','-y','-i',A+f'boom-{n}.mp4',f'{t}/{n}%03d.png'],check=True)
        PICKS=[('rises',n) for n in (3,8,14,20,26,32,38,45,54,68)]+[('fades',n) for n in (14,24,32,39,46,54,64,74,84,96)]
        sheet=np.asarray(Image.open(P+'siege.png').convert('RGBA')).astype(float).copy(); C=384; sheet[:1536,:1920]=0
        # Smoke and dust in four ages, light above, dark below: they break apart, they never fade.
        m=key(Image.open(A+'smoke.jpg')); H,Wd=m.shape[:2]; sheet[1600:1984,1270:2038]=0
        for k in range(8):
            x0,y0=k%4*Wd//4,k//4*H//2; c=m[y0:y0+H//2,x0:x0+Wd//4]; ys,xs=np.nonzero(c[...,3]>120); r=int(max(np.ptp(xs),np.ptp(ys))/2)+6; cx,cy=(xs.min()+xs.max())//2,(ys.min()+ys.max())//2
            pad=np.zeros((c.shape[0]+2*r,c.shape[1]+2*r,4)); pad[r:-r,r:-r]=c; q=pad[cy:cy+2*r,cx:cx+2*r]; w=[150,186,188,188][k%4]; o=(192-w)//2; sheet[1600+k//4*192+o:1600+k//4*192+o+w,1270+k%4*192+o:1270+k%4*192+o+w]=size(q,w,w)
        for k,(n,f) in enumerate(PICKS):
            a=key(Image.open(f'{t}/{n}{f:03d}.png')); w=round(C*.80); q=size(a,w,w); x=k%5*C+(C-w)//2; ground=round(.88*C); y=k//5*C+ground-round(.872*w); top=max(k//5*C,y); sheet[top:y+w,x:x+w]=q[top-y:][:y+w-top]
    Image.fromarray(bleed(sheet).astype('uint8')).save(P+'siege.png',optimize=True)
    # Two more explosions to choose from: a round burst and a wide ground blast.
    for name,mp4,picks,foot,w in (('siege_b','burst.mp4',(0,2,4,6,8,10,13,17,22,27,32,38,44,50,56,62,68,75,83,92),.5,.98),('siege_c','ground.mp4',(0,1,2,4,6,9,12,16,20,25,31,38,45,50,56,63,70,78,86,96),.70,1.0)):
        o=sheet.copy(); o[:1536,:1920]=0; C=384; W=round(C*w)
        with tempfile.TemporaryDirectory() as t:
            subprocess.run(['ffmpeg','-v','error','-y','-i',A+mp4,f'{t}/%03d.png'],check=True)
            for k,f in enumerate(picks):
                q=key(Image.open(f'{t}/{f+1:03d}.png')); n=len(q); x=np.arange(n)/n; q[...,3]*=(np.clip(x/.07,0,1)*np.clip((1-x)/.07,0,1))[None,:]*np.clip(x/.05,0,1)[:,None]*np.clip((1-x)/.03,0,1)[:,None]; q=size(q,W,W); x=k%5*C+(C-W)//2; top=k//5*C+(round(.88*C)-round(foot*W) if foot>.6 else (C-W)//2); y0=max(k//5*C,top); y1=min(k//5*C+C,top+W); o[y0:y1,x:x+W]=q[y0-top:y1-top]
        Image.fromarray(bleed(o).astype('uint8')).save(P+name+'.png',optimize=True)
    # Flame tongues that lick up between the ranks: the middle of the ground blast.
    o=np.zeros((1024,1024,4))
    with tempfile.TemporaryDirectory() as t:
        subprocess.run(['ffmpeg','-v','error','-y','-i',A+'ground.mp4',f'{t}/%03d.png'],check=True)
        for k in range(16):
            q=key(Image.open(f'{t}/{4+k*3:03d}.png')); r,g=q[...,0],q[...,1]; q=q[8:334,77:403]
            # Only fire: stones and sand coloured dust are duller than any flame.
            sat=(q[...,:3].max(2)-q[...,:3].min(2))/np.maximum(q[...,:3].max(2),1); hot=(q[...,:3].max(2)>215)&((sat>.55)|(q[...,:3].min(2)>150)); lab,n=nd.label(nd.binary_closing(hot,iterations=2))
            y,x=np.mgrid[0:326,0:326]; big=nd.sum(hot,lab,range(1,n+1)) if n else []; ok=np.zeros(326*326,bool).reshape(326,326)
            for i,s in enumerate(big):
                if s>60: ok|=lab==i+1
            q[...,3]*=nd.gaussian_filter(nd.binary_dilation(ok,iterations=3).astype(float),.8); q[...,3]*=np.clip(np.minimum(x,325-x)/16,0,1)
            # A round foot instead of a straight cut, with the orange rim all around.
            foot=(y-(322-52*(np.abs(x-163)/163)**2.0))+3*np.sin(x*.21+k*2.1); rim=(foot>-9)&(foot<=0); q[rim,:3]=q[rim,:3]*.25+np.array([255,118,22])*.75; q[...,3]*=np.clip(-foot,0,1)
            o[k//4*256:k//4*256+256,k%4*256:k%4*256+256]=size(q,256,256)
    Image.fromarray(bleed(o).astype('uint8')).save(P+'tongues.png',optimize=True)
    # The flamethrower: the sixteen pictures that close to the smoothest loop.
    with tempfile.TemporaryDirectory() as t:
        subprocess.run(['ffmpeg','-v','error','-y','-i',A+'jet.mp4',f'{t}/%03d.png'],check=True); n=len(os.listdir(t)); small=[np.asarray(Image.open(f'{t}/{i+1:03d}.png').convert('RGB').resize((68,120))).astype(float) for i in range(n)]
        cost=lambda s: abs(small[s]-small[s+32]).mean(); s=min(range(8,n-36),key=cost); print('loop from',s,cost(s)); o=np.zeros((1792,1024,4))
        for k in range(16): o[k//4*448:k//4*448+448,k%4*256:k%4*256+256]=size(key(Image.open(f'{t}/{s+k*2+1:03d}.png')),256,448)
    Image.fromarray(bleed(o).astype('uint8')).save(P+'flame.png',optimize=True)
    a=key(Image.open(A+'puffs.jpg')); o=np.zeros((1024,1024,4))
    for k in range(16):
        x,y=k%4*256,k//4*256; c=a[y:y+256,x:x+256]; m=c[...,3]>100; ys,xs=np.nonzero(m); cx,cy=(xs.min()+xs.max())/2,(ys.min()+ys.max())/2; big=max(np.ptp(xs),np.ptp(ys))+8
        # every ball the same width, turning about its middle
        pad=np.zeros((512,512,4)); pad[128:384,128:384]=c; h=big/2; box=pad[int(128+cy-h):int(128+cy+h),int(128+cx-h):int(128+cx+h)]; w=round(222*min(1,.86+.02*k)); o[y+(256-w)//2:y+(256-w)//2+w,x+(256-w)//2:x+(256-w)//2+w]=size(box,w,w)
    Image.fromarray(bleed(o).astype('uint8')).save(P+'puffs_toon.png',optimize=True)
if __name__=="__main__": main()
