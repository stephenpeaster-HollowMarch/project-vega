"""His approved shield arm (views/p2-bare-front.jpg) on any pose of his sword films, with or without the approved shield.
arm_on.py <pose.json> <out folder>   A pose: picture, joint (where the upper arm leaves the shoulder plate), size, turn,
erase (outline of the old arm), front (outlines of what stands before the shield: sword and sword arm)."""
import cv2, json, numpy as np, os, sys
V=cv2.imread('art/bosses/dreadnought/views/p2-bare-front.jpg').astype(np.float32); M=cv2.imread('art/bosses/dreadnought/hold/shield-master.png',-1).astype(np.float32)
at=lambda P: np.array([(340+x/3.6,240+y/3.6) for x,y in P])
ARM=at([(76,1170),(78,1125),(108,1075),(165,1040),(230,1020),(285,1022),(565,903),(558,888),(608,866),(645,868),(652,800),(680,755),(730,715),(800,685),(870,680),(912,690),(893,618),(878,600),(905,575),(985,545),(1060,530),(1092,512),(1180,480),(1260,460),(1330,468),(1392,480),(1390,455),(1345,415),(1335,385),(1350,350),(1330,300),(1345,185),(1560,125),(1630,95),(1695,140),(1700,200),(1695,270),(1665,292),(1685,312),(1722,435),(1703,495),(1707,525),(1762,515),(1802,580),(1820,650),(1815,690),(1750,797),(1690,802),(1682,865),(1530,937),(1508,1000),(1440,1037),(1352,1068),(1342,1112),(1110,1222),(1060,1227),(1000,1207),(950,1155),(850,1172),(800,1167),(755,1152),(692,1182),(650,1195),(412,1288),(385,1325),(300,1372),(220,1392),(170,1378),(110,1312),(80,1235)])
JOINT=np.array([775.,310.]); DISC=(660.,490.); K=.6076*.9
def outline(P,shape,z=1.,soft=.8):
    m=np.zeros(shape[:2],np.uint8); cv2.fillPoly(m,[np.round(np.array(P)*z*16).astype(np.int32)],255,cv2.LINE_AA,4); return cv2.GaussianBlur(m,(0,0),soft).astype(np.float32)/255
arm=np.dstack([V,outline(ARM,V.shape)*255])
def turn(p): # from the approved view to the pose
    a=np.deg2rad(p.get('turn',0)); s=p['size']; c,n=np.cos(a)*s,np.sin(a)*s; j=p['joint']
    return np.float32([[c,-n,j[0]-c*JOINT[0]+n*JOINT[1]],[n,c,j[1]-n*JOINT[0]-c*JOINT[1]]])
def lay(b,rgba,T): # premultiplied, so no edge takes colour from outside
    H,W=b.shape[:2]; a=rgba[...,3:]/255; q=cv2.warpAffine(np.dstack([rgba[...,:3]*a,a]),T,(W,H),flags=cv2.INTER_AREA if T[0,0]<1 else cv2.INTER_CUBIC); al=q[...,3:].clip(0,1); return b*(1-al)+q[...,:3],al[...,0]
def shield(b,T):
    H,W=b.shape[:2]; S=np.float32([[K,0,DISC[0]-480.2*K],[0,K,DISC[1]-516.8*K],[0,0,1]]); q=(np.vstack([T,[0,0,1]])@S)[:2]; a=M[...,3:]/255
    q=cv2.warpAffine(np.dstack([M[...,:3]*a,a]),np.float32(q),(W,H),flags=cv2.INTER_AREA); al=q[...,3].clip(0,1); c=q[...,:3]/np.maximum(al,.02)[...,None]; c=c[...,::-1]; B=b[...,::-1]
    glass=np.clip(1-np.abs(c-np.array([146,192,240])).sum(2)/60,0,1).astype(np.float32); glass=cv2.GaussianBlur(cv2.medianBlur((glass*255).astype(np.uint8),5),(0,0),.8).astype(np.float32)/255
    green=np.clip((B[...,1]-np.maximum(B[...,0],B[...,2])-60)/80,0,1)[...,None]; see=B*(1-green)+np.array([96,150,235.])*green # nothing behind the glass: a clear blue, never green
    warm=np.clip((np.minimum(see[...,0],see[...,1])-see[...,2]-60)/60,0,1)[...,None]
    tint=(see*np.array([.70,.76,.90])+np.array([6,24,58.]))*(1-warm)+(see*np.array([.97,.95,1.0])+np.array([0,8,20.]))*warm; tint=np.where(green>.5,np.array([120,165,235.]),tint)
    solid=c*.93+see*.07; o=glass[...,None]*tint+(1-glass[...,None])*solid; o=o*al[...,None]+B*(1-al[...,None])
    light=np.clip((c.min(2)-185)/50,0,1)*al*(1-glass); g=cv2.GaussianBlur(light.astype(np.float32),(0,0),6)*np.where(al>.5,1,0); o=255-(255-o)*(1-np.clip(g*1.25,0,1)[...,None]*np.array([.30,.62,.78]))
    return o[...,::-1].clip(0,255)
def on(p,b=None,glass=True):
    b=(cv2.imread(p['picture']) if b is None else b).astype(np.float32); T=turn(p); e=outline(p['erase'],b.shape,1,.6)[...,None]; plain=b.copy(); b=b*(1-e)+np.array([0,255,0.])*e
    b,_=lay(b,arm,T)
    if p.get('plate'): k=outline(p['plate'],b.shape)[...,None]; b=b*(1-k)+plain*k # his shoulder plate stays on top
    if glass: b=shield(b,T)
    for f in p.get('front',[]): k=outline(f,b.shape)[...,None]; k=k*(1-np.clip((plain[...,1:2]-np.maximum(plain[...,0:1],plain[...,2:3])-40)/60,0,1)); b=b*(1-k)+plain*k
    return b.clip(0,255).astype(np.uint8)
if __name__=='__main__':
    P=json.load(open(sys.argv[1])); os.makedirs(sys.argv[2],exist_ok=True)
    for n,p in P.items():
        for v,g in (('shield',True),('bare',False)): cv2.imwrite(os.path.join(sys.argv[2],n+'-'+v+'.png'),on(p,None,g))
