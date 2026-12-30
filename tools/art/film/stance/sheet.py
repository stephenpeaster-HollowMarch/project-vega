import sys,json; sys.path.insert(0,'/tmp/claude-0/s/083671405296/scratchpad/fight')
from bake import *
P='/home/user/project-vega/tools/bridge3d/'
TALL=600.0 # pixels from sole to hair in the sheet, a third more than before
SETS={'a':('A',['00','08','10','15b','19b','26','34','38','42'],[6,2,3,4,6,7,5,5,6]),
      'b':('B',['00','k11','k16','k24','k33','k39','k44','k51','k57'],[6,6,6,9,6,6,6,9,6])}
def head(im):
    a=im.astype(int); m=(a[...,3]>200)&(a[...,:3].min(2)>150)&(a[...,:3].max(2)-a[...,:3].min(2)<45); m[620:]=0
    ys,xs=np.nonzero(m); top=np.percentile(ys,.3); k=ys<top+95; return float(np.median(xs[k])),float(top)
def muzzle(im,hx):
    al=im[...,3]>200; ys,xs=np.nonzero(al); k=(xs>hx+70)&(ys<560); s=xs[k]-ys[k]*1.0; i=np.argsort(s)[-60:]; return float(xs[k][i].mean())-22,float(ys[k][i].mean())+22
tiles=[];data={}
for key,(folder,names,beat) in SETS.items():
    ims,r=bake(names,folder,None); hx,top=head(ims[0]); floor=981; cx=(r[0][3]+r[0][4])/2; unit=TALL/(floor-top); print(key,'hair',top,'scale',unit)
    data[key]={'beat':beat,'tips':[],'heads':[],'at':[]}
    for im,(n,t,b,x0,x1) in zip(ims,r):
        h=head(im); m=muzzle(im,h[0]); dx=cx-(x0+x1)/2; dy=floor-b
        data[key]['tips'].append([round((m[0]+dx-cx)*unit,1),round((floor-m[1]-dy)*unit,1)]); data[key]['heads'].append([round((h[0]+dx-cx)*unit,1),round((floor-h[1]-dy)*unit,1)])
        a=im.astype(np.float32); al=a[...,3:]/255; pm=np.dstack([a[...,:3]*al,a[...,3]]); 
        s=round(1024*unit); chans=[np.asarray(Image.fromarray(pm[...,c],'F').resize((s,s),Image.LANCZOS)) for c in range(4)]; q=np.dstack(chans); q=np.clip(q,0,255); A=q[...,3:]/255; q[...,:3]=np.where(A>.004,q[...,:3]/np.maximum(A,.004),0); q=np.clip(q,0,255).astype('uint8')
        ys=np.nonzero((q[...,3]>6).any(1))[0]; xs=np.nonzero((q[...,3]>6).any(0))[0]; c=q[ys[0]:ys[-1]+1,xs[0]:xs[-1]+1]
        tiles.append((key,len(data[key]['at']),c,xs[0]-(cx-dx)*unit,ys[0]-(floor-dy)*unit)); data[key]['at'].append(None)
W=2048;x=y=row=0;place=[]
for i in sorted(range(len(tiles)),key=lambda i:-tiles[i][2].shape[0]):
    c=tiles[i][2]; h,w=c.shape[:2]
    if x+w>W: x=0;y+=row+4;row=0
    place.append((i,x,y)); x+=w+4; row=max(row,h)
H=(y+row+3)//4*4; sheet=np.zeros((H,W,4),'uint8')
for i,x,y in place:
    key,k,c,ox,oy=tiles[i]; h,w=c.shape[:2]; sheet[y:y+h,x:x+w]=c; data[key]['at'][k]=[x,y,w,h,round(float(ox),2),round(float(oy),2),round(452/TALL,5)]
# colour under the soft edge, so filtering finds no dark
al=sheet[...,3]>0; idx=nd.distance_transform_edt(~al,return_distances=False,return_indices=True); rgb=sheet[...,:3][tuple(idx)]; far=nd.distance_transform_edt(~al)>8; rgb[far]=0; sheet[...,:3]=rgb
Image.fromarray(sheet,'RGBA').save(P+'vega_stance.png',optimize=True); json.dump({'size':[W,H],**data},open(P+'vega_stance.json','w')); print('sheet',W,H); print(json.dumps(data['a']['tips']),json.dumps(data['b']['tips'])); print(data['a']['heads'],data['b']['heads'])
