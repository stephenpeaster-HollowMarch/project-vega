# Her getting up after CONTINUE: forty drawings, one for each moment of the guide film,
# cut free and laid where the film has them. The film begins in the lying drawing of her fall
# and ends in her stance. gu_place.py measured how large and where both are on the film.
# Her left boot is set down in 49 and never moves again: every drawing is laid so that this boot stays on
# its spot on the road (the film itself drifts sixty pixels while she stands up). Until then nothing drifts.
import sys,json; sys.path.insert(0,'/tmp/claude-0/s/083671405296/scratchpad/fight')
from bake import *
from multiprocessing import Pool
P='/home/user/project-vega/tools/bridge3d/'; A='/home/user/project-vega/art/characters/vega/getup/'
TALL=452*1.75*.8
# whole height, middle and ground in film pixels: lying (797.3, 490.1, 950.2), standing (826, 512, 982)
BOOT={55:918,63:921,65:924,67:931,69:937,71:945,73:953,75:960,75.5:965,76.5:965,84:975,87:977,91:977,95:974,101:974,103:977,116:977} # its lowest line
def lie(n):
    k=min(1,max(0,(n-55)/(87-55))); high=797.3+(826-797.3)*k*k*(3-2*k); left=383.5 if n<80 else 380
    return high,left+.1598*high,float(np.interp(n,list(BOOT),list(BOOT.values())))+5*high/826
NAMES=[17,19,21,23,25,33,37,39,41,43,45,46.5,47.5,48,48.5,49,55,63,65,67,69,69.5,70,71,73,75,75.5,76.5,84,87,90.5,90.7,91,93.5,93.8,93,94,95,97,99,101,103,106,109,112]
FILE=lambda n: A+(f'{n:03d}.jpg' if n==int(n) else f'{int(n*10):04d}.jpg') # 46.5: drawn between two
def fingers(im,path): # bare fingertips are thin and have no ink round them: their own warm colour stays, they do not become grey glass
    a=np.asarray(Image.open(path).convert('RGB')).astype(float); r,g,b=a[...,0],a[...,1],a[...,2]; warm=(r>105)&(r>g+14)&(r>b+14)&(im[...,3]>25)&(im[...,3]<252)
    im[warm,:3]=np.stack([r,np.minimum(g,b+(r-b)*.52),b],-1)[warm].clip(0,255).astype('uint8'); im[...,3][warm]=np.maximum(im[...,3][warm],225); return im
def one(n):
    im=fingers(cut(FILE(n),apart=4000).copy(),FILE(n)); high,mid,ground=lie(n)
    c=im[...,:3].astype(int); hair=(im[...,3]>200)&(c.min(2)>165)&(c.max(2)-c.min(2)<40); w=np.median(im[hair][:,:3],0); im[...,:3]=np.clip(im[...,:3]*(np.array([219.,214.,214.])/w)**.8,0,255).astype('uint8')
    s=im[...,:3].astype(int); skin=(im[...,3]>200)&(s[...,0]>150)&(s[...,0]-s[...,2]>50)&(s[...,1]<150)&(s[...,1]>90); tone=np.median(s[skin],0)
    small=TALL/high; al=im[...,3]>0; idx=nd.distance_transform_edt(~al,return_distances=False,return_indices=True); rgb=im[...,:3][tuple(idx)]; z=round(im.shape[0]*small); small=z/im.shape[0]
    rgb=np.asarray(Image.fromarray(rgb).resize((z,z),Image.LANCZOS)); a=np.asarray(Image.fromarray(im[...,3]).resize((z,z),Image.LANCZOS)); ys=np.nonzero((a>6).any(1))[0]; xs=np.nonzero((a>6).any(0))[0]; x0,x1,y0,y1=max(0,xs[0]-3),xs[-1]+4,max(0,ys[0]-3),ys[-1]+4
    # the highest large piece of hair: in 67 her braid hangs free, is larger than what is seen of her head, and was taken for it: she stretched and sank
    lab,k=nd.label(nd.binary_opening(hair,iterations=2)); size=nd.sum(lab>0,lab,range(1,k+1)); top=min((i for i in range(k) if size[i]>.2*size.max()),key=lambda i:np.nonzero((lab==i+1).any(1))[0][0]); whole=lab==top+1;  cap=np.nonzero(whole.any(1))[0][0]; crown=np.nonzero(whole[cap:cap+round(.075*im.shape[0])])[1]; head=[(float(np.median(crown))-mid)*small,(ground-cap)*small] # where her head is, for the glide between two drawings
    out=np.dstack([rgb,a])[y0:y1,x0:x1].copy(); out[...,:3][nd.distance_transform_edt(out[...,3]==0)>8]=0
    return out,x0-mid*small,y0-ground*small,w,tone,head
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
Image.fromarray(sheet).save(P+'vega_up.png',optimize=True) # only for slice.py, not kept in the repo
json.dump({'size':[W,H],'tall':TALL,'up':clip,'head':[[round(v,1) for v in p[5]] for p in parts]},open(P+'vega_up.json','w')); print('sheet',W,H)
