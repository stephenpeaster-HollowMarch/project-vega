# Six films of turning items become one sheet: 36 evenly spaced angles each.
import cv2, numpy as np, glob, json
from scipy import ndimage as N
from PIL import Image
S='work/turn/'; A=json.load(open(S+'angle.json')); K=36; H=256; PAD=5; WIDTH=4096
old=np.asarray(Image.open(S+'goods_old.png').convert('RGBA'))
CELL=dict(barrel=(0,0,512,512),bomb=(512,0,512,512),heart=(1024,0,512,512),orb=(1536,0,512,512),capsule=(8,1264,223,496),vault=(247,1237,349,523))
def cut(n,x):
    x=x.astype(np.float32); b,g,r=x[...,0],x[...,1],x[...,2]
    e=(np.minimum(r,b)-g) if n=='capsule' else (g-np.maximum(r,b))
    a=1-np.clip((e-(20 if n=='capsule' else 14))/(80 if n=='capsule' else 60),0,1)
    if n=='capsule': ex=np.clip(np.minimum(r,b)-g,0,None); x[...,2]=r-ex*(a<.98); x[...,0]=b-ex*(a<.98)
    else: x[...,1]=np.minimum(g,np.maximum(r,b)+2)
    lab,k=N.label(a>.35); sz=N.sum(a>.35,lab,range(1,k+1)); m=N.binary_dilation(lab==np.argmax(sz)+1,iterations=2 if n not in('bomb','orb') else 14); a=a*m
    if n=='heart': b,g,r=x[...,0].copy(),x[...,1].copy(),x[...,2].copy(); s=np.clip((r-np.maximum(g,b))/50,0,1); x[...,2]=r*(1-s)+(g*.75)*s; x[...,1]=g*(1-s)+(r*.98)*s; x[...,0]=b*(1-s)+(b*.70+g*.15)*s
    near=N.distance_transform_edt(a<.92,return_distances=False,return_indices=True); q=x[near[0],near[1]]; x=np.where((a<.92)[...,None],q,x)
    return np.dstack([x.clip(0,255),a*255])
sheets=[];info={};y=0
for n in ('barrel','bomb','heart','orb','capsule','vault'):
    F=[cv2.imread(f) for f in sorted(glob.glob(S+f'f_{n}/*.png'))]; ang=np.array(A[n]); pick=[int(np.argmin(np.abs(ang-k/K))) for k in range(K)]
    C=[cut(n,F[i]) for i in pick]; al=np.max([c[...,3] for c in C],0)>60; ys,xs=np.where(al); fy,fx=np.where(C[0][...,3]>90); cx=(fx.min()+fx.max())/2
    cell=CELL[n]; o=old[cell[1]:cell[1]+cell[3],cell[0]:cell[0]+cell[2],3]>90; oy=np.where(o)[0]; tall=(oy.max()-oy.min())/cell[3]; low=(oy.max()+1)/cell[3]
    side=(fy.max()-fy.min())/tall # film pixels in the height of the whole cell
    top=fy.max()+1-low*side; half=max(cx-xs.min(),xs.max()-cx)+6; R=(fx.max()-fx.min())/2
    # Every picture on the same axis, the same foot and the same size.
    def gauge(c):
        m=c[...,3]>128; Y=np.where(m.any(1))[0]; y0,y1=Y.min(),Y.max(); h=y1-y0
        lo,hi=dict(barrel=(.86,.95),vault=(.86,.95),capsule=(.02,.10),bomb=(.84,.95),heart=(.86,.95),orb=(.86,.95))[n]; L=[];Rr=[]
        for y in range(int(y0+lo*h),int(y0+hi*h)):
            X=np.where(m[y])[0]; L.append(X.min()); Rr.append(X.max())
        return np.array([(np.median(L)+np.median(Rr))/2,y1,y0 if n in('barrel','vault','capsule','heart') else 0,np.median(Rr)-np.median(L)],float)
    G=np.array([gauge(c) for c in C]); print('drift x',np.ptp(G[:,0]).round(1),'foot',np.ptp(G[:,1]),'top',np.ptp(G[:,2]),'width',np.ptp(G[:,3])); base=G[0]; R=np.median(G[:,3])/2*(.97 if n!='barrel' else .955)
    s=(H-2*PAD)/side; w=int(np.ceil(half*2*s))+2*PAD; cols=WIDTH//w; rows=-(-K//cols); part=np.zeros((rows*H,WIDTH,4),np.uint8)
    for k,c in enumerate(C):
        z=(base[1]-base[2])/(G[k,1]-G[k,2]) if base[2]>0 else 1.0; M=np.array([[s*z,0,w/2-cx*s+(base[0]-cx)*s-(G[k,0]-cx)*s*z-cx*s*(z-1)],[0,s*z,PAD-top*s+base[1]*s-G[k,1]*s*z]],np.float32); pm=c.copy(); 
        rgb=cv2.warpAffine(c[...,:3],M,(w,H),flags=cv2.INTER_AREA,borderMode=cv2.BORDER_REPLICATE); a=cv2.warpAffine(c[...,3],M,(w,H),flags=cv2.INTER_AREA); 
        rgb=rgb+(rgb-cv2.GaussianBlur(rgb,(0,0),1.1))*.6; q=np.dstack([rgb,a]).clip(0,255).astype(np.uint8); part[k//cols*H:k//cols*H+H,k%cols*w:k%cols*w+w]=q
    sheets.append(part); info[n]=dict(y=y,w=w,cols=cols,r=round(R*s/w,4),sign=0); y+=rows*H; print(n,'w',w,'cols',cols,'rows',rows,'picks',pick[::6],'top',round(top))
full=np.vstack(sheets); print(full.shape); Image.fromarray(cv2.cvtColor(full,cv2.COLOR_BGRA2RGBA)).save('tools/bridge3d/turns.png'); json.dump(info,open(S+'info.json','w')); print(info)
g=Image.new('RGBA',(WIDTH,full.shape[0]),(70,70,85,255)); g.alpha_composite(Image.open('tools/bridge3d/turns.png')); g=g.convert('RGB'); g.thumbnail((1800,1800)); g.save('work/shots/look4.png')
