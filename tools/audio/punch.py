"""Makes a shot hit hard on a phone speaker: cuts the silence before it, adds a
short pitch drop under the attack, drives the mids and levels it.
punch.py in.mp3 out.ogg [length s] [thump 0..1] [drive] [fall]"""
import sys, subprocess, numpy as np
SR=44100
def load(f): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout,np.float32).copy()
def main():
    x=load(sys.argv[1]); long=float(sys.argv[3]) if len(sys.argv)>3 else 1.5; thump=float(sys.argv[4]) if len(sys.argv)>4 else .6; drive=float(sys.argv[5]) if len(sys.argv)>5 else 2.5; fall=float(sys.argv[6]) if len(sys.argv)>6 else 4.5
    x/=np.abs(x).max()+1e-6; env=np.convolve(np.abs(x),np.ones(220)/220,'same'); peak=np.argmax(env>.5*env.max()); start=max(0,peak-int(.012*SR)); x=x[start:start+int(long*SR)]
    t=np.arange(len(x))/SR; f=62+190*np.exp(-t*26); body=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*8.5); crack=np.random.default_rng(3).normal(0,1,len(x))*np.exp(-t*210)*.35
    y=x+thump*(body*.95+crack); y=np.tanh(y*drive)/np.tanh(drive)
    fade=np.clip((t[-1]-t)/.25,0,1); y*=fade*(.16+.84*np.exp(-t*fall)); y*=.72/np.abs(y).max()
    p=subprocess.run(['ffmpeg','-y','-v','error','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-af','highpass=f=75,equalizer=f=380:t=q:w=.9:g=5,equalizer=f=1100:t=q:w=.8:g=6,alimiter=limit=.8:level=disabled','-c:a','libvorbis','-b:a','112k',sys.argv[2]],input=y.astype(np.float32).tobytes()); mid=lambda q:10*np.log10((np.abs(np.fft.rfft(q[:SR//3]))[50:1100]**2).mean()+1e-9)
    print(sys.argv[2],round(len(y)/SR,2),'s, loudness of the first third',round(20*np.log10(np.sqrt((y[:SR//3]**2).mean())),1),'dB')
main()
