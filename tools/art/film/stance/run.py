# Her run, today's poses drawn sharp: cuts the sixteen drawings out, lines each up
# with the film frame it replaces, and packs them on one sheet.
import sys,json; sys.path.insert(0,'/tmp/claude-0/s/083671405296/scratchpad/fight')
from bake import *
from multiprocessing import Pool
P='/home/user/project-vega/tools/bridge3d/'; A='/home/user/project-vega/art/characters/vega/run/'
K=1.75; FLOOR=965; CX={'right':440,'left':584,'right_in':512,'right_out':512,'left_in':512,'left_out':512}; SMALL=.8
d=json.load(open(P+'vega_film.json'))['play']; sh=np.asarray(Image.open(P+'vega_play.png').convert('RGBA').getchannel('A'))
def old(n,i):
    f=d['clips'][n][i]; m=Image.fromarray(sh[f[1]:f[1]+f[3],f[0]:f[0]+f[2]]).resize((round(f[2]*K),round(f[3]*K))); o=Image.new('L',(1024,1024)); o.paste(m,(round(CX[n]+f[4]*K),round(FLOOR+f[5]*K))); return np.asarray(o)>120
# The four steps between stance and run: which film frame each one replaces.
STEPS=[('right_in',0),('right_out',2),('left_in',0),('left_out',1)]
def one(job):
        n,i=job
        im=cut(A+(f'{n}-{i:02d}.jpg' if n in ('right','left') else n.replace('_','-')+'.jpg')).copy(); g=old(n,i); 
        # compare hips and legs only: cannon and braid are drawn anew
        best=None
        for s in np.arange(.94,1.09,.02):
            m=np.asarray(Image.fromarray(im[...,3]).resize((round(1024*s),)*2)); q=np.zeros((1200,1200)); h=min(1200,m.shape[0]); q[:h,:h]=m[:h,:h]>120
            t=np.zeros((1200,1200)); t[470:1024,:1024]=g[470:]
            # overlap minus what sticks out below the belt
            for dy in range(-10,11,2):
                for dx in range(-10,11,2):
                    qq=np.roll(np.roll(q[::4,::4],dy,0),dx,1); a=qq[118:]; b=t[::4,::4][118:]; v=(a*b).sum()/np.maximum(a,b).sum()
                    if best is None or v>best[0]: best=(v,s,dx*4,dy*4)
        v,s,dx,dy=best; print(n,i,'fit %.2f size %.2f move %d %d'%best)
        # white hair, white in all sixteen
        c=im[...,:3].astype(int); hair=(im[...,3]>200)&(c.min(2)>165)&(c.max(2)-c.min(2)<40); w=np.median(im[hair][:,:3],0); im[...,:3]=np.clip(im[...,:3]*(np.array([219.,214.,214.])/w)**.8,0,255).astype('uint8')
        # colour bled outwards, so shrinking makes no dark edge
        al=im[...,3]>0; idx=nd.distance_transform_edt(~al,return_distances=False,return_indices=True); rgb=im[...,:3][tuple(idx)]
        z=round(1024*s*SMALL); rgb=np.asarray(Image.fromarray(rgb).resize((z,z),Image.LANCZOS)); a=np.asarray(Image.fromarray(im[...,3]).resize((z,z),Image.LANCZOS))
        # where her head is, so the game can glide it from drawing to drawing
        c=rgb.astype(int); hr=(a>200)&(c.min(2)>150)&(c.max(2)-c.min(2)<45); hr=nd.binary_opening(nd.binary_closing(hr,iterations=5),iterations=3); lab,k=nd.label(hr); hr=lab==(np.argmax(nd.sum(hr,lab,range(1,k+1)))+1); hy=np.nonzero(hr.sum(1)>30)[0][0]; hx=np.nonzero(hr[hy:hy+45].any(0))[0].mean()
        ys=np.nonzero((a>6).any(1))[0]; xs=np.nonzero((a>6).any(0))[0]; x0,x1,y0,y1=xs[0]-3,xs[-1]+4,ys[0]-3,ys[-1]+4
        out=np.dstack([rgb,a])[y0:y1,x0:x1].copy(); out[...,:3][nd.distance_transform_edt(out[...,3]==0)>8]=0
        return ((n,out,x0+dx*SMALL-CX[n]*SMALL,y0+dy*SMALL-FLOOR*SMALL),(im,g,s,dx,dy),(hx+dx*SMALL-CX[n]*SMALL,FLOOR*SMALL-hy-dy*SMALL))
with Pool(8) as pool: got=pool.map(one,[(n,i) for n in ('right','left') for i in range(0,16,2)]+STEPS)
parts=[k[0] for k in got]
o=Image.new('RGB',(2400,1440))
for k,(im,g,s,dx,dy) in enumerate([k[1] for k in got]):
    m=np.asarray(Image.fromarray(im[...,3]).resize((round(1024*s),)*2)); q=np.zeros((1100,1100),bool); h=m.shape[0]; q[:h,:h]=m>120; q=np.roll(np.roll(q,dy,0),dx,1)[:1024,:1024]
    o.paste(Image.fromarray(np.dstack([g*255,q*255,g*0]).astype('uint8')).crop((130,150,894,1024)).resize((295,338)),(k%8*300,k//8*480))
o.save(S+'shots/fit.png')
W=2048; x=y=row=0; place=[]; order=sorted(range(20),key=lambda k:-parts[k][1].shape[0])
for k in order:
    h,w=parts[k][1].shape[:2]
    if x+w>W: x=0; y+=row+8; row=0
    place.append((k,x,y)); x+=w+8; row=max(row,h)
H=(y+row+3)//4*4; sheet=np.zeros((H,W,4),'uint8'); clips={'right':[None]*8,'left':[None]*8,'steps':[None]*4}
for k,x,y in place:
    n,o,ox,oy=parts[k]; h,w=o.shape[:2]; sheet[y:y+h,x:x+w]=o; (clips['steps'] if k>15 else clips[n])[k%8]=[int(x),int(y),int(w),int(h),round(float(ox),1),round(float(oy),1)]
Image.fromarray(sheet).save(P+'vega_run.png',optimize=True); json.dump({'heads':{n:[[round(float(v),1) for v in got[(0 if n=='right' else 8)+k][2]] for k in range(8)] for n in ('right','left')},'size':[W,H],'tall':452*K*SMALL,**clips},open(P+'vega_run.json','w')); print('sheet',W,H)
o=Image.new('RGB',(2400,1180),(150,140,130))
for r,n in enumerate(('right','left')):
    for j,f in enumerate(clips[n]):
        p=Image.fromarray(sheet[f[1]:f[1]+f[3],f[0]:f[0]+f[2]]); o.paste(p,(int(j*290+(110 if n=='right' else 210)+f[4]*.8),int(565+r*580+f[5]*.8)),p) if 0 else o.paste(p.resize((int(f[2]*.75),int(f[3]*.75))),(int(j*290+(110 if n=='right' else 200)+f[4]*.75),int(560+r*590+f[5]*.75)),p.resize((int(f[2]*.75),int(f[3]*.75))))
o.save(S+'shots/look3.png')
# The open end of her barrel in every drawing, so that every shot leaves it (January 1)
def tip(c,side):
    x,y,w,h,ox,oy=c; a=np.asarray(sheet)[y:y+h,x:x+w,3]>150; a=a[:int(h*.45)]; cols=np.nonzero(a.any(0))[0]; e=cols[-1] if side>0 else cols[0]; rows=np.nonzero((a[:,e-10:e+1] if side>0 else a[:,e:e+11]).any(1))[0]; return [round(float(e+ox-6*side),1),round(float(-(rows.mean()+oy)),1)]
j=json.load(open(P+'vega_run.json')); j['tips']={'right':[tip(c,1) for c in j['right']],'left':[tip(c,-1) for c in j['left']],'steps':[tip(c,1 if i<2 else -1) for i,c in enumerate(j['steps'])]}
def sole(c): x,y,w,h,ox,oy=c; a=np.asarray(sheet)[y:y+h,x:x+w,3]>150; b=np.nonzero(a.any(1))[0][-1]; x=np.nonzero(a[max(0,b-14):b+1].any(0))[0]; return round(float((x.min()+x.max())/2+ox),1) # where her lower boot is, for the test that it does not slide
j['soles']={n:[sole(c) for c in j[n]] for n in ('right','left')}; json.dump(j,open(P+'vega_run.json','w'))
