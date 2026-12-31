"""The sweep of his sword, smooth (Stephen, December 31, number 170: "this move does not feel fluid or smooth enough").
The film had three pictures for the whole swing: 48, 49, 50. Six more are made here out of its own drawings, twice as
large: the body goes over evenly from one drawing to the next, the arm turns in the shoulder, the blade runs along its
path and pulls the same fire behind it as in the film. swing.py ws -> work/done_hd/wsx/NNN.png, 0 to 8 is the swing."""
import sys,os,cv2,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bake
D=bake.D
def pts(l,ox,oy,X=460,Y=540): return np.float32([((x-ox)/.68+X,(y-oy)/.68+Y) for x,y in l])
q2=lambda l,ox,oy: pts(l,ox,oy,420,480)
# Read off a sheet at .68 size whose corner is 460,540; every drawing with its own place on that sheet.
G={'ws':{'real':{0:48,4:49,8:50},'keys':{0:'pa',4:'pm',8:'pb'},'turn':4,'a':48,'m':49,'rest':57,'cut':(745,770),
 # the same spots of his body in the first drawing, in the middle one and in the last one
 'pa':pts([(400,200),(420,172),(560,128),(583,150),(597,300),(597,460),(533,500),(500,485),(448,360),(403,38),(543,38),(472,130),(292,87),(243,168),(320,350),(245,500),(648,345),(650,505),(625,70)],0,0),
 'pm':pts([(413,188),(433,165),(568,122),(598,145),(606,300),(601,460),(540,495),(513,475),(473,340),(419,36),(566,38),(491,130),(310,127),(283,220),(336,370),(246,502),(647,345),(655,505),(606,80)],0,0),
 'pb':pts([(430,180),(448,158),(588,121),(615,143),(620,283),(610,468),(553,493),(518,473),(485,340),(423,30),(568,38),(494,128),(313,136),(300,238),(338,373),(248,503),(650,345),(655,505),(612,85)],0,0),
 'arm_a':pts([(285,192),(300,180),(322,175),(342,182),(356,210),(364,232),(340,242),(324,262),(300,285),(288,300),(230,330),(180,370),(130,420),(-160,480),(-160,330),(130,230),(225,185),(262,196)],0,0),
 'pad_a':pts([(238,175),(243,140),(285,100),(286,82),(330,95),(360,110),(385,125),(392,235),(365,232),(354,205),(342,180),(322,174),(300,178),(285,188),(262,182)],0,0),
 'arm_b':pts([(1318,862),(1325,822),(1345,812),(1368,815),(1385,835),(1398,862),(1408,885),(1432,905),(1462,955),(1440,968),(1420,990),(1405,1020),(1385,995),(1345,980),(1320,955),(1303,920),(1300,890)],952,612),
 'pad_b':pts([(1248,860),(1245,800),(1262,770),(1258,742),(1300,742),(1360,755),(1398,775),(1396,840),(1384,834),(1368,814),(1345,811),(1325,821),(1316,850),(1275,858)],952,612),
 'blade_b':pts([(1396,985),(1425,955),(1452,952),(1725,1122),(1795,1205),(1660,1172),(1408,1010)],952,612),
 'keep_m':pts([(1402,330),(1362,180),(1372,150),(1500,100),(1560,110),(1700,150),(1700,540),(1462,540)],952,0),
 'joint_a':(960,790),'joint_b':(1022,806),
 'hand':[(755,942),(838,1000),(910,1032),(975,1045),(1035,1048),(1075,1062),(1105,1072),(1130,1080),(1150,1083)],
 'tip':[(480,1132),(562,1216),(720,1302),(945,1368),(1172,1410),(1330,1424),(1470,1424),(1580,1414),(1658,1404)],
 'back':[(568,824),(471,942),(456,1042)],
 'root':(1118,1052),'point':(1676,1402)},
 # the shield is gone, the empty clamp is on his arm
 'wb':{'real':{0:39,3:40,5:41,8:43},'keys':{0:'pa',3:'pm',5:'pb',8:'pb'},'turn':3,'a':39,'rest':50,'cut':(757,782),
 'pa':q2([(432,95),(562,95),(492,175),(333,143),(286,218),(555,285),(418,345),(612,88),(632,265),(648,405),(712,528),(595,500),(240,527),(355,505),(355,380),(495,380),(588,383),(318,450)],0,0),
 'pm':q2([(445,95),(583,98),(509,178),(351,165),(315,252),(573,287),(463,350),(601,80),(648,250),(648,402),(712,528),(595,500),(240,528),(353,500),(375,388),(503,385),(595,380),(332,460)],0,0),
 'pb':q2([(451,90),(605,102),(517,178),(358,185),(345,278),(581,281),(483,313),(586,76),(668,258),(653,408),(712,528),(595,500),(240,528),(353,500),(381,391),(513,388),(601,373),(338,463)],0,0),
 'arm_a':q2([(300,222),(316,212),(332,205),(350,205),(380,222),(402,245),(410,270),(392,282),(360,285),(350,292),(340,312),(310,345),(250,360),(215,395),(120,445),(-60,470),(-60,380),(160,270),(205,285),(255,250),(290,240)],0,0),
 'pad_a':q2([(282,222),(290,180),(330,155),(330,136),(420,165),(425,200),(430,285),(408,262),(404,240),(380,218),(350,203),(332,203),(314,210),(302,220)],0,0),
 'arm_b':q2([(1330,893),(1342,866),(1365,855),(1392,852),(1408,872),(1412,890),(1425,905),(1440,930),(1475,965),(1480,985),(1445,1000),(1430,1040),(1405,1015),(1370,1005),(1350,985),(1338,945),(1340,915)],952,612),
 'pad_b':q2([(1288,898),(1288,830),(1305,810),(1300,790),(1345,790),(1400,810),(1425,830),(1422,878),(1412,872),(1392,850),(1365,853),(1340,864),(1328,888),(1310,898)],952,612),
 'blade_b':q2([(1425,1005),(1450,985),(1480,985),(1715,1132),(1775,1207),(1690,1190),(1440,1034)],952,612),
 'joint_a':(961,826),'joint_b':(1046,859),
 'hand':[(773,951),(835,990),(888,1015),(932,1031),(1030,1046),(1100,1051),(1122,1057),(1132,1062),(1138,1065)],
 'tip':[(472,1150),(535,1222),(680,1295),(858,1345),(1110,1361),(1335,1364),(1470,1363),(1560,1356),(1618,1347)],
 'back':[(590,1005),(508,1046),(469,1094)],'root':(1138,1065),'point':(1620,1346)}}
def read(p,i):
    x=cv2.imread(D+'done_hd/%s/%03d.png'%(p,i),-1).astype(np.float32); x[...,3]/=255; x[...,:3]*=x[...,3:]; return x
def poly(shape,q,soft=1.):
    m=np.zeros(shape,np.float32); cv2.fillPoly(m,[np.int32(np.round(q))],1); return cv2.GaussianBlur(m,(0,0),soft)
def on(a,b): return a+b*(1-a[...,3:])
def bend(x,frm,to): # the spots frm go to the spots to, everything between goes along (thin plate)
    h,w=x.shape[:2]; frm,to=np.float64(frm)/1000,np.float64(to)/1000; edge=np.float64([(0,0),(w,0),(0,h),(w,h)])/1000
    c=np.vstack([to,edge]); v=np.vstack([frm-to,edge*0]); U=lambda r2: r2*np.log(r2+1e-9); n=len(c)
    A=np.zeros((n+3,n+3)); A[:n,:n]=U(((c[:,None]-c[None])**2).sum(2))+np.eye(n)*1e-4; A[:n,n]=1; A[:n,n+1:]=c; A[n:,:n]=A[:n,n:].T; k=np.linalg.solve(A,np.vstack([v,np.zeros((3,2))]))
    gy,gx=np.mgrid[0:h+16:16,0:w+16:16]; g=np.stack([gx.ravel(),gy.ravel()],1)/1000; d=U(((g[:,None]-c[None])**2).sum(2))@k[:n]+k[n]+g@k[n+1:]
    d=(d*1000).reshape(gx.shape+(2,)).astype(np.float32); f=cv2.warpAffine(d,np.float32([[16,0,0],[0,16,0]]),(w,h),flags=cv2.INTER_LINEAR); y,xx=np.mgrid[0:h,0:w].astype(np.float32)
    return cv2.remap(x,xx+f[...,0],y+f[...,1],cv2.INTER_LINEAR)
def turn(x,joint,deg,to):
    M=cv2.getRotationMatrix2D(joint,deg,1); M[:,2]+=np.subtract(to,joint); return cv2.warpAffine(x,np.float32(M),(x.shape[1],x.shape[0]),flags=cv2.INTER_LINEAR)
def way(l,u): # smooth path through the given spots
    l=np.float64(l); u=min(max(u,0),len(l)-1.0001); i=int(u); f=u-i; p=[l[min(max(i+k,0),len(l)-1)] for k in (-1,0,1,2)]
    if i==0: p[0]=2*l[0]-l[1]
    return .5*(2*p[1]+(p[2]-p[0])*f+(2*p[0]-5*p[1]+4*p[2]-p[3])*f*f+(3*p[1]-p[0]-3*p[2]+p[3])*f**3)
st=lambda a,b,x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def fire(shape,g,u):
    """The fire behind the blade: a white-hot fan at the blade that runs out into a thin tail, all the way back to where he drew back."""
    out=np.zeros(shape+(4,),np.float32); A,R=110,30; long=u+3; tips=list(g['back'])+list(g['tip'])
    def before(s): return way(g['hand'],max(s,0)),way(tips,s+3)
    for i in range(A,0,-1):
        a0,a1=(i/A)**1.35,((i-1)/A)**1.35; a=(a0+a1)/2; h0,t0=before(u-long*a0); h1,t1=before(u-long*a1); w=.36*(1-a)**4+.042*(1-a)**.7+.003; haze=.26*np.exp(-a*8)
        for j in range(R):
            r0,r1=1-(2*w+haze)*(1-j/R),1-(2*w+haze)*(1-(j+1)/R); r=(r0+r1)/2; d=np.clip((r-(1-2*w))/(2*w),-9,1); d=(d+0.0)
            if d<0: al=.75*st(-haze/(2*w),0,d); hot=np.float64((18,92,250))
            else:
                core=st(.10,.42,d)*(1-st(.88,.97,d))*(1-st(.30,.62,a)); mid=st(.0,.3,d)*(1-st(.92,1,d)); hot=np.float64((16,82,245))*(1-mid)+np.float64((52,150,255))*mid; hot=hot*(1-core)+np.float64((226,247,255))*core; al=.75+.25*st(0,.2,d)
            q=np.float32([h0+(t0-h0)*r0,h0+(t0-h0)*r1,h1+(t1-h1)*r1,h1+(t1-h1)*r0]); cv2.fillConvexPoly(out,np.int32(np.round(q*8)),(*[float(c*al) for c in hot],float(al)),cv2.LINE_AA,3)
    return cv2.GaussianBlur(out,(0,0),1.8)
def whole(x): # one piece: no spark stays hanging in the air
    k,lab,q,_=cv2.connectedComponentsWithStats((x[...,3]>.3).astype(np.uint8)); m=(lab==1+int(np.argmax(q[1:,4]))).astype(np.uint8); return x*cv2.GaussianBlur(cv2.dilate(m,np.ones((5,5),np.uint8)).astype(np.float32),(0,0),1).clip(0,.5)[...,None]*2
def make(p):
    g=G[p]; a,b=read(p,g['a']),read(p,g['rest']); sh=a.shape[:2]; os.makedirs(D+'done_hd/%sx'%p,exist_ok=True)
    ma,mb,bl=poly(sh,g['arm_a']),poly(sh,g['arm_b']),poly(sh,g['blade_b']); arm_a=a*ma[...,None]; hot=((arm_a[...,2]>150*1.0)&(arm_a[...,1]>70)&(np.mgrid[0:sh[0],0:sh[1]][1]<790)).astype(np.float32)
    # his arm without the blade: the blade is laid on anew
    cut=poly(sh,g['arm_a']); xs=np.mgrid[0:sh[0],0:sh[1]][1]; lim=1-st(g['cut'][1],g['cut'][0],xs.astype(np.float32)); arm_a*=(1-(1-lim)*1)[...,None]
    body_a=a*(1-ma)[...,None]; pad_a=a*poly(sh,g['pad_a'])[...,None]; body_b=b*(1-np.maximum(mb,bl))[...,None]; arm_b=b*mb[...,None]*(1-.0); pad_b=b*poly(sh,g['pad_b'])[...,None]
    under=bend(read(p,g['m'])*poly(sh,g['keep_m'])[...,None],g['pm'],g['pb']) if 'm' in g else bend(body_a,g['pa'],g['pb'])*cv2.GaussianBlur(cv2.dilate((np.maximum(mb,bl)>.3).astype(np.uint8),np.ones((9,9),np.uint8)).astype(np.float32),(0,0),1.5)[...,None]; body_b=whole(body_b); body_b=on(body_b,under)
    n=b[...,:3]/np.maximum(b[...,3:],.01); burns=((n[...,2]>165)&(n[...,2]>n[...,0]-4)&((n[...,1]>95)|(n[...,2]>215))).astype(np.uint8); k,lab,q,_=cv2.connectedComponentsWithStats(burns*(bl>.5).astype(np.uint8)); burns=(lab==1+int(np.argmax(q[1:,4]))).astype(np.uint8); burns=cv2.GaussianBlur(cv2.dilate(cv2.morphologyEx(cv2.morphologyEx(burns,cv2.MORPH_CLOSE,np.ones((9,9),np.uint8)),cv2.MORPH_OPEN,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(27,27))),np.ones((3,3),np.uint8)).astype(np.float32),(0,0),1)
    blade=b*(bl*burns)[...,None]; r,t=np.float64(g['root']),np.float64(g['point'])
    def sword(h,q):
        e=(t-r); n=np.float64((-e[1],e[0]))/np.hypot(*e); d=q-h; k=np.float64((-d[1],d[0]))/np.hypot(*d); A=np.float32([r,t,r+n*60]); B=np.float32([h,q,h+k*60*min(1.15,.86+.14*np.hypot(*d)/np.hypot(*e))]); return cv2.warpAffine(blade,cv2.getAffineTransform(A,B),(sh[1],sh[0]),flags=cv2.INTER_LINEAR)
    def ang(j,h): return np.degrees(np.arctan2(h[1]-j[1],h[0]-j[0]))
    for u in range(9):
        if u in g['real']: q=read(p,g['real'][u])
        else:
            K=sorted(g['keys']); k=max(i for i in range(len(K)-1) if K[i]<=u); f=(u-K[k])/(K[k+1]-K[k]); dst=g[g['keys'][K[k]]]*(1-f)+g[g['keys'][K[k+1]]]*f; T=g['turn']; h,tp=way(g['hand'],u),way(g['tip'],u)
            if u<T: src=g['pa']; f=u/T; body,pad,arm,j0=body_a,pad_a,arm_a,g['joint_a']; j=np.float64(g['joint_a'])*(1-f)+np.float64(g['joint_b'])*f; h0=g['hand'][0]
            else: src=g['pb']; body,pad,arm,j0=body_b,pad_b,arm_b,g['joint_b']; j=np.float64(g['joint_b']); h0=g['hand'][8]
            body,pad=bend(body,src,dst),bend(pad,src,dst); arm=turn(arm,tuple(map(float,j0)),ang(j0,h0)-ang(j,h),j); l=np.float64(h)-j; reach=(np.hypot(*l),np.hypot(*(np.float64(h0)-np.float64(j0))))
            hand=j+l/reach[0]*reach[1]; hand=hand-(tp-hand)/np.hypot(*(tp-hand))*16; q=on(pad,on(arm,on(sword(hand,tp),on(fire(sh,g,u),body))))
        rgb=q[...,:3]/np.maximum(q[...,3:],.004); cv2.imwrite(D+'done_hd/%sx/%03d.png'%(p,u),np.dstack([rgb,q[...,3]*255]).clip(0,255).astype(np.uint8)); print(p,u,flush=True)
if __name__=='__main__': [make(p) for p in sys.argv[1:]]
