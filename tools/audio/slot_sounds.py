import numpy as np, subprocess, sys, os
from scipy.signal import butter, sosfilt
SR=44100; D='/tmp/claude-0/s/083671405296/scratchpad/slot/'; A='/home/user/project-vega/assets/audio/'
rng=np.random.default_rng(7)
f=lambda m:440*2**((m-69)/12)
# E F# A B C#: at home in the battle, the menu and Overdrive music alike
LAD=[71,73,76,78,81,83,85,88]
def env(n,a,d): t=np.arange(n)/SR; return np.minimum(1,t/a)*np.exp(-t/d)
def put(y,x,at,g=1.0):
    k=int(at*SR); e=min(len(y),k+len(x)); 
    if e>k: y[k:e]+=g*x[:e-k]
def lp(x,c): return sosfilt(butter(2,c,fs=SR,output='sos'),x)
def bp(x,a,b): return sosfilt(butter(2,[a,b],'band',fs=SR,output='sos'),x)
def bell(h,d=.55,L=1.2): # brass bell of the old machines
    n=int(L*SR); t=np.arange(n)/SR; return sum(a*np.sin(2*np.pi*h*r*t+p)*np.exp(-t/(d*q)) for r,a,q,p in((1,1,1,0),(2,.55,.6,.4),(3.01,.25,.4,1),(4.2,.18,.25,2),(5.43,.10,.16,.7)))*np.minimum(1,t/.0015)*.5
def glass(h,d=.32,L=1.1): # mallet on glass, soft and round
    n=int(L*SR); t=np.arange(n)/SR; x=np.sin(2*np.pi*h*t)*np.exp(-t/d)+.34*np.sin(2*np.pi*h*3.93*t)*np.exp(-t/(d*.22))+.22*np.sin(2*np.pi*h*2*t)*np.exp(-t/(d*.7))+.10*np.sin(2*np.pi*h*1.003*t)*np.exp(-t/(d*1.6)); return x*np.minimum(1,t/.004)*.55
def chip(h,d=.16,L=.6,duty=.25):
    n=int(L*SR); t=np.arange(n)/SR; ph=(h*t)%1; x=np.where(ph<duty,1.,-1.)-(2*duty-1); return lp(x,6500)*np.minimum(1,t/.002)*np.exp(-t/d)*.34
def clink(set_): # one coin on metal
    n=int(.22*SR); t=np.arange(n)/SR; b=rng.uniform(2300,3600)*(1 if set_==1 else 1.12)
    if set_==3: return chip(f(rng.choice([88,90,93,95])),.03,.10)*.6
    x=sum(a*np.sin(2*np.pi*b*r*t+rng.uniform(0,6))*np.exp(-t/q) for r,a,q in((1,1,.05),(1.51,.7,.035),(2.37,.45,.02))); x+=.5*rng.normal(size=n)*np.exp(-t/.003); return lp(x,7500 if set_==1 else 6000)*.16
def pour(set_,L,n,rise=False):
    y=np.zeros(int((L+.3)*SR)); at=np.sort(rng.beta(1.3,1.7,n))*L
    for a in at: put(y,clink(set_),a,rng.uniform(.45,1.0))
    return y
def echo(y,d=.11,g=.28,n=3):
    o=np.concatenate([y,np.zeros(int(d*n*SR))]); 
    for i in range(1,n+1): put(o,lp(y,4200/i+800),d*i,g**i)
    return o
NOTE={1:bell,2:glass,3:chip}
def seq(s,notes,step,L,d=None,g=1.0):
    y=np.zeros(int(L*SR))
    for i,m in enumerate(notes): put(y,NOTE[s](f(m),d) if d else NOTE[s](f(m)),i*step,g)
    return y
def fade(y,p,dur=.03): n=int(dur*SR); y=y.copy(); y[-n:]*=np.linspace(1,0,n); return y/max(1e-6,np.abs(y).max())*p
def build(s):
    o={}; N=NOTE[s]
    for i,m in enumerate(LAD):
        y=np.zeros(int(.62*SR)); put(y,N(f(m),{1:.22,2:.20,3:.09}[s]),0,.75); put(y,N(f(m+(12 if s==3 else 7 if i%5 in(0,2,3) else 12) if s!=2 else m+12),{1:.16,2:.16,3:.08}[s]),.055,.5); put(y,clink(s),.01,.55); o[f'step{i+1}']=fade(y,.62)
    o['heart']=fade(echo(seq(s,[69,73,76,81],.075,.9,{1:.35,2:.35,3:.16}[s]),.13,.22,2),.62)
    y=seq(s,[76,81,85,88],.045,.6,{1:.18,2:.20,3:.07}[s]); put(y,pour(s,.16,4),.05,.8); o['gem']=fade(y,.60)
    y=np.zeros(int(1.75*SR)); put(y,seq(s,[69,73,76,81,85,88],.065,1.2,.22 if s!=3 else .09),0,.8); 
    for k in range(6): put(y,N(f(88 if k%2 else 85),.20 if s!=3 else .07),.42+k*.075,.55)
    put(y,pour(s,.95,34),.38,1.0); o['double']=fade(y,.80)
    y=np.zeros(int(2.5*SR)); put(y,seq(s,[64,69,73,76,81,85,88],.085,1.6,.3 if s!=3 else .11),0,.8)
    for c in (69,73,76,81): put(y,N(f(c),.75 if s!=3 else .35,1.4 if s!=3 else 1.2),.68,.42)
    put(y,pour(s,1.3,46),.55,.9); o['hundred']=fade(y,.82)
    y=np.zeros(int(4.0*SR)); 
    for k in range(26): put(y,N(f([88,85,81,85][k%4]-(12 if s==1 else 0)),.24 if s!=3 else .08),k*.07,.42) # the winner's bell
    for j,(c,t) in enumerate((((69,73,76),0),((71,76,80),.62),((73,76,81),1.24),((69,76,81,85),1.86))):
        for m in c: put(y,N(f(m),.6 if s!=3 else .3,1.4 if s!=3 else 1.0),t,.5)
    put(y,pour(s,3.1,150),.5,1.05); o['win']=fade(y,.90,.25)
    n=int(.42*SR); t=np.arange(n)/SR; fr=np.where(t<.13,f(52),f(47)); ph=2*np.pi*np.cumsum(fr)/SR; b=np.sin(ph)+.45*np.sin(2*ph)+(.35*np.sign(np.sin(ph)) if s==3 else .2*np.sin(3*ph)); o['trap']=fade(lp(b,1500)*np.minimum(1,t/.004)*np.exp(-((t%.13 if False else t))/.22),.72)
    n=int(.34*SR); t=np.arange(n)/SR; ph=2*np.pi*np.cumsum(120*np.exp(-t/.06)+48)/SR; o['hurt']=fade(np.sin(ph)*np.exp(-t/.10)+.25*lp(rng.normal(size=n),900)*np.exp(-t/.04),.8)
    y=seq(s,[76,80,83],.09,.9,{1:.30,2:.28,3:.12}[s]); o['runner']=fade(y,.60)
    o['move']=fade(N(f(81),{1:.05,2:.06,3:.03}[s],.16),.30); o['pick']=fade(seq(s,[76,83],.06,.45,{1:.14,2:.14,3:.07}[s]),.5); o['back']=fade(seq(s,[76,71],.07,.45,{1:.12,2:.12,3:.06}[s]),.42)
    n=int(.045*SR); t=np.arange(n)/SR; o['pop']=fade(bp(rng.normal(size=n),500,1700)*np.exp(-t/.010)+.6*np.sin(2*np.pi*420*np.exp(-t*9)*t)*np.exp(-t/.012),.30,.01)
    return o
def save(y,p): subprocess.run(['ffmpeg','-y','-v','error','-f','f32le','-ar',str(SR),'-ac','1','-i','-']+p,input=y.astype('<f4').tobytes(),check=True)
def load(n,a=0,L=None):
    r=subprocess.run(['ffmpeg','-v','error','-ss',str(a)]+(['-t',str(L)] if L else [])+['-i',A+n+'.ogg','-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout; return np.frombuffer(r,'<f4').copy()
EV=[(1.0,'step1','PICKUP'),(1.9,'step2','PICKUP 2 IN A ROW'),(2.8,'step3','PICKUP 3'),(3.6,'step4','PICKUP 4'),(4.4,'step5','PICKUP 5'),(5.2,'step6','PICKUP 6'),(6.5,'heart','HEART'),(7.8,'gem','GEM'),(9.1,'double','DOUBLE'),(11.6,'runner','RUNNER COMING'),(13.0,'trap','TRAP'),(14.3,'hurt','HIT'),(15.6,'hundred','100 TROOPS'),(18.7,'win','BOSS DOWN')]
if __name__=='__main__':
    L=23.2; mus=load('m_battle',20,L); gun=load('vega'); sq=load('squad')
    for s in (1,2,3):
        o=build(s); os.makedirs(D+str(s),exist_ok=True)
        for k,y in o.items(): save(y,['-c:a','libvorbis','-q:a','4',D+f'{s}/{k}.ogg'])
        m=np.zeros(int(L*SR)); mu=mus[:len(m)]*10**(-13/20); duck=np.ones(len(m))
        for t,n,_ in EV:
            k=int(t*SR); d={'double':.45,'hundred':.4,'win':.25}.get(n,.8); e=min(len(m),k+len(o[n])); duck[k:e]=np.minimum(duck[k:e],d)
        w=int(.12*SR); duck=np.convolve(duck,np.ones(w)/w,'same'); m+=mu*duck
        for t in np.arange(.4,18.3,.166): put(m,gun,t,10**(-25/20)); put(m,sq,t+.05,10**(-27/20))
        for t in np.arange(.5,18.2,.21): put(m,o['pop'],t,.28)
        for t,n,_ in EV: put(m,o[n],t,10**({'hurt':-5,'trap':-4,'win':-1,'double':-2,'hundred':-2}.get(n,-4.5)/20))
        save(np.tanh(m*1.05),['-ar','44100',D+f'demo{s}.wav'])
        q=o; print(s,{k:round(len(v)/SR,2) for k,v in q.items() if k in('step1','double','win')})
