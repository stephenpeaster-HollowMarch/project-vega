# Her fall and her hop, today's poses drawn sharp: sixteen drawings, each lined up with the
# film frame it replaces, packed on one sheet.
import sys,json; sys.path.insert(0,'/tmp/claude-0/s/083671405296/scratchpad/fight')
from bake import *
from multiprocessing import Pool
P='/home/user/project-vega/tools/bridge3d/'; A='/home/user/project-vega/art/characters/vega/fall/'
TALL=452*1.75*.8
# film, its frames, size, floor and middle of the drawings
SETS={'fall':([4,6,9,11,12,14,17,25,29,30,31,34],1.75,950,490),'hop':([2,3,4,6],1.5,990,470)}
d=json.load(open(P+'vega_film.json'))['scene']; sh=np.asarray(Image.open(P+'vega_scene.png').convert('RGBA').getchannel('A'))
def old(n,i):
    _,K,FLOOR,CX=SETS[n]; f=d['clips'][n][i]; q=K*f[6]; m=Image.fromarray(sh[f[1]:f[1]+f[3],f[0]:f[0]+f[2]]).resize((round(f[2]*q),round(f[3]*q))); o=Image.new('L',(1024,1024)); o.paste(m,(round(CX+f[4]*q),round(FLOOR+f[5]*q))); return np.asarray(o)>120
def one(job):
    n,i=job; _,K,FLOOR,CX=SETS[n]; SMALL=TALL/452/K
    im=cut(A.replace('fall',n)+(f'{i:02d}.jpg' if n=='fall' else f'{i}.jpg'),apart=4000).copy(); g=old(n,i); a=im[...,3]>120; edge=480 if n=='hop' else 560 if i<29 else 640; best=None
    for dy in range(-6,7):
        for dx in range(-6,7):
            q=np.roll(np.roll(a[::3,::3],dy,0),dx,1)[:,:edge//3]; b=g[::3,::3][:,:edge//3]; v=(q&b).sum()/(q|b).sum()
            if best is None or v>best[0]: best=(v,dx*3,dy*3)
    v,dx,dy=best; print(n,i,'fit %.2f move %d %d'%best)
    c=im[...,:3].astype(int); hair=(im[...,3]>200)&(c.min(2)>165)&(c.max(2)-c.min(2)<40); w=np.median(im[hair][:,:3],0); im[...,:3]=np.clip(im[...,:3]*(np.array([219.,214.,214.])/w)**.8,0,255).astype('uint8')
    al=im[...,3]>0; idx=nd.distance_transform_edt(~al,return_distances=False,return_indices=True); rgb=im[...,:3][tuple(idx)]; z=round(1024*SMALL)
    rgb=np.asarray(Image.fromarray(rgb).resize((z,z),Image.LANCZOS)); a=np.asarray(Image.fromarray(im[...,3]).resize((z,z),Image.LANCZOS)); ys=np.nonzero((a>6).any(1))[0]; xs=np.nonzero((a>6).any(0))[0]; x0,x1,y0,y1=xs[0]-3,xs[-1]+4,ys[0]-3,ys[-1]+4
    out=np.dstack([rgb,a])[y0:y1,x0:x1].copy(); out[...,:3][nd.distance_transform_edt(out[...,3]==0)>8]=0
    return out,x0+(dx-CX)*SMALL,y0+(dy-FLOOR)*SMALL
JOBS=[(n,i) for n in SETS for i in SETS[n][0]]
with Pool(4) as pool: parts=pool.map(one,JOBS)
W=2048; x=y=row=0; place=[]
for k in sorted(range(len(parts)),key=lambda k:-parts[k][0].shape[0]):
    h,w=parts[k][0].shape[:2]
    if x+w>W: x=0; y+=row+8; row=0
    place.append((k,x,y)); x+=w+8; row=max(row,h)
H=(y+row+3)//4*4; sheet=np.zeros((H,W,4),'uint8'); clip=[None]*len(parts)
for k,x,y in place:
    o,ox,oy=parts[k]; h,w=o.shape[:2]; sheet[y:y+h,x:x+w]=o; clip[k]=[int(x),int(y),int(w),int(h),round(float(ox),1),round(float(oy),1)]
Image.fromarray(sheet).save(P+'vega_fall.png',optimize=True)
json.dump({'size':[W,H],'tall':TALL,'fall':clip[:12],'hop':clip[12:]},open(P+'vega_fall.json','w')); print('sheet',W,H)
