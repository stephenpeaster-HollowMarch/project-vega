"""The worn controls Stephen chose, laid into the cabinet: python3 bake.py <the cabinet before>
up.jpg lit, off.jpg dark and without the stick, down.jpg pressed, ball.jpg the ball on
green. Writes assets/arcade/cabinet.png (screws, boot and plate become part of the
panel), button.png (5 steps x dark and lit, 341 x 300) and knob.png (ball, shaft)."""
import sys,cv2,numpy as np
D='tools/art/film/controls/'
A=np.float32([[.4272,0,225.0],[0,.4160,1427.3]])      # from the painting to the cabinet
P={n:cv2.imread(D+n+'.jpg').astype(np.float32) for n in('up','off','down')}; H,W=P['up'].shape[:2]
yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
def shape(poly=None,oval=None,soft=2.):
    m=np.zeros((H,W),np.uint8)
    if poly is not None: cv2.fillPoly(m,[np.int32(poly)],255)
    if oval is not None: cv2.ellipse(m,oval[:2],oval[2:],0,0,360,255,-1)
    return cv2.GaussianBlur(m.astype(np.float32)/255,(0,0),soft)
plate=[(545,226),(800,226),(811,236),(817,384),(808,396),(536,396),(528,384),(536,236)]
flat=np.maximum(shape(plate,soft=1.2),shape(oval=(673,300,124,82),soft=1.2)) # pressed, nothing stands above the ring
body=np.maximum(flat,shape(oval=(673,272,100,78),soft=1.2))
# pressed and dark: the glowing cap turned down
cap=shape(oval=(673,268,112,92),soft=4)[...,None]; dark=P['down'].copy(); k=np.clip((dark[...,1:2]-np.maximum(dark[...,0:1],dark[...,2:3]))/60,0,1); lum=np.minimum(dark.mean(2,keepdims=True),70+.25*dark.mean(2,keepdims=True)); dark=dark*(1-k)+np.dstack([lum*.34,lum*.56,lum*.36])*k; dark=P['off']*(1-cap)+dark*cap
# --- the panel: boot, screws and plate, in the light the cabinet's picture has
cab=cv2.imread(sys.argv[1],-1).astype(np.float32); lay=lambda q: cv2.warpAffine(q,A,(cab.shape[1],cab.shape[0]),flags=cv2.INTER_AREA)
off=lay(dark); foot=lay(shape(oval=(314,312,128,66),soft=11)); there=lay(cv2.dilate(shape(plate,soft=1),np.ones((3,3)))); near=lay(shape(oval=(673,315,190,112),soft=22))
wide=lambda q: cv2.GaussianBlur(q,(0,0),46); tone=np.clip((wide(cab[...,:3])+3)/(wide(off)+3),.6,1.6)
mix=np.clip(np.maximum(np.maximum(foot,there),near*.9),0,1)[...,None]; cab[...,:3]=cab[...,:3]*(1-mix)+off*tone*mix; cv2.imwrite('assets/arcade/cabinet.png',cab.clip(0,255).astype(np.uint8),[cv2.IMWRITE_PNG_COMPRESSION,9])
# --- the button
out=np.zeros((600,1705,4),np.uint8); x0,y0=673-170,300-150
for row,(a,b) in enumerate(((P['off'],dark),(P['up'],P['down']))):
    for i,t in enumerate((0,.32,.62,.86,1.)):
        q=np.dstack([a*(1-t)+b*t,(body*(1-min(1,t*1.5))+flat*min(1,t*1.5))*255])[y0:y0+300,x0:x0+341]; out[row*300:row*300+300,i*341:i*341+341]=q.clip(0,255).astype(np.uint8)
out[out[...,3]<4]=0; cv2.imwrite('assets/arcade/button.png',out,[cv2.IMWRITE_PNG_COMPRESSION,9])
# --- ball and shaft
b=cv2.imread(D+'ball.jpg').astype(np.float32); g=b[...,1]-np.maximum(b[...,0],b[...,2]); a=1-np.clip((g-30)/90,0,1); ys,xs=np.where(a>.5); cx,cy,r=(xs.min()+xs.max())/2,(ys.min()+ys.max())/2,(xs.max()-xs.min()+ys.max()-ys.min())/4
b[...,1]=np.minimum(b[...,1],np.maximum(b[...,0],b[...,2])*1.02+2); a=np.clip(r-np.hypot(np.mgrid[0:b.shape[0],0:b.shape[1]][1]-cx,np.mgrid[0:b.shape[0],0:b.shape[1]][0]-cy)+.5-7,0,1)
q=np.dstack([b*a[...,None],a*255]); R=r*.99; q=cv2.warpAffine(q,np.float32([[80/R*.985,0,80-cx*80/R*.985],[0,80/R*.985,80-cy*80/R*.985]]),(160,160),flags=cv2.INTER_AREA); al=np.maximum(q[...,3:]/255,1/255); q[...,:3]=q[...,:3]/al
knob=np.zeros((160,320,4),np.float32); knob[:,:160]=q
s=P['up'][232:300,301:330]; s=s*.45+s.mean(2,keepdims=True)*.55; s=cv2.resize(s,(72,156),interpolation=cv2.INTER_CUBIC); knob[2:158,204:276,:3]=s; knob[2:158,204:276,3]=255; cv2.imwrite('assets/arcade/knob.png',knob.clip(0,255).astype(np.uint8),[cv2.IMWRITE_PNG_COMPRESSION,9]); print('ball',cx,cy,r)
