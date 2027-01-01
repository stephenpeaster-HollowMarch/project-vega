# His sword blows with the shield, and with the empty clamp (Stephen, 116 and 126), from the films of December 31.
# armed.py cut <film> ...   then   armed.py bake <clip> ...
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import finish,bake,numpy as np
# Where he stands in each film and how large: frame, scale to the standing clip, the point under him. Between two marks he goes over evenly.
WIDE=848 # of the films of December 31, night
AT={'sc':[(17,1.465,239,688),(33,1.415,242.5,691),(38,1.415,242.5,691),(42,1.421,241.6,699.7)],'sb':[(0,1.416,260.3,684.4)],'sa':[(0,1.496,272.4,650.1)],
 'ws':[(0,1.637,359.4,455.8)],'wb':[(0,1.806,359.5,434.4)],'wsa':[(13,1.543,365,501),(24,1.541,368,479)],'wsc':[(20,1.637,364.3,473.5),(36,1.569,359.9,481.5)],'wbc':[(29,1.727,339.6,461.8),(47,1.613,360,471.5)],
 # Drawn anew by the film model from key pictures of one and the same figure (Stephen, December 31, 175: new art is always generated, never cut together):
 # sws the sweep with the shield, swb without it, knr kneeling and getting up.
 'sws':[(0,1.585,466.5,446.5)],'swb':[(0,1.585,466.5,446.5)],'knr':[(0,1.345,322,554)]}
# And once more, each film now from his exact standing picture to the next finished drawing and back (kn/base.py, base2.py: 2688 wide,
# feet at 1440,1400 and .915 of the sharp cut-out, for getting up 1400,1310 and .84): ra rb he gets up, va vb vc the sweep with the
# shield, ua ub uc without it.
for p,(k,x,y) in {**{n:(.915,1440,1400) for n in ('va','vb','vc','ua','ub','uc')},**{n:(.84,1400,1310) for n in ('rk','ra','rb')}}.items(): AT[p]=[(0,1/(2*k*WIDE/2688),x*WIDE/2688,y*WIDE/2688)]
class Src(dict):
    def at(self,p,i):
        if p not in AT: return dict.__getitem__(self,p)
        m=np.array(AT[p],float); return tuple(float(np.interp(i,m[:,0],m[:,k])) for k in (1,2,3))
finish.SC.update({p:1/m[0][1] for p,m in AT.items()}); finish.LEAN=2.1
plain_key,plain_blade=finish.key,finish.blade
def key(f):
    o,al=plain_key(f); import cv2
    a=cv2.imread(f).astype(np.float32); mx=np.maximum(a[...,0],a[...,2]); raw=1-np.clip((a[...,1]-mx-10)/120,0,1)
    fire=raw*np.clip((a[...,2]-a[...,0]-60)/60,0,1); al=np.maximum(al,fire) # sparks and trails fly free of him
    if '/sws/' in f: o=glass(o,al)
    if '/sws/' in f or '/knr/' in f: # no lonely speck flies beside him
        n,lab,st,_=cv2.connectedComponentsWithStats((al>.15).astype(np.uint8)); al=al*np.isin(lab,[0]+[k for k in range(1,n) if st[k,4]>140])
    return o,al
# The glass of his shield is deep blue while he stands (clip guard). The new film drew it milky: the same blue for both, or it
# changes colour the moment he strikes. Only the glass: bands, rim, and the arm and the sword in front of it stay.
PANE=np.array([(436,164),(450,149),(573,122),(582,139),(585,271),(578,292),(580,393),(568,407),(526,417),(505,402),(485,310),(470,297)],np.int32)
def glass(o,al):
    import cv2
    h,w=al.shape; m=np.zeros((h,w),np.float32); cv2.fillPoly(m,[PANE],1); m=cv2.GaussianBlur(cv2.erode(m,np.ones((9,9),np.uint8)),(0,0),2)
    b,g,r=o[...,0],o[...,1],o[...,2]; cool=np.clip((b-.50*r)/(.14*r+4),0,1); light=np.clip((np.minimum(b,np.minimum(g,r))-196)/30,0,1)
    near=cv2.dilate(((b<.47*r)&(r>95)).astype(np.uint8),np.ones((3,3),np.uint8)); near=cv2.morphologyEx(near,cv2.MORPH_CLOSE,np.ones((33,33),np.uint8)); near=cv2.morphologyEx(near,cv2.MORPH_OPEN,np.ones((9,9),np.uint8)); m=m*(1-cv2.GaussianBlur(cv2.dilate(near,np.ones((9,9),np.uint8)).astype(np.float32),(0,0),1))
    k=cv2.GaussianBlur((m*cool*(1-light)).astype(np.float32),(0,0),.8)[...,None]; deep=np.stack([b*.80+8,g*.56,r*.44],-1)
    return o*(1-k)+deep*k
def blade(o,al,s): # the bright bands of the shield are no sword: a sword is wrapped in red
    import cv2
    red=((o[...,2]-o[...,0]>90)&(al>.4)).astype(np.uint8); near=cv2.dilate(red,np.ones((25,25),np.uint8)); blue=cv2.dilate(((o[...,0]-o[...,2]>40)&(al>.4)).astype(np.uint8),np.ones((9,9),np.uint8))
    return plain_blade(o,al*near*(1-blue),s)
finish.key=key; finish.blade=blade
run,still=bake.run,bake.still
# Everything lands on the same picture as in the old clips, so not one rule of the game changes:
# chop raised by 26, in the ground at 31, 90 long. Sweep drawn back by 28, off at 31, across in 14, 81 long.
# Drawn back by 28, held to 31, nine drawings for the blow itself, held, and back again: 81 pictures, as before.
SWEEP=lambda p: run(p,22,50,1)+[(p,50),(p,53),(p,54)]+[(p,k) for k in (56,58,60,62,70,72,74,76,78)]+[(p,k) for k in (80,82,84,86,88,90,92)]+[(p,k if k not in (97,98) else 96) for _,k in run(p,93,119,26/34)]
C={'chops':run('sc',13,37,24/26)+[('sc',37),('sc',38),('sc',39),('sc',40),('sc',41)]+run('sc',42,68,26/31)+run('wsc',26,50,24/22)+still('wsc',52,6),
 'chopc':run('sa',56,20,36/24)+still('sa',16,2)+[('sb',38),('sb',39),('sb',39),('sb',40),('sb',41)]+run('sb',42,70,28/31)+run('wbc',44,62,18/18)+still('wbc',62,10),
 'sweeps':SWEEP('sws'),
 'sweepc':run('wb',0,26,26/28)+[('wb',36),('wb',37)]+[('wbx',i) for i in range(9)]+[('wb',i) for i in range(44,50)]+still('wb',50,6)+run('wbc',29,34,1)+run('wbc',44,62,18/21)+still('wbc',62,4),
 # On his knee he breathes twice, then he pushes himself up with his whole weight.
 'kneel':run('knr',13,41,28/25)+run('knr',41,17,24/23)+run('knr',41,80,1)+[('knr',82)],
 'waitc':[('idleb',i) for i in range(106)],'chargec':(lambda r:r[56:]+r[:56])(run('runb',0,106,1.15))} # the loop begins with both feet on the road, so he never jumps from standing into a lifted leg
# The films of the night of December 31, 73 pictures each (ra 97), drawn on threes, one even slow speed. Here he gets his weight:
# along(p, from, to, how many pictures, bend): bend above 1 starts slowly and ends fast, below 1 the other way round.
def along(p,a,b,n,bend=1.0): return [(p,int(round(a+(b-a)*(k/max(1,n-1))**bend))) for k in range(n)]
# Drawn back in 28 with a hold at the end, held for 3, across in 9, held in motion for 8, back in 33: 81 pictures, as before.
# The blow itself: pictures chosen by the angle of the blade (measured), about fifteen degrees from one to the next, no picture twice.
# The film without the shield rests for a moment while the sword hangs straight down: left out.
BLOW={'vb':[4,10,14,22,34,43,52,61],'ub':[5,11,14,20,35,41,47,56]}
def sweep(a,b,c): return along(a,0,71,28,.72)+still(a,72,3)+[(b,k) for k in BLOW[b]]+along(b,63,72,9,.6)+along(c,0,72,33,1.0)
C['sweeps']=sweep('va','vb','vc'); C['sweepc']=sweep('ua','ub','uc')
# On his knee he breathes once, heavily. Then the foot comes under him, a short stop in the crouch, and he pushes himself up.
# Kling drew the breath on threes and the foot on sixes. Every finished drawing is used once and for an even time: two heavy
# breaths of pictures on twos, then one hard yank of the foot, a stamp that is held, and up without a stop.
C['kneel']=[('rk',k) for k,n in ((0,5),(10,2),(13,2),(16,2),(19,2),(22,2),(25,2),(28,2),(31,5),(46,2),(49,2),(52,2),(55,2),(58,2),(61,2),(64,2),(67,2)) for _ in range(n)]+[('ra',k) for k,n in ((13,2),(19,2),(25,2),(31,2),(37,1),(43,1),(49,1),(55,1),(61,1),(67,1),(73,1),(79,1),(85,2),(91,2),(96,1)) for _ in range(n)]+[('rb',k) for k in range(1,70,3)]+[('rb',72)]*4
bake.C=C; bake.SRC=Src({**bake.SRC,'idleb':(1.0,384,711),'runb':(1.0,384,711),'kneel':(1.0,384,711),'sbreak':(1.0,384,711)})
AT['wbx']=AT['wb']; finish.SC.update({p:1/AT[p][0][1] for p in ('wbx',)})
if __name__=='__main__':
    if sys.argv[1]=='count': print({k:len(v) for k,v in C.items()})
    if sys.argv[1]=='cut': finish.cut(sys.argv[2:])
    if sys.argv[1]=='bake': [bake.make(n) for n in sys.argv[2:]]
    if sys.argv[1]=='sharp': bake.HD,bake.Q,bake.QV=True,1.0,'6'; [bake.make(n) for n in sys.argv[2:]] # needs hd.py first
