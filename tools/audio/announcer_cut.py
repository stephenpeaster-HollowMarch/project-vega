import numpy as np, subprocess, os
A='/home/user/project-vega/assets/audio/'; SR=44100
def rd(p): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',p,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout,'<f4').astype(float)
def loud(x): h=2205; e=np.sqrt(np.convolve(x**2,np.ones(h)/h,'same')); return e.max()
T={'r2.mp3':[(.04,.862),(1.443,2.125),(2.566,3.067),(3.588,4.029),(4.691,5.052),(5.874,6.234),(6.936,8.52)],'r9.mp3':[(.16,.843),(1.504,1.866),(2.608,3.109),(3.831,4.192),(4.935,5.376),(6.399,7.723)]}
def words(p,names):
    x=rd(p); h=882; e=np.sqrt(np.convolve(x**2,np.ones(h)/h,'same')); t=T[p]; cut=[0]
    for (a,b),(c,d) in zip(t,t[1:]): q=int((b-.05)*SR); r=int((c+.12)*SR); cut.append(q+int(np.argmin(e[q:r])))
    cut.append(len(x)); print(p,[round(c/SR,2) for c in cut],['%.3f'%(e[c]/e.max()) for c in cut[1:-1]])
    for n,a,b in zip(names,cut,cut[1:]):
        w=x[a:b].copy(); on=np.where(e[a:b]>.03*e.max())[0]; w=w[max(0,on[0]-500):on[-1]+1200]; f=220; w[:f]*=np.linspace(0,1,f); w[-f*3:]*=np.linspace(1,0,f*3); yield n,w
for p,names in (('r2.mp3',['a_continue','a_5','a_4','a_3','a_2','a_1','a_broke']),('r9.mp3',['a_9','a_8','a_7','a_6','a_0','a_over'])):
    for n,x in words(p,names):
        x.astype('<f4').tofile('w.f32'); subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','w.f32','w.wav'],check=True)
        old=loud(rd(A+n+'.ogg')); subprocess.run(['python3','/home/user/project-vega/tools/audio/announcer.py','w.wav','o.wav','3.5'],check=True)
        new=loud(rd('o.wav')); g=old/new; d=len(rd('o.wav'))/SR; keep=min(d,len(x)/SR+0.75)
        subprocess.run(['ffmpeg','-v','error','-y','-i','o.wav','-af',f'volume={g:.3f},alimiter=limit=0.95,atrim=0:{keep:.2f},afade=t=out:st={keep-.5:.2f}:d=0.5','-ac','1','-c:a','libvorbis','-q:a','4',n+'.ogg'],check=True); print(n,round(len(x)/SR,2),'->',round(keep,2),'gain %.2f'%g)
