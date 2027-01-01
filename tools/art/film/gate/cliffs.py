"""The fortress with its cliffs (Stephen, December 31, number 166: "Yes, build it like this"): cuts the painting
art/places/tunnel/cliffs.jpg from its green ground into stage/gate.png. The fortress in it is the same as before, to the
pixel: it sits at OFF and takes SIZE of the picture, which stage/fortress.gdshader and bridge.gd need."""
import cv2,numpy as np,sys,os
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'../boss')); import hd
x=cv2.imread('art/places/tunnel/cliffs.jpg'); W,H=1792,768
x=hd.grow(x).astype(np.float32) # twice as large and sharp
b,g,r=cv2.split(x); away=g-np.maximum(r,b) # how much of the green ground shines through
ground=cv2.GaussianBlur(away,(0,0),1.2); a=1-np.clip((ground-70)/130,0,1)
# The bushes are green too, but never that pure; nothing inside them may turn see-through.
solid=cv2.morphologyEx((a>.6).astype(np.uint8),cv2.MORPH_CLOSE,np.ones((9,9),np.uint8)); n,lab,st,_=cv2.connectedComponentsWithStats(1-solid)
for i in range(1,n):
    if st[i,4]<400 and away[lab==i].mean()<150: a[lab==i]=1 # a gap in the railing stays a gap
c=(x-(1-a[...,None])*np.float32([0,255,0]))/np.maximum(a[...,None],.05)
edge=cv2.dilate((a<.97).astype(np.uint8),np.ones((7,7),np.uint8))>0; lim=np.maximum(c[...,2],c[...,0])*1.04+4; c[...,1]=np.where(edge,np.minimum(c[...,1],lim),c[...,1]); c=c.clip(0,255)
# The strip of water belongs to the sea of the game: only the foam and the dark water right at the stone stay, the rest
# runs out to nothing and takes the colour of that sea. No green of the ground is left in it.
h,w=a.shape; B,G,R=c[...,0],c[...,1],c[...,2]; gy,gx=np.mgrid[0:h,0:w]; yy=gy/h; side=np.abs((gx/w-.178548)/.642906-.5); low=((yy>.70)&(side>.285)).astype(np.float32)
least=np.minimum(R,np.minimum(G,B)); shade=(np.clip((side-.33)/.07,0,1)*(gx>w/2)).astype(np.float32) # the cliff at the right lies in the shade, its foam is blue gray
foam=np.clip((least-150+45*shade)/(60-12*shade),0,1)*np.clip((B-R+14)/10,0,1)
# The sea is turquoise: far more green and blue than red. The stone in the shade is only a little bluish.
blue=((G-R>32)&(B-R>36)&(a>.02)).astype(np.uint8); blue=cv2.morphologyEx(blue,cv2.MORPH_OPEN,np.ones((3,3),np.uint8)); rim=((a<.93)&(a>.01)&(yy>.735)).astype(np.uint8)
wetly=cv2.morphologyEx(((blue+rim+(foam>.35))>0).astype(np.uint8),cv2.MORPH_CLOSE,np.ones((5,5),np.uint8)); n,lab,st,_=cv2.connectedComponentsWithStats(wetly)
wetly=np.isin(lab,[k for k in range(1,n) if st[k,4]>260]).astype(np.float32)*low; water=cv2.GaussianBlur(wetly,(0,0),1.1)*low
# Sand coloured and dark streaks in the water, read off the picture (its final size): water too.
for x0,y0,x1,y1 in ((190,638,256,654),(380,635,432,648),(562,634,580,648),(1222,632,1318,652),(1600,590,1664,608),(1684,562,1710,572),(1752,568,1778,580)):
    k=w/W; wetly[int(y0*k):int(y1*k),int(x0*k):int(x1*k)]=1; water[int(y0*k):int(y1*k),int(x0*k):int(x1*k)]=1
water=cv2.GaussianBlur(water,(0,0),1.0)
stone=((wetly<.5)&(a>.6)).astype(np.uint8); n,lab,st,_=cv2.connectedComponentsWithStats(stone); stone=np.isin(lab,[k for k in range(1,n) if st[k,4]>500]).astype(np.uint8)
far=cv2.distanceTransform(1-stone,cv2.DIST_L2,5)*1493/w; near_foam=cv2.GaussianBlur(foam*(a>.5),(0,0),5)
keep=np.maximum(np.clip(foam*1.15,0,1),np.clip(1-far/20,0,1)**1.3*.72); keep=np.maximum(keep,np.clip(near_foam*.9,0,.5)*np.clip(1-far/46,0,1))*np.clip(1-(far-50)/30,0,1)
deep=np.float32([176,112,10]); tint=(1-foam)[...,None]; wet=c*(1-.62*tint)+deep*.62*tint; wet[...,1]=np.minimum(wet[...,1],wet[...,0]*.80*(1-foam)+wet[...,0]*foam)
wet[...,2]=np.minimum(wet[...,2],wet[...,0]*.93); wet[...,1]=np.minimum(wet[...,1],wet[...,0]*.985)
c=c*(1-water[...,None])+wet*water[...,None]; a=a*(1-water)+np.minimum(a,keep)*water
pm=cv2.resize(c*a[...,None],(W,H),interpolation=cv2.INTER_AREA); al=cv2.resize(a,(W,H),interpolation=cv2.INTER_AREA)
m=(al>.6).astype(np.float32); k=pm*m[...,None]; fill=np.zeros_like(pm); left=np.ones(al.shape,np.float32)
for s in (2,6,20):
    w=cv2.GaussianBlur(m,(0,0),s); v=cv2.GaussianBlur(k,(0,0),s)/np.maximum(w,1e-4)[...,None]; q=np.clip(w*30,0,1)*left; fill+=v*q[...,None]; left-=q
rgb=np.where(al[...,None]>.02,pm/np.maximum(al,.02)[...,None],fill); rgb=rgb*al[...,None]+fill*(1-al[...,None])
al[al<.03]=0
n,lab,st,_=cv2.connectedComponentsWithStats((al>.12).astype(np.uint8)) # no lonely speck stays in the sea
for k in range(1,n):
    if st[k,4]<420 and st[k,1]>H*.69 and rgb[lab==k].min(1).mean()<165: al[lab==k]=0
cv2.imwrite('tools/bridge3d/gate.png',np.dstack([rgb,al*255]).clip(0,255).astype(np.uint8),[cv2.IMWRITE_PNG_COMPRESSION,9]); print(W,H)
sea=np.full((H,W,3),(190,140,40),np.float32); cv2.imwrite(sys.argv[1],(rgb*al[...,None]+sea*(1-al[...,None])).clip(0,255).astype(np.uint8)) if len(sys.argv)>1 else None
