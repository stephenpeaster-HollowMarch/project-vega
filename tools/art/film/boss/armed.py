# His sword blows with the shield, and with the empty clamp (Stephen, 116 and 126), from the films of December 31.
# armed.py cut <film> ...   then   armed.py bake <clip> ...
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import finish,bake,numpy as np
# Where he stands in each film and how large: frame, scale to the standing clip, the point under him. Between two marks he goes over evenly.
AT={'sc':[(17,1.465,239,688),(33,1.415,242.5,691),(38,1.415,242.5,691),(42,1.421,241.6,699.7)],'sb':[(0,1.416,260.3,684.4)],'sa':[(0,1.496,272.4,650.1)],
 'ws':[(0,1.637,359.4,455.8)],'wb':[(0,1.806,359.5,434.4)],'wsa':[(13,1.543,365,501),(24,1.541,368,479)],'wsc':[(20,1.637,364.3,473.5),(36,1.569,359.9,481.5)],'wbc':[(29,1.727,339.6,461.8),(47,1.613,360,471.5)],
 # Drawn anew by the film model from key pictures of one and the same figure (Stephen, December 31, 175: new art is always generated, never cut together):
 # sws the sweep with the shield, swb without it, knr kneeling and getting up.
 'sws':[(0,1.585,466.5,446.5)],'swb':[(0,1.585,466.5,446.5)],'knr':[(0,1.345,322,554)]}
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
    return o,al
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
 'waitc':[('idleb',i) for i in range(106)],'chargec':run('runb',0,106,1.15)}
bake.C=C; bake.SRC=Src({**bake.SRC,'idleb':(1.0,384,711),'runb':(1.0,384,711),'kneel':(1.0,384,711),'sbreak':(1.0,384,711)})
AT['wbx']=AT['wb']; finish.SC.update({p:1/AT[p][0][1] for p in ('wbx',)})
if __name__=='__main__':
    if sys.argv[1]=='count': print({k:len(v) for k,v in C.items()})
    if sys.argv[1]=='cut': finish.cut(sys.argv[2:])
    if sys.argv[1]=='bake': [bake.make(n) for n in sys.argv[2:]]
    if sys.argv[1]=='sharp': bake.HD,bake.Q,bake.QV=True,1.0,'6'; [bake.make(n) for n in sys.argv[2:]] # needs hd.py first
