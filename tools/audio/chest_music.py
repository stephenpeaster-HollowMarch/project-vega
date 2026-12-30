"""The treasure chest after a boss: our own tune, built the way docs/payout.md measured.

130 beats a minute, F sharp minor (at home in all our music), a fat bass on every
beat, loud at once and to the end, coins rattling all the time, a climb in the
last bar, then a dead stop and one bright chord. The better the rank, the longer
it runs and the more plays along: C 3 bars, B 4, A 5, S one bar of fireworks and 5.
chest_music.py <folder>  writes chest_land, chest_shake, chest_c, _b, _a, _s, chest_end
"""
import sys,os,subprocess,wave
import numpy as np
from scipy.signal import butter,sosfilt
SR=44100; OUT=sys.argv[1]; os.makedirs(OUT,exist_ok=True)
BEAT=60/130; S16=BEAT/4; BAR=BEAT*4
rng=np.random.default_rng(12)
f=lambda m:440*2**((m-69)/12)
T=lambda d:np.arange(int(d*SR))/SR
flt=lambda x,k,c:sosfilt(butter(2,c,k,fs=SR,output='sos'),x)
def put(y,x,at,g=1.0):
    i=int(round(at*SR))
    if i<0: x=x[-i:]; i=0
    e=min(len(y),i+len(x))
    if e>i: y[i:e]+=g*x[:e-i]
def saw(h,t,det=(0,)): return sum(2*((h*2**(c/1200)*t+.37*k)%1)-1 for k,c in enumerate(det))/len(det)
def kick(g=1): t=T(.30); return g*(np.sin(2*np.pi*np.cumsum(150*np.exp(-t/.028)+46)/SR)*np.exp(-t/.13)+.25*flt(rng.normal(size=len(t)),'low',4000)*np.exp(-t/.004))
def snare(): t=T(.22); return .55*flt(rng.normal(size=len(t)),'high',1400)*np.exp(-t/.07)+.5*np.sin(2*np.pi*196*t)*np.exp(-t/.05)
def hat(o): t=T(.12 if o else .05); return .30*flt(rng.normal(size=len(t)),'high',7000)*np.exp(-t/(.05 if o else .014))
def bass(m,d): t=T(d); x=.62*saw(f(m),t,(-6,6))+.9*np.sin(2*np.pi*f(m)*t)+.35*np.sin(2*np.pi*f(m-12)*t); return np.tanh(1.7*flt(x,'low',900))*np.minimum(1,t/.004)*np.minimum(1,(d-t)/.012)
def brass(ms,d): t=T(d); x=sum(saw(f(m),t,(-9,0,9)) for m in ms)/len(ms); return flt(x,'low',3400)*np.minimum(1,t/.008)*np.exp(-t/(d*1.1))*np.minimum(1,(d-t)/.02)
def chip(m,d,duty=.25): t=T(d); x=np.where((f(m)*t)%1<duty,1.,-1.)-(2*duty-1); return flt(x,'low',7500)*np.minimum(1,t/.002)*np.exp(-t/(d*.8))
def bell(m,d=.5,L=1.3): t=T(L); h=f(m); return sum(a*np.sin(2*np.pi*h*r*t+p)*np.exp(-t/(d*q)) for r,a,q,p in ((1,1,1,0),(2,.55,.6,.4),(3.01,.25,.4,1),(4.2,.18,.25,2),(5.43,.10,.15,3)))
def clink(): t=T(.20); b=rng.uniform(2500,4200); return sum(a*np.sin(2*np.pi*b*r*t+rng.uniform(0,6))*np.exp(-t/q) for r,a,q in ((1,1,.045),(1.51,.7,.03),(2.37,.45,.02)))+.4*rng.normal(size=len(t))*np.exp(-t/.002)
def echo(y,d,g,n=3):
    o=y.copy()
    for i in range(1,n+1): put(o,flt(y,'low',5000/i+900),d*i,g**i)
    return o
def boom(L=1.1): t=T(L); return np.sin(2*np.pi*np.cumsum(95*np.exp(-t/.09)+36)/SR)*np.exp(-t/.34)+.4*flt(rng.normal(size=len(t)),'low',700)*np.exp(-t/.16)
def crash(L=1.5): t=T(L); return flt(rng.normal(size=len(t)),'high',4200)*np.exp(-t/.40)
def save(name,y,peak=.92):
    y=np.tanh(1.25*y/np.abs(y).max())/np.tanh(1.25)*peak; n=int(.012*SR); y[-n:]*=np.linspace(1,0,n)
    p=OUT+'/'+name+'.wav'; w=wave.open(p,'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y*32000).astype(np.int16).tobytes()); w.close()
    subprocess.run(['ffmpeg','-loglevel','error','-y','-i',p,'-c:a','libvorbis','-q:a','4',OUT+'/'+name+'.ogg'],check=True); print(name,round(len(y)/SR,2),'s',os.path.getsize(OUT+'/'+name+'.ogg'))
# chord (bass, three notes) and the hook over it: sixteenth, note
SONG=[(42,(66,69,73),((0,78),(3,81),(6,85),(8,83),(11,81),(14,83))),
      (38,(66,69,74),((0,85),(3,86),(6,85),(8,81),(11,78),(14,81))),
      (45,(64,69,73),((0,88),(3,85),(6,81),(8,88),(10,90),(12,88),(14,85))),
      (40,(64,68,71),((0,83),(3,88),(6,90),(8,92),(10,90),(12,92),(14,95)))]
def run(bars,rank,intro):
    L=(len(bars)+intro)*BAR; y=np.zeros(int(L*SR)); duck=np.ones(len(y)); mel=np.zeros(len(y)); pad=np.zeros(len(y))
    def beat(at,strong=True):
        put(y,kick(1.05),at); i=int(at*SR); n=int(.11*SR); e=min(len(y),i+n); duck[i:e]=np.minimum(duck[i:e],np.linspace(.35,1,n)[:e-i])
    for r in range(intro*4): # fireworks: bangs and a roll that speeds up
        beat(r*BEAT)
        if r%2==0: put(y,boom(.8),r*BEAT,.7); put(y,crash(.9),r*BEAT+.10,.22)
        for k in range(4): put(y,snare(),(r+k/4)*BEAT,.22+.10*r)
        for k,m in enumerate((66,69,73,78,81,85,90,93)[r*2:r*2+2]): put(mel,bell(m,.3),(r+k/2)*BEAT,.5)
        put(pad,brass((54+r*2,61+r*2,66+r*2),BEAT*.95),r*BEAT,.55)
    for b,n in enumerate(bars):
        root,chord,hook=SONG[n]; o=(b+intro)*BAR; last=b==len(bars)-1
        for q in range(4):
            beat(o+q*BEAT)
            if q%2 and rank>0: put(y,snare(),o+q*BEAT,.55)
            for k in range(4):
                put(pad,bass(root+(12 if k==2 else 0),S16*.92),o+q*BEAT+k*S16,.62 if k else .30)
                put(y,hat(k==2),o+q*BEAT+k*S16,(.55 if k==2 else .28)*(1 if rank>0 else .7))
        for k in range(16): # the quick broken chord that never rests
            m=(chord+(chord[0]+12,))[(0,1,2,3,2,1,2,3)[k%8]]+12; put(mel,chip(m,S16*1.1,.5),o+k*S16,.15+.02*rank)
        for k,m in hook:
            put(mel,chip(m,S16*2.2),o+k*S16,.42)
            if rank>=1: put(mel,bell(m+(12 if rank>=3 else 0),.22,.6),o+k*S16,.26)
            if rank>=2: put(mel,chip(m-12,S16*2.0,.5),o+k*S16,.20)
        if rank>=1:
            for k in (0,3,6,10,12): put(pad,brass(tuple(m for m in chord)+((chord[0]+12,) if rank>=2 else ()),S16*(2.6 if k<12 else 3.6)),o+k*S16,.50+.08*rank)
        if rank>=3:
            for m in chord: put(pad,brass((m+12,),BAR*.98),o,.16)
        if last: # the climb
            t=T(BAR); sw=np.sin(2*np.pi*np.cumsum(300*2**(t/BAR*3))/SR)*.10+flt(rng.normal(size=len(t)),'high',2500)*.16; put(y,sw*(t/BAR)**2,o)
            for k in range(8,16): put(y,snare(),o+k*S16,.20+.05*(k-8))
            for k in range(24,32): put(y,snare(),o+k*S16/2,.18+.03*(k-24))
    coins=np.zeros(len(y)); start=intro*BAR
    for at in start+np.sort(rng.random(int((L-start)*(22+9*rank))))*(L-start-.05): put(coins,clink(),at,rng.uniform(.3,.9))
    y+=(pad*duck)*.95+echo(mel,S16*3,.24,2)*(.35+.65*duck)+coins*.13
    save('chest_'+'cbas'[rank],y)
if __name__=='__main__':
    run([0,2,3],0,0); run([0,1,2,3],1,0); run([0,1,0,2,3],2,0); run([0,1,0,2,3],3,1)
    # It falls out of the sky, hits the bridge, and says: look what is here.
    y=np.zeros(int(2.1*SR)); put(y,boom(1.2),.0,1.0); t=T(.35); put(y,flt(rng.normal(size=len(t)),'low',2600)*np.exp(-t/.07),0,.7)
    for k in range(5): put(y,clink(),.02+.05*k,.5*.7**k)
    for k,(m,at) in enumerate(((66,.30),(73,.30+S16*2),(78,.30+S16*4),(81,.30+S16*5),(85,.30+S16*6))): put(y,bell(m+12,.45),at,.42); put(y,brass((m,),.22),at,.30)
    save('chest_land',y)
    # Three jolts, each stronger, wood and iron and gold inside, light hissing out.
    y=np.zeros(int(1.0*SR))
    for j,(at,g) in enumerate(((0,.5),(.30,.72),(.58,1.0))):
        t=T(.20); put(y,np.sin(2*np.pi*np.cumsum(170*np.exp(-t/.03)+70+18*j)/SR)*np.exp(-t/.05),at,g)
        for k in range(7): put(y,clink(),at+rng.uniform(0,.16),g*rng.uniform(.2,.55))
    t=T(.95); put(y,flt(rng.normal(size=len(t)),'high',3000)*(t/.95)**2.5,.04,.35); put(y,np.sin(2*np.pi*np.cumsum(180*2**(t*2.2))/SR)*(t/.95)**2,.04,.22)
    save('chest_shake',y)
    # Dead stop, half a breath, then one bright chord that sparkles away.
    y=np.zeros(int(2.4*SR)); put(y,boom(.9),0,.8); put(y,crash(1.6),0,.30)
    for m in (69,73,76,81,83,88): put(y,bell(m,.95,2.2),.0,.34)
    put(y,brass((57,64,69,73,76),1.0),0,.75)
    for k,m in enumerate((81,85,88,93,97,100,105)): put(y,bell(m,.35,1.0),.16+k*.055,.22)
    save('chest_end',echo(y,.17,.25,3))
