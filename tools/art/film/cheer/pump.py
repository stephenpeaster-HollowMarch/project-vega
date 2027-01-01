"""pump.py: the cheer when she is back up (Stephen, January 1, 191): one soldier pumps his rifle and his fist, out of one film that starts and ends in the
drawing art/characters/soldier/stand.jpg. Rows 4 to 6 of tools/bridge3d/allies_cheer.png, eight cells each, in the
order in which they are shown. Run after bake.py and raise.py (rows 1 to 3).
He lies in his cell 0.82 times as large as in the other rows, as in the film, or the raised rifle would be cut off: the shader makes him larger again."""
import sys,subprocess,tempfile,glob,cv2,numpy as np
from bake import key
R='/home/user/project-vega/'; S=R+'tools/bridge3d/allies_cheer.png'; PICK=[13,16,18,19,22,33,35,39,40,41,45,54,56,60,62,63,64,68,74,84,95,22,100,105] # down into the knees, up, three times; number 21 is the fist beside the helmet: from there the rifle, already up, goes to his shoulder. The last two are not shown
TAKE=[22,34,38,46,62] # from upright beside him to his shoulder (row 3, the last five cells): up, he turns, right foot in the air, left foot in the air, aims
STAYS={46:24} # the film lets him drift: cells to the right, so that the boot he stands on is where it stays
def pictures(film): d=tempfile.mkdtemp(dir='/dev/shm'); subprocess.run(['ffmpeg','-v','error','-i',film,'-vsync','0',d+'/%03d.png'],check=True); return sorted(glob.glob(d+'/*.png'))
def clean(q):
    # The film keeps colour in blocks of two and lets the green ground shine through at the rim: blue turned teal there and the
    # outline went down in steps (two reviewers, January 1). The rim takes its share of green from what lies four pixels further in.
    a=q[...,3]; m=cv2.erode((a>245).astype(np.uint8),np.ones((3,3),np.uint8),iterations=4).astype(np.float32); w=cv2.GaussianBlur(m,(0,0),5)+1e-4
    v=cv2.GaussianBlur(q[...,:3]*m[...,None],(0,0),5)/w[...,None]; share=v[...,1]/np.maximum(np.maximum(v[...,0],v[...,2]),8); near=np.clip(w*40,0,1); rim=1-cv2.GaussianBlur(cv2.erode((a>245).astype(np.uint8),np.ones((3,3),np.uint8),iterations=3).astype(np.float32),(0,0),1)
    high=np.maximum(q[...,0],q[...,2]); g=np.minimum(q[...,1],high*(np.maximum(share,.45)*near+.55*(1-near))+4); q[...,1]+=(g-q[...,1])*rim
    b=cv2.GaussianBlur(a,(0,0),1.5)/255; q[...,3]=np.clip((b-.5)*2.2+.42,0,1)*255 # the same outline without steps, half a pixel further in
    return q
def main():
    F=pictures(R+'art/characters/soldier/cheer/film.mp4'); A=pictures(R+'art/characters/soldier/aim/film.mp4')
    old=cv2.imread(S,cv2.IMREAD_UNCHANGED); sheet=np.zeros((2304,2304,4),np.uint8); sheet[:1152]=old[:1152]; ref=old[768:1152,576:864]; ref=ref[ref[...,3]>250][:,:3].mean(0) # he stands: the same drawing
    first=key(F[0]); gain=(ref+2)/(first[first[...,3]>250][:,:3].mean(0)+2); print('gain',gain.round(2),'pictures',len(F))
    k=first.shape[1]/1024; cell=288/768
    for n,f,by in [(8*3+n,F[i],0) for n,i in enumerate(PICK)]+[(8*2+3+n,A[i],STAYS.get(i,0)) for n,i in enumerate(TAKE)]:
        q=clean(key(f)); q[...,:3]*=gain; p=q.copy(); p[...,:3]*=p[...,3:]/255
        s=cell/k; M=np.float32([[s,0,144-512*cell+by],[0,s,350-939*cell]]) # his feet stand on 939 of 1024 in the film, on 350 of 384 in the cell
        small=cv2.GaussianBlur(p,(0,0),max(.01,.42/s-.3)); c=cv2.warpAffine(small,M,(288,384),flags=cv2.INTER_LINEAR); a=c[...,3:]; c[...,:3]=np.where(a>1,c[...,:3]*255/np.maximum(a,1),0)
        r=n//8; sheet[384*r:384*r+384,288*(n%8):288*(n%8)+288]=c.clip(0,255).astype(np.uint8)
    cv2.imwrite(S,sheet,[cv2.IMWRITE_PNG_COMPRESSION,9])
if __name__=='__main__': main()
