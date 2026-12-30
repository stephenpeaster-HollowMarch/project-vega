"""The score that bursts: golden digits, whole and cracked, and 32 pictures of
the coin for the 3D rain. bake.py <digits.jpg> <cracked.jpg>"""
import cv2, numpy as np, sys
from scipy import ndimage as N
def key(f,size):
    x=cv2.resize(cv2.imread(f),size,interpolation=cv2.INTER_AREA).astype(np.float32); b,g,r=cv2.split(x); a=1-np.clip((g-np.maximum(r,b)-14)/50,0,1); g=np.minimum(g,np.maximum(r,b)*1.0+0); return np.dstack([b,g,r,a*255])
A=cv2.imread(sys.argv[1]); size=(A.shape[1],A.shape[0]); I=[key(sys.argv[1],size),key(sys.argv[2],size)]
lab,n=N.label(I[0][...,3]>120); box=[s for s in N.find_objects(lab) if (s[0].stop-s[0].start)>120]; box.sort(key=lambda s:(s[0].start>size[1]//2,s[1].start)); print(len(box)); order=[0,1,2,3,4,5,6,7,8,9]
W,H=136,160; out=np.zeros((H*2,W*11,4),np.float32); high=max(s[0].stop-s[0].start for s in box); k=(H-10)/high; wide=[]
for row,x in enumerate(I):
    for d in order:
        s=box[d]; p=6; c=x[s[0].start-p:s[0].stop+p,s[1].start-p:s[1].stop+p]; pm=c.copy(); pm[...,:3]*=pm[...,3:]/255; q=cv2.resize(pm,None,fx=k,fy=k,interpolation=cv2.INTER_AREA); h,w=min(q.shape[0],H),min(q.shape[1],W); al=q[...,3:]; q[...,:3]=q[...,:3]*255/np.maximum(al,1); y0=(H-h)//2; x0=(W-w)//2; out[row*H+y0:row*H+y0+h,d*W+x0:d*W+x0+w]=q[:h,:w]
        if row==0: wide.append(int(round((s[1].stop-s[1].start)*k)))
    # the comma is the foot of the seven
    s=box[7]; c=x[s[0].stop-74:s[0].stop+4,s[1].start+30:s[1].start+118]; q=cv2.resize(c,None,fx=k*.62,fy=k*.8,interpolation=cv2.INTER_AREA); h,w=q.shape[:2]; out[row*H+H-h-1:row*H+H-1,10*W+(W-w)//2:10*W+(W-w)//2+w]=q
print('widths',wide); cv2.imwrite('assets/arcade/jackpot.png',out.clip(0,255).astype(np.uint8),[cv2.IMWRITE_PNG_COMPRESSION,9])
C=cv2.imread('assets/arcade/coin-turn.png',-1).astype(np.float32); n=8; c=C.shape[0]//n; F=n*n; sheet=np.zeros((512,1024,4),np.float32)
for i in range(32):
    j=int(i*F/32); q=C[j//n*c:j//n*c+c,j%n*c:j%n*c+c].copy(); q[...,:3]*=q[...,3:]/255; q=cv2.resize(q,(124,124),interpolation=cv2.INTER_AREA); al=q[...,3:]; q[...,:3]=q[...,:3]*255/np.maximum(al,1); y,x=i//8*128+2,i%8*128+2; sheet[y:y+124,x:x+124]=q
cv2.imwrite('tools/bridge3d/coins.png',sheet.clip(0,255).astype(np.uint8),[cv2.IMWRITE_PNG_COMPRESSION,9])
