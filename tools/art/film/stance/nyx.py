# Nyx drawn sharp: her stance (body and the two ponytails apart, so they swing in the wind as Vega's braid does) and
# her fall. Same poses, same place as the film pictures they replace. nyx.py
import sys,json; sys.path.insert(0,'/tmp/claude-0/s/083671405296/scratchpad/fight')
from bake import *
from multiprocessing import Pool
P='/home/user/project-vega/tools/bridge3d/'; A='/home/user/project-vega/art/characters/nyx/'
TALL=452*1.75*.8; FLOOR,CX=950,430
FALL=[4,6,8,10,12,13,14,17,24,29,35]
# Her skirt and jacket are see-through: where the green ground shines through them, the cloth becomes see-through itself.
Z=2 # cut at twice the size and made smaller afterwards: edges without steps
def free(path,apart=1500):
    a=Image.open(path).convert('RGB'); G=np.median(np.concatenate([np.asarray(a)[:20].reshape(-1,3),np.asarray(a)[:,:12].reshape(-1,3)]),0); a=np.asarray(a.resize((1024*Z,1024*Z),Image.BICUBIC)).astype(float); r,g,b=a[...,0],a[...,1],a[...,2]
    ex=g-np.maximum(r,b); full=G[1]-max(G[0],G[2]); al=1-np.clip((ex-full*.10)/(full*.70),0,1)
    lab,n=nd.label(al>.5); size=nd.sum(al>.5,lab,range(n+1)); big=size.argmax() if n else 0; keep=(lab>0)&((lab==big)|(size[lab]>apart*Z*Z)); al=al*nd.binary_dilation(keep,iterations=3*Z)
    # cloth the green ground shines through becomes see-through itself
    t=np.clip((g-.36*(r+b))/(G[1]-.36*(G[0]+G[2])),0,.8); cloth=np.clip((g-r-6)/16,0,1)*np.clip((g-b+14)/12,0,1)*np.clip((a.max(2)-60)/40,0,1)*(al>.97); cloth*=nd.gaussian_filter((cloth>.3).astype(float),3*Z)>.25; t=nd.gaussian_filter(t*cloth,1.0*Z)*(al>.9)
    F=(a-t[...,None]*G)/np.maximum(1-t,.2)[...,None]; w=np.clip(t/.10,0,1)[...,None]; c=a*(1-w)+F*w; r,g,b=c[...,0],c[...,1],c[...,2]
    warm=r>g*1.05; c=np.dstack([r,np.where(warm,np.minimum(g,b+(r-b)*.52),np.minimum(g,np.maximum(r,b))),b])
    # no green along the outline: near it green never stands above the mean of red and blue, and the soft edge takes the ink just inside
    near=nd.distance_transform_edt(al>.98)<3.5*Z; c[...,1]=np.where(near,np.minimum(c[...,1],(c[...,0]+c[...,2])*.5),c[...,1])
    core=nd.binary_erosion(al>.98,iterations=Z); far,idx=nd.distance_transform_edt(~core,return_indices=True); solid=nd.gaussian_filter(c,(Z,Z,0))[tuple(idx)]; rim=(al>0)&~core&(far<3*Z); c[rim]=solid[rim]*.85
    edge=(al>0)&(al<.98)&~rim; idx=nd.distance_transform_edt(al<.98,return_distances=False,return_indices=True); c[edge]=c[tuple(idx)][edge]*.85
    return np.dstack([np.clip(c,0,255),al*(1-t)*255]).astype('uint8')
def trim(im,small,cx,floor):
    al=im[...,3]>0; idx=nd.distance_transform_edt(~al,return_distances=False,return_indices=True); rgb=im[...,:3][tuple(idx)]; z=round(1024*small)
    rgb=np.asarray(Image.fromarray(rgb).resize((z,z),Image.LANCZOS)); a=np.asarray(Image.fromarray(im[...,3]).resize((z,z),Image.LANCZOS)); ys=np.nonzero((a>6).any(1))[0]; xs=np.nonzero((a>6).any(0))[0]; x0,x1,y0,y1=max(0,xs[0]-3),xs[-1]+4,max(0,ys[0]-3),ys[-1]+4
    out=np.dstack([rgb,a])[y0:y1,x0:x1].copy(); out[...,:3][nd.distance_transform_edt(out[...,3]==0)>8]=0; return out,x0-cx*small,y0-floor*small
# 08 came out a fifth too large: made smaller so that her boots stand as far apart as before and after it (350 film pixels, there 422), on the same spot
LARGE={8:(350/422,254+(CX-250)*422/350,984)}
def one(i):
    k,cx,floor=LARGE.get(i,(1,CX,FLOOR)); return trim(free(A+f'fall/{i:02d}.jpg'),TALL/(452*1.75)*k,cx,floor)
def stance():
    full,body=free(A+'stance/neutral.jpg'),free(A+'stance/body.jpg'); n,m=(np.asarray(Image.open(A+f'stance/{x}.jpg').convert('RGB')).astype(int) for x in ('neutral','body'))
    up=lambda x:np.asarray(Image.fromarray(x.astype('uint8')).resize((1024*Z,1024*Z),Image.BICUBIC)).astype(float); n,m=up(n),up(m); y,x=np.mgrid[0:1024*Z,0:1024*Z]/Z; side=(y<420)&((x<442)|(x>496))&((y<200)|(x<424)|(x>518)) # not the loose hair beside her ears
    hair=(n[...,2]>n[...,1]*1.25)&(n[...,0]>n[...,1]*.95)&(n[...,1]<150)|(n.max(2)<70); over=nd.binary_opening((nd.gaussian_filter(np.abs(n-m).max(2),.8*Z)>34)&hair,iterations=Z)
    d=side&(full[...,3]>0)&((body[...,3]==0)|nd.binary_closing(over,iterations=2*Z)); lab,k=nd.label(d); size=nd.sum(d,lab,range(k+1)); keep=np.isin(lab,[j for j in range(1,k+1) if size[j]>2500*Z*Z]); keep=nd.binary_dilation(keep,iterations=Z)&side&(full[...,3]>0)
    tails=full.copy(); tails[...,3]=(full[...,3]*np.where(body[...,3]>60,nd.gaussian_filter(keep.astype(float),1.0*Z),keep)).astype('uint8'); print('ponytails',[int(q) for q in size if q>2500*Z*Z])
    b=trim(body,1.0,470,982); t=trim(tails,1.0,470,982); gap=6; W=b[0].shape[1]+gap+t[0].shape[1]; W=(W+3)//4*4; H=(max(b[0].shape[0],t[0].shape[0])+3)//4*4; s=np.zeros((H,W,4),'uint8'); s[:b[0].shape[0],:b[0].shape[1]]=b[0]; x=b[0].shape[1]+gap; s[:t[0].shape[0],x:x+t[0].shape[1]]=t[0]
    Image.fromarray(s).save(P+'nyx_stance.png',optimize=True); J={'size':[W,H],'tall':826.0,'body':[0,0,b[0].shape[1],b[0].shape[0],b[1],b[2]],'braid':[x,0,t[0].shape[1],t[0].shape[0],t[1],t[2]],'tip':[307.0,585]}
    json.dump(J,open(P+'nyx_stance.json','w')); print('stance',J)
# Getting up: kneeling she lies exactly where her fall ends. From the crouch on every drawing is laid so that her left boot stands
# on its spot (on the film she drifts eighty pixels), and made as large as the distance of her boots says.
UP=[16,20,24,28,34,38,40,42,48,52,60,61,62,65,78,80,82,84,86,88,90,92,94,100,102,103]
def boots(path):
    a=np.asarray(Image.open(path).convert('RGB').resize((1024,1024))).astype(int); m=~((a[...,1]>a[...,0]+50)&(a[...,1]>a[...,2]+50))&(a.max(2)<110); low=np.array([np.nonzero(m[:,x])[0].max() if m[:,x].any() else 0 for x in range(1024)])
    xs=[x for x in range(200,720) if low[x]>885]; return xs[0],max(x for x in xs if x<700),int(max(low[xs[0]:xs[0]+50]))
def lift(i):
    path=A+f'getup/{i:03d}.jpg'; k,cx,floor=1,CX,FLOOR
    if i>=62:
        left,right,low=boots(path); k=353/(right-left) if i>=78 else 1; cx,floor=left+(CX-253)/k,low+1
    im=free(path); o=trim(im,TALL/(452*1.75)*k,cx,floor)
    c=im[...,:3].astype(int); hair=(im[...,3]>200)&(c[...,2]>c[...,1]*1.3)&(c[...,0]>c[...,1]*1.05)&(c[...,1]<120); hair[int(750*Z):]=False; lab,n=nd.label(nd.binary_opening(hair,iterations=Z)); size=nd.sum(lab>0,lab,range(n+1)); tops=[(np.nonzero((lab==k).any(1))[0][0],k) for k in range(1,n+1) if size[k]>900*Z*Z]; top=min(tops)[0]; whole=np.isin(lab,[k for t,k in tops if t<top+60*Z]); crown=np.nonzero(whole[top:top+int(70*Z)])[1]
    q=TALL/(452*1.75)*k; return o+([(float(np.median(crown))/Z-cx)*q,(floor-top/Z)*q],)
# Her run: nine drawings of one stride and the step into it. Laid so that hips and legs cover the film picture of today
# best (the guide has that picture at the same size), made larger or smaller by what fits. To the left she is the mirrored picture, as before.
RUN=[f'{i:02d}' for i in range(18)]+['in','go','turn'] # turn: her stance with the cannon upright in front of her, 826 pixels tall like the stance
# How far above the road her lowest boot is: where a boot stands it stands (in the film she hovered over her own shadow), between them she flies.
# Her head rises at the push and sinks softly after it, 575 to 626 sheet pixels (it dipped there, January 1).
AIR=[46,26,6,8,5,2,0,6,28,44,16,0,3,2,0,0,6,54,0,0,0]; RK=TALL/(452*1.75)*1.02961; RCX={'in':447.25,'go':447.25}
# Her skin and the pink of her skirt as in her stance: the running drawings came out a little paler and bluer, and it popped when she set off.
SKIN,PINK=np.array([235.,163.,134.]),np.array([174.,126.,158.])
def tone(im):
    c=im[...,:3].astype(float); a=im[...,3]; r,g,b=c[...,0],c[...,1],c[...,2]; ys=np.nonzero((a>150).any(1))[0]; top,h=ys[0],ys[-1]-ys[0]; y=np.arange(im.shape[0])[:,None]
    soft=lambda v,lo,hi:np.clip((v-lo)/(hi-lo),0,1)
    skin=soft(r-b,24,48)*soft(r-g,14,34)*soft(r,90,130)*soft(g-b,2,12); pink=soft(a,200,240)*soft(r-g,10,24)*soft(b-g,4,16)*soft(g,55,85)*((y>top+.40*h)&(y<top+.66*h))*(1-skin)
    for w,want in ((skin,SKIN),(pink,PINK)):
        m=(w>.9)&(a>225)&(r>(165 if want is SKIN else 120)); m[:int(top+(.45 if want is SKIN else .42)*h)]=False
        if m.sum()<800: continue
        k=np.clip(want/np.median(c[m],0),.82,1.12)**(.5 if want is SKIN else .7); w=nd.gaussian_filter(w,.7*Z)[...,None]; c=c*(1-w)+c*k*w
    im=im.copy(); im[...,:3]=np.clip(c,0,255); return im
def dash(k):
    if k=='turn': o=trim(free(A+'run/turn2.jpg'),TALL/826,470,982); return o+([0,596.],[143*TALL/826,842*TALL/826]) # open end of the barrel at 613,140
    path=A+f'run/right-{k}.jpg'; im=tone(free(path)); g=np.asarray(Image.open(A+f'run/guide-right-{k}.jpg').convert('RGB').resize((1024,1024))).astype(int); g=~((g[...,1]>g[...,0]+60)&(g[...,1]>g[...,2]+60)); a0=Image.fromarray(im[...,3]).resize((1024,1024)); best=None
    low=np.zeros((1024,1024),bool); low[600:]=1; cx0=RCX.get(k,495.4)
    for sc in np.arange(.94,1.07,.02):
        z=round(1024*sc); m=np.zeros((1200,1200),bool); q=np.asarray(a0.resize((z,z)))>120; h=min(z,1200); m[:h,:h]=q[:h,:h]; b=g[::4,::4]; w=np.where(low[::4,::4],3.,1.)
        for dy in range(-10,11):
            for dx in range(-10,11):
                t=np.roll(np.roll(m[::4,::4],dy,0),dx,1)[:256,:256]; v=((t&b)*w).sum()/((t|b)*w).sum()
                if best is None or v>best[0]: best=(v,sc,dx*4,dy*4)
    low_=np.nonzero((np.asarray(a0.resize((round(1024*best[1]),)*2))>120).any(1))[0][-1]; dy=950-AIR[RUN.index(k)]/RK-low_-1
    v,sc,dx=best[:3]; print(k,'fit %.2f size %.2f move %d %d'%best,'set down by %d'%(dy-best[3])); o=trim(im,RK*sc,(cx0-dx)/sc,(950-dy)/sc)
    pix=o[0][...,3]>150; end=np.nonzero(pix.any(0))[0][-1]; rows=np.nonzero(pix[:,end-10:end+1].any(1))[0]; tip=[end-6+o[1],-(rows.mean()+o[2])]
    c=im[...,:3].astype(int); hair=(im[...,3]>200)&(c[...,2]>c[...,1]*1.3)&(c[...,0]>c[...,1]*1.05)&(c[...,1]<120); hair[int(360*Z):]=False; hair=nd.binary_opening(hair,iterations=5*Z); ys,xs=np.nonzero(hair); top=ys.min(); band=ys<top+95*Z; right=xs[band].max(); cap=band&(xs>right-105*Z) # her head: the hair at the top right, the ponytails fly to the left
    if k=='in': cap=band # seen straight from behind
    return o+([(float(np.median(xs[cap]))/Z*sc+dx-cx0)*RK,(950-dy-top/Z*sc)*RK],tip)
# Her victory hop, four drawings, as the film lays them (guides of nyx_hop.py: 1.5 times as large, floor 985, middle 440)
def spring(k): return trim(tone(free(A+f'hop/{k}.jpg')),TALL/(452*1.5),440,985)
# Where the sole of the lower boot is, from her middle: so the game and its test know how far a standing boot slides over the road
def sole(p): a=p[0][...,3]>150; b=np.nonzero(a.any(1))[0][-1]; x=np.nonzero(a[max(0,b-14):b+1].any(0))[0]; return round(float((x.min()+x.max())/2+p[1]),1)
def pack(parts,name,**more):
    W=2048; x=y=row=0; place=[]
    for k in sorted(range(len(parts)),key=lambda k:-parts[k][0].shape[0]):
        h,w=parts[k][0].shape[:2]
        if x+w>W: x=0; y+=row+8; row=0
        place.append((k,x,y)); x+=w+8; row=max(row,h)
    H=(y+row+3)//4*4; sheet=np.zeros((H,W,4),'uint8'); clip=[None]*len(parts)
    for k,x,y in place:
        o,ox,oy=parts[k][:3]; h,w=o.shape[:2]; sheet[y:y+h,x:x+w]=o; clip[k]=[int(x),int(y),int(w),int(h),round(float(ox),1),round(float(oy),1)]
    Image.fromarray(sheet).save(P+'nyx_'+name+'.png',optimize=True); json.dump({'size':[W,H],'tall':TALL,name:clip,**more},open(P+'nyx_'+name+'.json','w')); print('sheet',W,H)

if __name__=='__main__':
    what=sys.argv[1:] or ['stance','fall','up']
    if 'stance' in what: stance()
    with Pool(4) as pool:
        if 'fall' in what: pack(pool.map(one,FALL),'fall')
        if 'hop' in what: pack(pool.map(spring,[1,2,3,4]),'hop')
        if 'run' in what: parts=pool.map(dash,RUN); pack(parts,'run',heads=[[round(float(v),1) for v in p[3]] for p in parts],tips=[[round(float(v),1) for v in p[4]] for p in parts],soles=[sole(p) for p in parts])
        if 'up' in what:
            import os; UP=[i for i in UP if os.path.exists(A+f'getup/{i:03d}.jpg')]; parts=pool.map(lift,UP); pack(parts,'up',head=[[round(v,1) for v in p[3]] for p in parts]); print('drawings',UP)
