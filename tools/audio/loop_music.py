import numpy as np, subprocess, sys
from scipy.signal import stft, fftconvolve
SR=44100
def rd(p): r=subprocess.run(['ffmpeg','-v','error','-i',p,'-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout; return np.frombuffer(r,'<f4').copy().reshape(-1,2)
i,out,lo,hi=sys.argv[1],sys.argv[2],float(sys.argv[3]),float(sys.argv[4]); y=rd(f'{i}.wav'); m=y.mean(1); sr=11025; d=m[:len(m)//4*4].reshape(-1,4).mean(1)
f,_,Z=stft(d,sr,nperseg=2048,noverlap=2048-512); M=np.abs(Z); fps=sr/512
# notes and drums, both matter
ok=(f>70)&(f<4200); p=np.round(24*np.log2(f[ok]/70)).astype(int); C=np.zeros((p.max()+1,M.shape[1])); np.add.at(C,p,M[ok]); A=np.log1p(C*60).T; A-=A.mean(0); A/=np.linalg.norm(A,axis=1,keepdims=True)+1e-6
n=len(A); w=int(6*fps); T=A@A.T; best=[]
for L in range(int(lo*fps),int(hi*fps)):
    q=np.diagonal(T,L); cs=np.concatenate([[0],np.cumsum(q)]); s=(cs[w:]-cs[:-w])/w; s=s[:max(0,n-L-w-int(6*fps))]; a0=int(3*fps)
    if len(s)<=a0: continue
    j=a0+int(np.argmax(s[a0:])); best.append((s[j],j,L))
best=sorted(best)[::-1]; pick=[]
for b in best:
    if all(abs(b[1]-c[1])>fps or abs(b[2]-c[2])>3 for c in pick): pick.append(b)
    if len(pick)==14: break
res=[]
for s,j,L in pick:
    a=int(j/fps*SR); b=int((j+L)/fps*SR); k=int(1.0*SR); r=int(.09*SR); ref=m[a:a+k]; seg=m[b-r:b+k+r]; c=fftconvolve(seg,ref[::-1],'valid'); e=np.sqrt(np.convolve(seg**2,np.ones(k),'valid') if False else np.maximum(np.cumsum(np.concatenate([[0],seg**2]))[k:]-np.cumsum(np.concatenate([[0],seg**2]))[:-k],1e-9)*(ref**2).sum()); c=c/e; q=int(np.argmax(c)); res.append((s+.6*c[q],s,c[q],a,b-r+q))
res.sort(reverse=True); print(i,[(round(float(s),2),round(float(c),2),round(a/SR,1),round((b-a)/SR,2)) for _,s,c,a,b in res[:4]]); _,s,c,a,b=res[0]
x=int(.04*SR); t=np.linspace(0,1,x)[:,None]; L=y[:b].copy(); L[-x:]=y[b-x:b]*np.sqrt(1-t)+y[a-x:a]*np.sqrt(t); L[:int(.02*SR)]*=np.linspace(0,1,int(.02*SR))[:,None]
L.astype('<f4').tofile(f'tmp{i}.f32'); j=subprocess.run(['ffmpeg','-hide_banner','-f','f32le','-ar',str(SR),'-ac','2','-i',f'tmp{i}.f32','-af','ebur128','-f','null','-'],capture_output=True,text=True).stderr; I=float([l for l in j.split('\n') if 'I:' in l][-1].split()[1]); g=-15.2-I
subprocess.run(['ffmpeg','-y','-v','error','-f','f32le','-ar',str(SR),'-ac','2','-i',f'tmp{i}.f32','-af',f'volume={g}dB,alimiter=limit=0.89','-c:a','libvorbis','-q:a','3',out],check=True); print('loop_from',out[-12:],a/SR,'length',b/SR)
