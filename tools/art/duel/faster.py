"""A film that came out too slow, cut to action speed. Free. faster.py <in> <out> second:second:speed ...
Real pictures only, none mixed; each footstep shakes the picture, and the view pushes in with the run."""
import cv2, numpy as np, subprocess, sys
c=cv2.VideoCapture(sys.argv[1]); F=[]
while True:
    o,f=c.read()
    if not o: break
    F.append(f)
H,W=F[0].shape[:2]; pick=[]
for part in sys.argv[3:]:
    a,b,v=map(float,part.split(':')); n=a*24; 
    while n<b*24 and n<len(F): pick.append((int(n),v)); n+=v
w=subprocess.Popen(['ffmpeg','-loglevel','error','-y','-f','rawvideo','-pix_fmt','bgr24','-s','%dx%d'%(W,H),'-r','24','-i','-','-c:v','libx264','-crf','17','-pix_fmt','yuv420p',sys.argv[2]],stdin=subprocess.PIPE)
g=[cv2.resize(cv2.cvtColor(F[n],cv2.COLOR_BGR2GRAY),(90,160)).astype(int) for n,_ in pick]; m=[0]+[abs(g[i]-g[i-1]).mean() for i in range(1,len(g))]; shake=0.
for i,(n,v) in enumerate(pick):
    peak=i>1 and i+1<len(m) and m[i]>8 and m[i]>=m[i-1] and m[i]>=m[i+1]; shake=1. if peak else shake*.62
    dx,dy=np.sin(i*2.6)*9*shake,np.cos(i*3.1)*14*shake; z=1.05+.03*shake
    M=np.float32([[z,0,W/2*(1-z)+dx],[0,z,H/2*(1-z)+dy]]); w.stdin.write(cv2.warpAffine(F[n],M,(W,H),flags=cv2.INTER_LANCZOS4,borderMode=cv2.BORDER_REFLECT).tobytes())
w.stdin.close(); w.wait(); print(len(pick)/24,'seconds')
