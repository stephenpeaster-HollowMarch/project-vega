# Today's neutral stance, drawn sharp: body without braid, the braid as its own layer.
import sys,json; sys.path.insert(0,'/tmp/claude-0/s/083671405296/scratchpad/fight')
from bake import *
P='/home/user/project-vega/tools/bridge3d/'
A=cut(S+'fight/S/00.jpg'); B=cut(S+'fight/S/nobraid.jpg'); a=A[...,:3].astype(int); b=B[...,:3].astype(int); H,W=a.shape[:2]; yy,xx=np.mgrid[:H,:W]
TOP=276; diff=np.abs(a-b).max(2)
grey=(a.max(2)-a.min(2)<58)&(a.min(2)>105); gold=(a[...,0]>170)&(a[...,1]>110)&(a[...,2]<110)&(diff>40)&(yy>370)
m=(grey|gold)&(diff>22)&(yy>TOP-26)&(yy<520)&(xx>440)&(xx<590); m=nd.binary_closing(m,iterations=4); m=nd.binary_fill_holes(m); lab,n=nd.label(m); m=lab==(np.argmax(nd.sum(m,lab,range(1,n+1)))+1)
m=nd.binary_dilation(m,iterations=2)&(diff>8)|nd.binary_erosion(m,iterations=1)
soft=np.clip(nd.gaussian_filter(m.astype(float),.9)*1.6-.3,0,1)
braid=np.dstack([A[...,:3],(soft*255*np.clip((yy-(TOP-22))/14,0,1))]).astype('uint8')
hole=np.clip(nd.gaussian_filter(nd.binary_dilation(nd.binary_fill_holes((diff>14)&(yy>TOP-6)&(yy<540)&(xx>430)&(xx<600)),iterations=5).astype(float),2.5)*1.5,0,1)[...,None]*np.clip((yy-(TOP-8))/12,0,1)[...,None]
body=(A*(1-hole)+B*hole).astype('uint8')
def box(im): q=im[...,3]>6; ys=np.nonzero(q.any(1))[0]; xs=np.nonzero(q.any(0))[0]; return xs[0]-3,ys[0]-3,xs[-1]+4,ys[-1]+4
bx=[int(v) for v in box(body)]; br=[int(v) for v in box(braid)]; print('body',bx,'braid',br)
w=bx[2]-bx[0]; h=bx[3]-bx[1]; bw=br[2]-br[0]; bh=br[3]-br[1]; SW=((w+32+bw)+3)//4*4; SH=(h+3)//4*4; sheet=np.zeros((SH,SW,4),'uint8'); sheet[:h,:w]=body[bx[1]:bx[3],bx[0]:bx[2]]; sheet[:bh,w+32:w+32+bw]=braid[br[1]:br[3],br[0]:br[2]]
al=sheet[...,3]>0; idx=nd.distance_transform_edt(~al,return_distances=False,return_indices=True); rgb=sheet[...,:3][tuple(idx)]; rgb[nd.distance_transform_edt(~al)>8]=0; sheet[...,:3]=rgb
Image.fromarray(sheet,'RGBA').save(P+'vega_stance.png',optimize=True)
floor=982; cx=(380+663)/2 if False else 512.0; top=156.0
tip=[640,170]
json.dump({'size':[SW,SH],'tall':floor-top,'body':[0,0,int(w),int(h),float(bx[0]-cx),float(bx[1]-floor)],'braid':[int(w+32),0,int(bw),int(bh),float(br[0]-cx),float(br[1]-floor)],'neck':float(floor-TOP),'tip':[tip[0]-cx,floor-tip[1]]},open(P+'vega_stance.json','w')); print(SW,SH)
o=Image.new('RGB',(1500,900),(190,175,160))
for i,im in enumerate((body,braid)): p=Image.fromarray(im,'RGBA').crop((250,80,790,1000)).resize((528,900)); o.paste(p,(i*560,0),p)
o.save(S+'shots/look3.png')
