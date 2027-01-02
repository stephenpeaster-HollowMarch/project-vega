# nyx_cut.py NAME: cuts her stand-in out of the green, all cores at once -> stride3/NAME/doll.json + c_*.png
import json,sys,numpy as np
from PIL import Image
from concurrent.futures import ProcessPoolExecutor
D='/tmp/claude-0/s/083671405296/scratchpad/stride3/'+sys.argv[1]+'/'
def cut(a):
    f,m=a; p=np.asarray(Image.open(D+f).convert('RGB')).astype(np.float32); g=p[...,1]-np.maximum(p[...,0],p[...,2]); al=1-np.clip(g/np.median(g[:30,:30]),0,1); al=np.where(al<.08,0,al); ref=np.median(p[:30,:30].reshape(-1,3),0)
    c=(p-(1-al)[...,None]*ref)/np.maximum(al,.05)[...,None]; c[...,1]=np.minimum(c[...,1],np.maximum(c[...,0],c[...,2])); y=c.mean(2,keepdims=True); c=np.clip((y+(c-y)*1.35)*1.32,0,255); i=Image.fromarray(np.dstack([c,al*255]).clip(0,255).astype('uint8'),'RGBA'); b=i.getbbox(); i.crop(b).save(D+'c_'+f,compress_level=1)
    fx,fy=m['floor']; return {'file':D+'c_'+f,'w':b[2]-b[0],'h':b[3]-b[1],'x':b[0]-fx,'y':b[1]-fy,'tip':[m['tip'][0]-fx,fy-m['tip'][1]],'up':fy-m['head'][1],'glass':m['glass']}
if __name__=='__main__':
    st=json.load(open(D+'stand.json')); ru=json.load(open(D+'run.json')); ba=json.load(open(D+'back.json')) if __import__('os').path.exists(D+'back.json') else []; jobs=[('stand_%02d.png'%k,m) for k,m in enumerate(st)]+[('run_%d_%02d.png'%(m['glass'],k%16),m) for k,m in enumerate(ru)]+[('back_%d_%02d.png'%(m['glass'],k%16),m) for k,m in enumerate(ba)]
    with ProcessPoolExecutor(4) as e: r=list(e.map(cut,jobs))
    mi=json.load(open(D+'mid.json')) if __import__('os').path.exists(D+'mid.json') else []
    with ProcessPoolExecutor(4) as e: mids=[dict(c,kind=q[1],n=q[2],k=q[3]) for c,q in zip(e.map(cut,[(q[0],q[4]) for q in mi]),mi)]
    tall=sum(x['up'] for x in r[:len(st)])/len(st)/.945; json.dump({'tall':tall,'stand':r[:len(st)],'run':r[len(st):len(st)+len(ru)],'back':r[len(st)+len(ru):],'mid':mids},open(D+'doll.json','w')); print('tall',round(tall),len(r))
