import json,subprocess,numpy as np,sys
D='/home/user/project-vega/assets/audio/'; SR=24000; cache={}
def load(n):
    if n not in cache:
        r=subprocess.run(['ffmpeg','-v','error','-i',D+n+'.ogg','-ac','1','-ar',str(SR),'-f','s16le','-'],capture_output=True).stdout; cache[n]=np.frombuffer(r,np.int16)/32768.
    return cache[n]
def aw(x):
    X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/SR)+1e-3; A=(12194**2*f**4)/((f**2+20.6**2)*np.sqrt((f**2+107.7**2)*(f**2+737.9**2))*(f**2+12194**2)); return np.fft.irfft(X*A*1.259,len(x))
J=json.load(open('/tmp/claude-0/s/083671405296/scratchpad/mix.json')); G=json.loads(sys.argv[1]) if len(sys.argv)>1 else {}; MG=G.get('_music',0)
db=lambda v:20*np.log10(v+1e-6)
for r,name in (('0','wave 1 Vega'),('1','wave 1 Nyx'),('2','wave 2 full squad')):
    T=75*SR; sfx=np.zeros(T+SR*6); per={}
    for t,n,v,p in J[r]['plays']:
        x=load(n); p=max(p,.2); y=np.interp(np.arange(0,len(x)-1,p),np.arange(len(x)),x)*10**((v+G.get(n,0))/20); i=int(t*SR); 
        if i<0 or i>=T: continue
        sfx[i:i+len(y)]+=y[:len(sfx)-i]; per.setdefault(n,np.zeros(T+SR*6))[i:i+len(y)]+=y[:T+SR*6-i]
    m=load('m_battle'); m=np.resize(m,T); L=np.array([l[0] for l in J[r]['music']]); g=10**((np.repeat(L,SR//10)[:T]+MG)/20); m=m[:len(g)]*g; a,b=aw(sfx[:len(g)]),aw(m); k=SR//2; s=np.array([np.sqrt((a[i:i+k]**2).mean()) for i in range(0,len(a)-k,k)]); q=np.array([np.sqrt((b[i:i+k]**2).mean()) for i in range(0,len(b)-k,k)]); d=db(s)-db(q); print(f'{name}: music {np.median(db(q)):.1f} dB, effects {np.median(db(s)):.1f}, effects over music median {np.median(d):+.1f}, loudest tenth {np.percentile(d,90):+.1f}, by quarter',[round(float(np.median(x)),1) for x in np.array_split(d,4)], 'peak',round(float(abs(sfx[:len(m)]+m).max()),2))
    print('   ',', '.join(f'{n} {db(np.sqrt((aw(x[:T])**2).mean())):.0f}' for n,x in sorted(per.items(),key=lambda z:-np.sqrt((aw(z[1][:T])**2).mean()))[:9]))
# record.gd plays three runs and writes down every sound, its volume and pitch,
# and the music level. A copy of sound.gd needs a line in play() that appends
# to `heardlog`. mix.py then renders the whole mix and compares both sides,
# weighted the way ears hear. Its argument tries out changes in decibels.
