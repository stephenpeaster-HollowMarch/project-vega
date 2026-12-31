"""Film 2: his plasma sword painted into every picture that shows the torn arm, and the broken second cut out.
sword_in.py <folder with 001.png ...> <sound source> <out.mp4>"""
import cv2, numpy as np, subprocess, sys, os
D,SND,OUT=sys.argv[1:4]; W,H=1080,1920; Z=2
get=lambda n: cv2.imread('%s/%03d.png'%(D,n))
WIDE=128; LONG=500
def blade(root,deg,n,length=LONG):
    """colour and alpha of the blade, plus its light. deg: from straight down toward the left"""
    a=np.radians(deg); u=np.array([-np.sin(a),np.cos(a)]); v=np.array([-u[1],u[0]]); wide=WIDE*(1+.025*np.sin(n*2.3)); r=np.array(root,float)
    P=lambda along,side: r+u*along+v*side*wide/2
    shape=lambda k,cut: np.array([P(-70,-k),P(length-wide*.95-cut*.2,-k),P(length-cut,.10*k),P(length-wide*.55-cut*.4,k),P(-70,k)])
    c=np.zeros((H*Z,W*Z,3),np.float32); al=np.zeros((H*Z,W*Z),np.float32); poly=lambda q:np.round(q*Z*16).astype(np.int32)
    cv2.fillPoly(al,[poly(shape(1.06,-6))],1.,cv2.LINE_AA,4); c[:]=(8,16,52)                       # ink
    steps=[(1.0,0,(18,62,232)),(.88,12,(28,110,250)),(.76,24,(70,176,255)),(.64,38,(160,226,255)),(.50,56,(226,248,255)),(.34,80,(250,255,255))]
    for k,cut,col in steps:
        m=np.zeros((H*Z,W*Z),np.float32); cv2.fillPoly(m,[poly(shape(k,cut))],1.,cv2.LINE_AA,4); c=c*(1-m[...,None])+np.float32(col)*m[...,None]
    for j in range(4):                                                                              # drawn streaks that run down the blade
        s=((n*.11+j*.27)%1)*length*.8; q=np.array([P(s,-.42+.26*j),P(s+90,-.36+.26*j),P(s+150,-.40+.26*j)]); cv2.polylines(c,[poly(q)],False,(150,214,250),5*Z,cv2.LINE_AA,4)
    c=cv2.resize(c,(W,H),interpolation=cv2.INTER_AREA); al=cv2.resize(al,(W,H),interpolation=cv2.INTER_AREA)
    d=cv2.distanceTransform((al<.5).astype(np.uint8),cv2.DIST_L2,5); light=.42*np.exp(-d/26)
    return c,al,light
def put(im,root,deg,n,front):
    c,al,_=blade(root,deg,n); x=im.astype(np.float32); f=cv2.GaussianBlur(front(im).astype(np.float32),(0,0),.8); seen=al*(1-f)
    # light only from what is really seen of it, so no edge shows on his arm
    big=cv2.morphologyEx((seen>.5).astype(np.uint8),cv2.MORPH_OPEN,np.ones((9,9),np.uint8)); d=cv2.distanceTransform(1-big,cv2.DIST_L2,5); light=.42*np.exp(-d/26)
    x=255-(255-x)*(1-(light*(1-seen))[...,None]*np.float32((40,130,255))/255); a=seen[...,None]; return np.clip(x*(1-a)+c*a,0,255).astype(np.uint8)
# THE CLAMP PLATE that held the shield (views/p2-bare-front.jpg). Kling left it out, both ends of its band are there.
PLATE={72:(597,884),78:(596,878),82:(587,834),90:(595,814),102:(607,775),131:(528,1114),133:(549,1112),136:(585,1110),140:(636,1092),145:(632,1092)}
VIEW=cv2.imread('art/bosses/dreadnought/views/p2-bare-front.jpg'); KP=2.08
ROUND=np.zeros(VIEW.shape[:2],np.float32); cv2.ellipse(ROUND,(int(675.5*16),int(464*16)),(int(46.5*16),int(50*16)),-14,0,360,1.,-1,cv2.LINE_AA,4)
def plate(im,n):
    k=[q for q in sorted(PLATE) if (q<=102)==(n<=102)]; cx,cy=[np.interp(n,k,[PLATE[q][m] for q in k]) for m in (0,1)]
    M=np.float32([[KP,0,cx-675.5*KP],[0,KP,cy-464*KP]]); c=cv2.warpAffine(VIEW,M,(W,H),flags=cv2.INTER_LANCZOS4).astype(np.float32); al=cv2.warpAffine(ROUND,M,(W,H),flags=cv2.INTER_CUBIC).clip(0,1); b,g,r=[im[...,m].astype(int) for m in range(3)]
    lum=im[int(cy)-170:int(cy)+170,int(cx)-170:int(cx)+170]; c=c*np.float32((1.0,.98,.98))
    if n<=102: front=((b>135)&(b-r>38))
    else:
        front=((r>205)&(g>112)); haze=np.interp(n,[131,133,136,138],[.62,.45,.10,0]); c=c*(1-haze)+np.float32((60,120,225))*haze
    f=cv2.dilate(front.astype(np.uint8),np.ones((3,3),np.uint8)).astype(np.float32); f=cv2.GaussianBlur(f,(0,0),1.); a=(al*(1-f))[...,None]; return np.clip(im*(1-a)+c*a,0,255).astype(np.uint8)
# START: the arm hangs at the left edge and sinks out of the picture. In front of the blade: red metal and cables.
ROOT={1:(40,1062),3:(28,1082),5:(6,1100),7:(0,1108),9:(-14,1112),10:(-16,1114)}
def start(n): k=sorted(ROOT); return tuple(np.interp(n,k,[ROOT[i][j] for i in k]) for j in (0,1))
def torn(im):
    b,g,r=[im[...,i].astype(int) for i in range(3)]; m=((r-b>34)|((r+g+b)/3<92)); y,x=np.mgrid[0:H,0:W]; m&=(y<1290)&(x<230); return cv2.morphologyEx(m.astype(np.uint8),cv2.MORPH_CLOSE,np.ones((3,3),np.uint8))
# END: he holds the arm back to the left. Followed by its red metal, from the last picture backwards.
# Measured by eye at the small flash on the forearm: the sparks confuse automatic tracking.
KEY={131:(12,-80),132:(8,-75),133:(4,-60),135:(4,-30),137:(0,-10),139:(0,-9),142:(3,0),145:(0,0)}
def where(n): k=sorted(KEY); return [np.interp(n,k,[KEY[i][j] for i in k]) for j in (0,1)]
def torn_edge(root,deg):
    """the arm in front of the blade up to one clean jagged edge, and the cannon in front of everything"""
    a=np.radians(deg); y,x=np.mgrid[0:H,0:W].astype(np.float32); al=(x-root[0])*-np.sin(a)+(y-root[1])*np.cos(a); side=-(x-root[0])*np.cos(a)-(y-root[1])*np.sin(a)
    P=np.array([[-140,-10],[-66,-6],[-52,30],[-38,2],[-22,14],[-10,46],[4,8],[18,22],[34,-4],[46,34],[60,4],[140,-10]],np.float32); edge=np.interp(side,P[:,0],P[:,1])
    return lambda im: ((al<edge)|((y>1068)&(x>18))).astype(np.uint8)
PLATE_FROM=76
out=[]
for n in range(1,103): im=get(n); out.append(put(im,start(n),7,n,torn) if n<=10 else plate(im,n) if n>=PLATE_FROM else im)
# From 4.3 s on Kling drew him wrong (cannon over his head, a claw, two spikes, one fin): the film ends in the glass, in a flash.
white=np.float32((235,250,255))
for i,k in enumerate((.30,.62,.88,1.)): f=out[-1 if i==0 else -1-i].astype(np.float32); z=1+.03*(i+1); f=cv2.warpAffine(f,np.float32([[z,0,W/2*(1-z)],[0,z,H/2*(1-z)]]),(W,H)); out.append(np.clip(f*(1-k)+white*k,0,255).astype(np.uint8))
w=subprocess.Popen(['ffmpeg','-loglevel','error','-y','-f','rawvideo','-pix_fmt','bgr24','-s','%dx%d'%(W,H),'-r','24','-i','-','-i',SND,'-filter_complex','[1:a]atrim=0:%.3f,asetpts=PTS-STARTPTS,afade=t=out:st=%.3f:d=0.12[s]'%(len(out)/24,len(out)/24-.12),'-map','0:v','-map','[s]','-c:v','libx264','-crf','15','-preset','medium','-pix_fmt','yuv420p','-c:a','aac','-b:a','192k',OUT],stdin=subprocess.PIPE)
for im in out: w.stdin.write(im.tobytes())
w.stdin.close(); w.wait(); print(len(out),'pictures',len(out)/24,'s')
os.makedirs(D+'/../o',exist_ok=True); [cv2.imwrite(D+'/../o/%03d.png'%(i+1),im) for i,im in enumerate(out) if i<11 or i>71]
