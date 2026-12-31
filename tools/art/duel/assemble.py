#!/usr/bin/env python3
"""From Stephen's clips to the duel in the game, in one step. (join.py and track.py are the old way for the first three drafts.)
  assemble.py <plan.json> <out folder> [check]
The plan, all pictures counted from 1:
 {"size":[720,1280],
  "shots":{"charge":{"film":"1.mp4","from":1,"to":96,"spots":{"head":{"1":[0.5,0.3],"40":[0.52,0.28]}}}, ...},   in the order they are shown
  "broken":[{"film":"2.mp4","from":1,"to":120},{"film":"3.mp4"}],   all hit: any number of pieces, cut in a white flash
  "landed":[{"film":"4.mp4"}], "hurts":60}                          missed: "hurts" is the picture of landed in which it hits her
Places are shares of the picture. A few by eye are enough, optical flow fills in what lies between.
Writes film_duel_charge.bin, duel_path.gd and, with check, check.mp4 with the rings drawn in. Nothing goes into the game by itself."""
import cv2, json, numpy as np, os, subprocess, sys
RATE=24
def pictures(path,W,H):
    # any size and any rate: filled to the frame, the middle stays
    f='fps=%d,scale=%d:%d:force_original_aspect_ratio=increase:flags=lanczos,crop=%d:%d'%(RATE,W,H,W,H)
    raw=subprocess.run(['ffmpeg','-loglevel','error','-i',path,'-vf',f,'-f','rawvideo','-pix_fmt','bgr24','-'],stdout=subprocess.PIPE,check=True).stdout
    return np.frombuffer(raw,np.uint8).reshape(-1,H,W,3)
def flow(a,b,p,r):
    mask=np.zeros_like(a); cv2.circle(mask,(int(p[0]),int(p[1])),r,255,-1); q=cv2.goodFeaturesToTrack(a,40,.01,4,mask=mask)
    if q is None: return p
    t,s,_=cv2.calcOpticalFlowPyrLK(a,b,q,None,winSize=(31,31),maxLevel=4); k=s.ravel()==1
    return p if k.sum()<4 else np.array(p)+np.median((t-q).reshape(-1,2)[k],axis=0)
def follow(clip,keys,W,H):
    """one place for every picture; every place given by eye is met exactly"""
    small=[cv2.cvtColor(cv2.resize(im,(480,round(480*H/W))),cv2.COLOR_BGR2GRAY) for im in clip]; h=small[0].shape[0]; n=len(small)
    at={int(k)-1:np.array([v[0]*480,v[1]*h]) for k,v in keys.items()}; ks=sorted(at); path={}
    assert ks and 0<=ks[0] and ks[-1]<n,'a place outside its shot: %s of %d'%([k+1 for k in ks],n)
    for i,k in enumerate(ks):
        end=ks[i+1] if i+1<len(ks) else n-1; raw=[at[k]]
        for m in range(k,end): raw.append(flow(small[m],small[m+1],raw[-1],34))
        miss=(at[end]-raw[-1]) if end in at else np.zeros(2)
        for j,q in enumerate(raw): path[k+j]=q+miss*j/max(1,end-k)
    p=raw=at[ks[0]]
    for m in range(ks[0],0,-1): p=flow(small[m],small[m-1],p,34); path[m-1]=p
    P=np.array([path[m] for m in range(n)]); Q=np.pad(P,((2,2),(0,0)),'edge'); P=np.stack([np.convolve(Q[:,i],np.array([1,2,3,2,1])/9,'valid') for i in (0,1)],1)
    return [(float(np.clip(x/480,0,1)),float(np.clip(y/h,0,1))) for x,y in P]
def main(plan,out,check):
    base=os.path.dirname(os.path.abspath(plan)); p=json.load(open(plan)); W,H=p['size']; os.makedirs(out,exist_ok=True); cache={}
    def piece(q):
        f=os.path.join(base,q['film']); cache.setdefault(f,pictures(f,W,H)); a=cache[f]; z=q.get('to',len(a)); assert 1<=q.get('from',1)<=z<=len(a),'%s has %d pictures'%(q['film'],len(a)); return a[q.get('from',1)-1:z]
    film=[]; begin={}; long={}; spots={}
    for name,q in p['shots'].items():
        c=piece(q); begin[name]=len(film); long[name]=len(c); film+=list(c); spots[name]={s:follow(c,k,W,H) for s,k in q['spots'].items()}
    end=len(film); white=np.full((H,W,3),(240,252,255),np.uint8)
    def tail(parts):
        n=0
        for i,q in enumerate(parts):
            for j,im in enumerate(piece(q)): film.append(cv2.addWeighted(im,j/5,white,1-j/5,0) if i and j<5 else im); n+=1
        return n
    broken=tail(p['broken']); landed=tail(p['landed']); cuts=sorted(set(list(begin.values())+[end,end+broken]))
    w=subprocess.Popen(['ffmpeg','-loglevel','error','-y','-f','rawvideo','-pix_fmt','bgr24','-s','%dx%d'%(W,H),'-r',str(RATE),'-i','-','-an','-c:v','libx264','-preset','medium','-crf','23','-g','12','-force_key_frames',','.join('%.4f'%(c/RATE) for c in cuts),'-pix_fmt','yuv420p','-movflags','+faststart','-f','mp4',os.path.join(out,'film_duel_charge.bin')],stdin=subprocess.PIPE)
    for im in film: w.stdin.write(im.tobytes())
    w.stdin.close(); assert w.wait()==0
    names=', '.join('"%s"'%s for s in begin); d=lambda m:'{'+','.join('"%s":%d/24.0'%(k,v) for k,v in m.items())+'}'
    gd='extends RefCounted\n\n# Made by tools/art/duel/assemble.py. The cuts of the joined film, in seconds, and\n# where each spot of his body is in every picture of it, in thousandths, x and y in turn.\nconst RATE:=24.0\nconst SHAPE:=Vector2(%d,%d)\nconst SHOTS:=[%s]\nconst BEGIN:=%s\nconst LONG:=%s\nconst END:=%d/24.0\nconst BROKEN:=%d/24.0\nconst LANDED:=%d/24.0\nconst HURTS:=%d/24.0\nconst AT:={\n'%(W,H,names,d(begin),d(long),end,broken,landed,max(1,p.get('hurts',1)))
    gd+=',\n'.join(' "%s":{'%s+',\n  '.join('"%s":[%s]'%(k,','.join('%d,%d'%(round(x*1000),round(y*1000)) for x,y in v)) for k,v in q.items())+'}' for s,q in spots.items())+'}\n'
    open(os.path.join(out,'duel_path.gd'),'w').write(gd)
    print('pictures',len(film),'shots',begin,'end',end,'broken',broken,'landed',landed,'MB %.1f'%(os.path.getsize(os.path.join(out,'film_duel_charge.bin'))/1e6))
    if check:
        w=subprocess.Popen(['ffmpeg','-loglevel','error','-y','-f','rawvideo','-pix_fmt','bgr24','-s','%dx%d'%(W,H),'-r','24','-i','-','-c:v','libx264','-pix_fmt','yuv420p','-crf','24',os.path.join(out,'check.mp4')],stdin=subprocess.PIPE)
        for s,a in begin.items():
            for n in range(long[s]):
                im=film[a+n].copy()
                for k,v in spots[s].items(): c=(int(v[n][0]*W),int(v[n][1]*H)); cv2.circle(im,c,W//14,(0,0,0),10); cv2.circle(im,c,W//14,(60,210,255),6); cv2.putText(im,k,(c[0]-30,c[1]-W//12),0,.8,(255,255,255),2)
                w.stdin.write(im.tobytes())
        w.stdin.close(); w.wait()
if __name__=='__main__': main(sys.argv[1],sys.argv[2],len(sys.argv)>3)
