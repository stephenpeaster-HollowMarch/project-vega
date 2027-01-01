# Her getting up after CONTINUE: thirty-one drawings, one for each moment of the guide film,
# cut free and laid where the film has them. The film begins in the lying drawing of her fall
# and ends in her stance. gu_place.py measured how large and where both are on the film.
import sys,json; sys.path.insert(0,'/tmp/claude-0/s/083671405296/scratchpad/fight')
from bake import *
from multiprocessing import Pool
P='/home/user/project-vega/tools/bridge3d/'; A='/home/user/project-vega/art/characters/vega/getup/'
TALL=452*1.75*.8
LYING=(797.3,490.1,950.2); STANDING=(826.0,512.0,982.0) # whole height, middle and ground in film pixels
NAMES=[17,19,21,23,25,33,37,39,41,43,45,47,49,55,63,65,67,69,71,73,77,87,89,91,93,95,97,99,101,103,106]
SIZE={103:.98} # this one was drawn two hundredths too tall
def one(n):
    im=cut(A+f'{n:03d}.jpg',apart=4000).copy(); k=min(1,max(0,(n-33)/(87-33))); k=k*k*(3-2*k)
    high,mid,ground=[a+(b-a)*k for a,b in zip(LYING,STANDING)]
    c=im[...,:3].astype(int); hair=(im[...,3]>200)&(c.min(2)>165)&(c.max(2)-c.min(2)<40); w=np.median(im[hair][:,:3],0); im[...,:3]=np.clip(im[...,:3]*(np.array([219.,214.,214.])/w)**.8,0,255).astype('uint8')
    s=im[...,:3].astype(int); skin=(im[...,3]>200)&(s[...,0]>150)&(s[...,0]-s[...,2]>50)&(s[...,1]<150)&(s[...,1]>90); tone=np.median(s[skin],0)
    small=TALL/high*SIZE.get(n,1); al=im[...,3]>0; idx=nd.distance_transform_edt(~al,return_distances=False,return_indices=True); rgb=im[...,:3][tuple(idx)]; z=round(im.shape[0]*small); small=z/im.shape[0]
    rgb=np.asarray(Image.fromarray(rgb).resize((z,z),Image.LANCZOS)); a=np.asarray(Image.fromarray(im[...,3]).resize((z,z),Image.LANCZOS)); ys=np.nonzero((a>6).any(1))[0]; xs=np.nonzero((a>6).any(0))[0]; x0,x1,y0,y1=max(0,xs[0]-3),xs[-1]+4,max(0,ys[0]-3),ys[-1]+4
    out=np.dstack([rgb,a])[y0:y1,x0:x1].copy(); out[...,:3][nd.distance_transform_edt(out[...,3]==0)>8]=0
    return out,x0-mid*small,y0-ground*small,w,tone
with Pool(4) as pool: parts=pool.map(one,NAMES)
for n,p in zip(NAMES,parts): print(n,p[0].shape[1],p[0].shape[0],'hair',p[3],'skin',p[4])
W=2048; x=y=row=0; place=[]
for k in sorted(range(len(parts)),key=lambda k:-parts[k][0].shape[0]):
    h,w=parts[k][0].shape[:2]
    if x+w>W: x=0; y+=row+8; row=0
    place.append((k,x,y)); x+=w+8; row=max(row,h)
H=(y+row+3)//4*4; sheet=np.zeros((H,W,4),'uint8'); clip=[None]*len(parts)
for k,x,y in place:
    o,ox,oy=parts[k][:3]; h,w=o.shape[:2]; sheet[y:y+h,x:x+w]=o; clip[k]=[int(x),int(y),int(w),int(h),round(float(ox),1),round(float(oy),1)]
Image.fromarray(sheet).save(P+'vega_up.png',optimize=True)
json.dump({'size':[W,H],'tall':TALL,'up':clip},open(P+'vega_up.json','w')); print('sheet',W,H)
