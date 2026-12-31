#!/usr/bin/env python3
"""The four helmets of the V visor robots: always the first one again, only the light in its visor changes. Normal, bright, blazing, off."""
import cv2, numpy as np
R='art/sheets/'
# sheet: the rows of the heads, the columns of each head
AT={'soldier':((.70,.93),[(890,1116),(1150,1376),(1410,1636),(1670,1896)]),
    'raider':((.695,.93),[(857,1080),(1119,1342),(1381,1601),(1641,1863)]),
    'back-mortar':((.665,.825),[(1743,1920),(1975,2152),(2206,2382),(2437,2612)]),
    'heavy-laser':((.70,.93),None)}
def columns(a,y0,y1,x0,x1):
    g=np.median(a[:20].reshape(-1,3),0); X=np.where((np.abs(a[y0:y1,x0:x1].astype(float)-g).max(2)>26).sum(0)>2)[0]; out=[]; s=p=X[0]
    for x in list(X[1:])+[10**6]:
        if x-p>8: out.append((s+x0,p+x0)); s=x
        p=x
    return [o for o in out if 120<o[1]-o[0]<300][:4]
import sys
for n,((r0,r1),cs) in AT.items():
    if sys.argv[1:] and n not in sys.argv[1:]: continue
    a=cv2.imread(R+n+'.jpg'); H,W=a.shape[:2]; y0,y1=int(r0*H),int(r1*H); g=np.median(a[:20].reshape(-1,3),0)
    if cs is None: cs=columns(a,y0,y1,int(.32*W),int(.69*W))
    x0,x1=cs[0][0]-10,cs[0][1]+10; one=a[y0:y1,x0:x1].astype(np.float32); hsv=cv2.cvtColor(one.astype(np.uint8),cv2.COLOR_BGR2HSV)
    h,w=one.shape[:2]; m=((hsv[...,0]>14)&(hsv[...,0]<36)&(hsv[...,1]>90)&(hsv[...,2]>165)).astype(np.uint8)
    k,lab,st,ce=cv2.connectedComponentsWithStats(m); mid=[i for i in range(1,k) if abs(ce[i][0]-w/2)<w*.12 and st[i][4]>150 and st[i][0]>w*.12]; best=max(mid,key=lambda i:st[i][2]); m=(lab==best).astype(np.uint8)
    m=cv2.dilate(m,np.ones((3,3),np.uint8),iterations=2).astype(np.float32); m=cv2.GaussianBlur(m,(0,0),1)[...,None]; print(n,cs,st[best])
    def halo(s,k): b=cv2.GaussianBlur(m,(0,0),s); b=b[...,None] if b.ndim==2 else b; return b*k
    glow=np.array([90,225,255],np.float32); hot=np.array([225,250,255],np.float32)
    bright=one*(1-m*.45)+hot*m*.45; bright=bright+(glow-bright)*halo(7,.55)*(1-m)
    blaze=one*(1-m*.85)+hot*m*.85; blaze=blaze+(glow-blaze)*np.clip(halo(16,1.5)+halo(5,.5),0,.9)*(1-m)
    off=one*(1-m)+(cv2.cvtColor(cv2.cvtColor(one.astype(np.uint8),cv2.COLOR_BGR2GRAY),cv2.COLOR_GRAY2BGR).astype(np.float32)*.16+np.array([26,22,20]))*m
    for (c0,c1),pic in zip(cs[1:],(bright,blaze,off)):
        c=(c0+c1)//2; X=c-w//2; a[y0:y1,min(X,c0-6):max(X+w,c1+6)]=g; a[y0:y1,X:X+w]=pic.clip(0,255)
    cv2.imwrite(R+n+'.jpg',a,[1,95]); cv2.imwrite('/tmp/claude-0/s/083671405296/scratchpad/k/rev/z_%s.jpg'%n,a[y0-20:y1+20,cs[0][0]-60:cs[3][1]+60])
