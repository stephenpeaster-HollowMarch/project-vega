"""The approved arm on a whole film in which his chest hardly turns: arm_follow.py <frames folder> <out folder> <bare|shield> <size> <foot x> <foot y> [n]
His chest and head are followed from picture to picture, the arm goes with them. Frames are the green ones of ideas/p2/f."""
import cv2, glob, numpy as np, os, sys
from multiprocessing import Pool
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import arm_on as A
SRC,OUT,KIND=sys.argv[1:4]; Z,FX,FY=(float(v) for v in sys.argv[4:7]); F=sorted(glob.glob(SRC+'/*.png'))
OLD=[(712,302),(745,288),(800,270),(838,302),(852,314),(880,302),(900,292),(1024,285),(1024,610),(862,600),(772,492),(716,425),(700,350)]
to=lambda p: (FX+(p[0]-512)*Z,FY+(p[1]-948)*Z)
gray=lambda f: cv2.cvtColor(cv2.imread(f),cv2.COLOR_BGR2GRAY)
BOX=[to((390,235)),to((640,430))]
def ways():
    a=gray(F[0]); m=np.zeros_like(a); cv2.rectangle(m,tuple(map(int,BOX[0])),tuple(map(int,BOX[1])),255,-1); p0=cv2.goodFeaturesToTrack(a,160,.01,5,mask=m); W=[np.float32([[1,0,0],[0,1,0]])]; last,p=a,p0
    for f in F[1:]:
        b=gray(f); q,s,_=cv2.calcOpticalFlowPyrLK(last,b,p,None,winSize=(25,25),maxLevel=3); T,_=cv2.estimateAffinePartial2D(p0,q,method=cv2.RANSAC,ransacReprojThreshold=2.); W.append(T.astype(np.float32)); last,p=b,q
    W=np.array(W); k=np.array([1,2,3,2,1])/9.; Q=np.pad(W,((2,2),(0,0),(0,0)),'edge'); return [sum(k[i]*Q[n+i] for i in range(5)) for n in range(len(F))]
def one(j):
    n,T=j; g=lambda p:(float(T[0]@[*to(p),1]),float(T[1]@[*to(p),1])); s=float(np.hypot(T[0,0],T[1,0])); p=dict(joint=g((775,310)),size=Z*s,turn=float(np.degrees(np.arctan2(T[1,0],T[0,0]))),erase=[g(v) for v in OLD])
    im=A.on(p,cv2.imread(F[n]),KIND=='shield'); cv2.imwrite(os.path.join(OUT,os.path.basename(F[n])),im)
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True); J=list(enumerate(ways())); J=J[:int(sys.argv[7])] if len(sys.argv)>7 else J
    with Pool(3) as P: P.map(one,J)
    print(len(J),'max move',max(float(np.abs(T[:,2]).max()) for _,T in J))
