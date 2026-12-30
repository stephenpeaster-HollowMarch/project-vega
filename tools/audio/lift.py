"""Some sounds were nearly all bass, which small and PC speakers cannot play.
This adds the harmonics of that bass and brings the audible part (above about
400 Hz) to a set level. lift.py <folder of originals> writes assets/audio.
Also makes the hits on belt items: clink.ogg, a short metal tick."""
import subprocess, numpy as np, sys
SR=44100; D='assets/audio/'
AIM={'vega':-13,'nyx':-13,'boom':-14,'cannons':-14,'stomp':-15,'well_in':-14,'well_out':-14,'repulse':-14,'freeze':-15,'bars':-15,'heartbeat':-17,'orbital':-13,'d_cannon':-13}
def load(f):
    r=subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','1','-ar',str(SR),'-f','s16le','-'],capture_output=True,check=True).stdout; return np.frombuffer(r,np.int16)/32768.
def band(x,lo,hi):
    X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/SR); X*=1/(1+(lo/np.maximum(f,1))**4)*1/(1+(f/hi)**4); return np.fft.irfft(X,len(x))
def level(x):
    y=band(x,400,9000); k=2205; return 20*np.log10(max(np.sqrt((y[i:i+k]**2).mean()) for i in range(0,max(1,len(y)-k),k//2))+1e-6)
def save(n,x):
    p=subprocess.run(['ffmpeg','-v','error','-y','-f','s16le','-ac','1','-ar',str(SR),'-i','-','-c:a','libvorbis','-q:a','4',D+n+'.ogg'],input=(x.clip(-1,1)*32767).astype(np.int16).tobytes(),check=True)
if __name__=='__main__':
    src=sys.argv[1]
    for n,aim in AIM.items():
        x=load(f'{src}/{n}.ogg'); x=x/abs(x).max(); was=level(load(f'{src}/{n}.ogg'))
        low=band(x,30,500); env=np.sqrt(np.maximum(np.convolve(low**2,np.ones(400)/400,'same'),1e-9)); grit=band(np.tanh(6*low/(env.max()+1e-6)*.7),350,3800)*np.minimum(1,env/env.max()*1.6)
        rng=np.random.default_rng(3); snap=band(rng.normal(size=len(x)),1200,6000)*np.exp(-np.arange(len(x))/SR/.018)*.35 if n in('vega','nyx') else 0
        own=band(x,400,12000); mid=own/(abs(own).max()+1e-6)*.5+grit/(abs(grit).max()+1e-6)*.55+snap
        for _ in range(4): mid*=10**((aim-level(mid))/20); y=np.tanh((.55*low+mid)*1.05); mid*=10**((aim-level(y))/20)
        y=np.tanh((.55*low+mid)*1.05); f=min(len(y),900); y[-f:]*=np.linspace(1,0,f); save(n,y); print(n,'was',round(was),'now',round(level(y)),'peak',round(abs(y).max(),2))
    t=np.arange(int(.16*SR))/SR; y=sum(a*np.sin(2*np.pi*f*t)*np.exp(-t/d) for f,a,d in((1480,.5,.035),(2217,.4,.028),(3729,.3,.016),(5587,.18,.009))); y+=band(np.random.default_rng(5).normal(size=len(t)),2000,9000)*np.exp(-t/.004)*.35; y*=10**((-14-level(y))/20); save('clink',np.tanh(y))
