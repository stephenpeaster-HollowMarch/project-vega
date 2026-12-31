"""The busy arcade around the cabinet (Stephen, December 31: "some, non overwhelming, background
noise of a busy arcade"). Four layers from mix/arcade_room become one minute that loops without a
seam: people, machines across the hall, a pinball table on the left, small things on the right.
Nothing bright and nothing sudden, or it tires. arcade_room.py <out.ogg>"""
import subprocess,sys,os
import numpy as np
R=44100; LONG=60; D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'mix','arcade_room')
def read(name,filters):
    raw=subprocess.run(['ffmpeg','-v','error','-i',os.path.join(D,name),'-af',filters,'-ac','2','-ar',str(R),'-f','f32le','-'],capture_output=True).stdout
    return np.frombuffer(raw,np.float32).reshape(-1,2).astype(np.float64)
def level(x,db):
    # by its loudest second, so one bell does not decide
    n=R; e=np.sqrt(np.mean(x[:len(x)//n*n].reshape(-1,n,2)**2,axis=(1,2))); return x*(10**(db/20)/max(1e-6,np.percentile(e,90)))
def tame(x,most):
    # what jumps out is pressed down softly
    m=np.abs(x).max(axis=1); w=int(.012*R); env=np.convolve(m,np.ones(w)/w,'same'); g=np.minimum(1,(most/np.maximum(env,1e-6))**.7); g=np.convolve(g,np.ones(w*4)/(w*4),'same'); return x*g[:,None]
out=np.zeros((LONG*R,2))
def lay(x,at,pan=0.0,fade=1.2):
    x=x.copy(); n=int(fade*R); ramp=np.sin(np.linspace(0,np.pi/2,n))[:,None]; x[:n]*=ramp; x[-n:]*=ramp[::-1]
    x=x*np.array([min(1,1-pan),min(1,1+pan)]); i=(np.arange(len(x))+int(at*R))%len(out); np.add.at(out,i,x)
people=level(read('people.mp3','highpass=f=140,lowpass=f=4200'),-27)
machines=level(read('machines.mp3','highpass=f=200,lowpass=f=3000,aecho=0.8:0.5:61|97:0.28|0.2'),-31)
pinball=tame(level(read('pinball.mp3','highpass=f=220,lowpass=f=3600,aecho=0.8:0.5:43|89:0.3|0.2'),-33),.05)
details=tame(level(read('details.mp3','highpass=f=200,lowpass=f=4200,aecho=0.8:0.5:37|71:0.3|0.2'),-33),.05)
for k in range(3): lay(people,k*20,[-.15,.15,0][k],fade=9.9)
for k in range(3): lay(np.roll(machines,int(k*7.3*R),axis=0),k*20+6,[.25,-.2,.1][k],fade=9.9)
lay(pinball,9,-.45,2.0); lay(pinball[:int(9*R)]*.7,47,-.55,2.5); lay(details,28,.45,2.0)
out=tame(out,.14); peak=np.abs(out).max(); out*=min(1,.5/peak)
subprocess.run(['ffmpeg','-v','error','-y','-f','f64le','-ar',str(R),'-ac','2','-i','-','-c:a','libvorbis','-q:a','1.5',sys.argv[1]],input=out.tobytes())
# how even it is: loudness of every second, and the seam
e=20*np.log10(np.sqrt(np.mean(out.reshape(LONG,R,2)**2,axis=(1,2)))+1e-9); print('seconds',np.round(e,0).astype(int).tolist()); print('peak %.2f seam %.4f'%(np.abs(out).max(),np.abs(out[0]-out[-1]).max()))
