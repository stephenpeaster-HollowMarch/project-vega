# The start of a level: three drawings of each heroine without her weapon, from
# behind, looking back at us. Cut out of the green, one scale, one floor line.
import numpy as np, json
from PIL import Image
from scipy import ndimage as nd
R='/home/user/project-vega/'
def key(p):
    a=np.asarray(Image.open(p).convert('RGB')).astype(float); r,g,b=a[...,0],a[...,1],a[...,2]; ex=g-np.maximum(r,b); al=1-np.clip((ex-24)/70,0,1)
    # No green light on her: skin, cloth and hair keep their own colour.
    g2=np.minimum(g,np.maximum(r,b)*.98+3); c=np.dstack([r,np.where(ex>0,g2,g),b]); soft=al<.97; idx=nd.distance_transform_edt(soft,return_distances=False,return_indices=True); s=c[tuple(idx)]; c[soft]=s[soft]*.9
    lab,n=nd.label(al>.5); big=nd.sum(np.ones(al.shape),lab,range(1,n+1)); keep=np.isin(lab,[i+1 for i,v in enumerate(big) if v>400]); al*=nd.binary_dilation(keep,iterations=2)
    return np.dstack([np.clip(c,0,255),al*255])
def bleed(o):
    d,i=nd.distance_transform_edt(o[...,3]<3,return_indices=True); c=o[...,:3][tuple(i)]; c[d>8]=0; o[...,:3]=np.where((o[...,3]<3)[...,None],c,o[...,:3]); return o
for who in ('vega','nyx'):
    parts=[]; x=2; H=0; cuts=[]
    pics=[key(R+f'art/characters/{who}/start/{n}.jpg') for n in ('way','hip','other')]
    # The boots stand still in all three; they set the floor and the middle.
    ys,xs=np.nonzero(pics[1][...,3]>120); floor=ys.max(); top=ys.min(); feet=pics[1][floor-60:floor,:,3]>120; mid=np.nonzero(feet.any(0))[0]; mid=(mid.min()+mid.max())/2; tall=int(floor-top)
    for a in pics:
        ys,xs=np.nonzero(a[...,3]>40); y0,y1,x0,x1=ys.min()-3,ys.max()+4,xs.min()-3,xs.max()+4; c=a[max(0,y0):y1,max(0,x0):x1]; cuts.append([x,2,c.shape[1],c.shape[0],round(float(max(0,x0)-mid),1),round(float(max(0,y0)-floor),1)]); parts.append(c); x+=c.shape[1]+4; H=max(H,c.shape[0])
    o=np.zeros((H+4,x,4))
    for c,k in zip(parts,cuts): o[2:2+k[3],k[0]:k[0]+k[2]]=c
    Image.fromarray(bleed(o).astype('uint8')).save(R+f'tools/bridge3d/{who}_start.png',optimize=True)
    json.dump({'size':[x,H+4],'tall':tall,'cuts':cuts},open(R+f'tools/bridge3d/{who}_start.json','w')); print(who,x,H+4,tall,cuts)
