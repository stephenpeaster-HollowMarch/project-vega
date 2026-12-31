import sys; S='/tmp/claude-0/s/083671405296/scratchpad/k/'; sys.path.insert(0,S)
from plain import *
def textured(arm,view,size,mid=(0,.42,0),span=1.08,shield=False):
    b=build(**dict(arm,shield=shield)); S_,keep,parts,glass,m=b; S_=S_.copy(); S_[HORN]=skin(glob())[HORN]; s=Shot(VIEWS[view],size,mid=mid,span=span); s.tris(S_[F[keep]],FC[keep])
    for i,(n,t,c) in enumerate(parts): s.tris(t,np.tile(np.array((58,60,70) if n=='mount' else c,float),(len(t),1)),lit=n in('stump','collar','mount','rim'),pid=2+i)
    return s.out(),m
if __name__=='__main__':
    im,m=textured(ONE,'front',1024,mid=(0,.46,-.12),span=.62); im.save(S+'arm-guide.png')
    im,_=textured(ONE,'front',1024); im.save(S+'front-guide.png')
