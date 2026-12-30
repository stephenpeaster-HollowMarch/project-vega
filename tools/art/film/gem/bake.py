"""The diamond: 36 pictures of half a turn, which looks the same as the start,
into the upper part of goods.png. bake.py <folder of frames>"""
import cv2, numpy as np, glob, sys, os
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','cheer'))
from bake import key
F=sorted(glob.glob(sys.argv[1]+'/*.png')); n=len(F)-1; W,H,PAD=227,300,9
X=[key(F[round(i*n/36)]) for i in range(36)]
ys=[np.where(x[...,3].max(1)>60)[0] for x in X]; xs=[np.where(x[...,3].max(0)>60)[0] for x in X]
top=min(y.min() for y in ys); low=max(y.max() for y in ys); left=min(x.min() for x in xs); right=max(x.max() for x in xs)
k=min((H-2*PAD+5)/(low-top),(W-2*PAD)/(right-left)); mid=(left+right)/2; print('box',left,right,top,low,'scale',round(k,3))
P='tools/bridge3d/goods.png'; sheet=cv2.imread(P,cv2.IMREAD_UNCHANGED); sheet[:1229]=0
for i,x in enumerate(X):
    pm=x.copy(); pm[...,:3]*=pm[...,3:]/255; pm=cv2.GaussianBlur(pm,(0,0),max(.01,.32/k)); q=cv2.warpAffine(pm,np.float32([[k,0,W/2-mid*k],[0,k,H-4-low*k]]),(W,H),flags=cv2.INTER_LINEAR); a=q[...,3:]; c=np.where(a>6,q[...,:3]*255/np.maximum(a,1),(150,120,90)); c=c+(c-cv2.GaussianBlur(c.astype(np.float32),(0,0),1.0))*.45; r,l=divmod(i,9); sheet[r*H:r*H+H,l*W:l*W+W]=np.dstack([c,a]).clip(0,255).astype(np.uint8)
cv2.imwrite(P,sheet,[cv2.IMWRITE_PNG_COMPRESSION,9])
