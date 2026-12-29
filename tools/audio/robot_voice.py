import numpy as np, subprocess, sys
from scipy.signal import butter,sosfilt,fftconvolve
SR=44100
def ff(src,af): r=subprocess.run(['ffmpeg','-v','error','-i',src,'-af',af,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True); return np.frombuffer(r.stdout,'<f4').copy()
def bp(x,k,f): return sosfilt(butter(2,f,k,fs=SR,output='sos'),x)
def comb(x,ms,g):
    d=int(ms*SR/1000); y=x.copy()
    for i in range(d,len(y),d): m=min(d,len(y)-i); y[i:i+m]+=g*y[i-d:i-d+m]
    return y
def robot(src,out,style):
    # tighten long pauses, then lower the voice without slowing it much
    trim='silenceremove=start_periods=1:start_threshold=-42dB:stop_periods=-1:stop_duration=0.22:stop_threshold=-42dB,aresample=44100'
    p=[.78,.70,.74][style]
    a=ff(src,f'{trim},asetrate={int(SR*p)},aresample={SR},atempo={min(1.32,1/p*.97)}')
    lo=ff(src,f'{trim},asetrate={int(SR*p*.5)},aresample={SR},atempo={min(1.32,1/p*.97)},atempo=2.0'); n=min(len(a),len(lo)); a=a[:n]; lo=lo[:n]; t=np.arange(n)/SR
    f=[52,38,70][style]; ring=a*np.sin(2*np.pi*f*t)*.55+a*.45
    x=.85*a+.5*ring+.6*bp(lo,'low',900)
    x=comb(x,[7.2,9.6,5.1][style],[.38,.45,.5][style])
    if style==2: q=2**5; k=np.repeat(x[::5],5)[:n]; x=.6*x+.5*np.round(k/np.abs(k).max()*q)/q*np.abs(k).max()
    x=x/np.abs(x).max(); x=np.tanh(x*2.3); x=bp(bp(x,'high',55),'low',7800)
    tail=int(1.1*SR); r=np.random.default_rng(3).normal(0,1,tail)*np.exp(-np.arange(tail)/SR*5.2); r=bp(r,'low',2600); w=fftconvolve(np.concatenate([x,np.zeros(tail)]),r)[:n+tail]; x=np.concatenate([x,np.zeros(tail)]); x=x/np.abs(x).max()+.30*w/np.abs(w).max()
    x=x/np.abs(x).max()*.9
    subprocess.run(['ffmpeg','-y','-v','error','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-af','loudnorm=I=-15:TP=-1.5','-ar',str(SR),out],input=x.astype('<f4').tobytes(),check=True); print(out,round(len(x)/SR,2))
if __name__=='__main__':
    for i,s in ((1,1),(2,0),(3,2)): robot(f'r{i}.mp3',f'v{i}.wav',s)
