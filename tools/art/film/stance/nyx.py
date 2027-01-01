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
if __name__=='__main__':
    stance()
    with Pool(4) as pool: parts=pool.map(one,FALL)
    W=2048; x=y=row=0; place=[]
    for k in sorted(range(len(parts)),key=lambda k:-parts[k][0].shape[0]):
        h,w=parts[k][0].shape[:2]
        if x+w>W: x=0; y+=row+8; row=0
        place.append((k,x,y)); x+=w+8; row=max(row,h)
    H=(y+row+3)//4*4; sheet=np.zeros((H,W,4),'uint8'); clip=[None]*len(parts)
    for k,x,y in place:
        o,ox,oy=parts[k]; h,w=o.shape[:2]; sheet[y:y+h,x:x+w]=o; clip[k]=[int(x),int(y),int(w),int(h),round(float(ox),1),round(float(oy),1)]
    Image.fromarray(sheet).save(P+'nyx_fall.png',optimize=True); json.dump({'size':[W,H],'tall':TALL,'fall':clip},open(P+'nyx_fall.json','w')); print('sheet',W,H)
