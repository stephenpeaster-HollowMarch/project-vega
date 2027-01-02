# The guide for her new standing picture (208): her approved stance stays as it is, only cannon, right arm and hands are laid in grey from the 3D doll, pointing straight up the road.
import numpy as np, sys
from PIL import Image, ImageDraw
sys.path.insert(0,'/home/user/project-vega/tools/art/film/stance'); from cut_mesh import cut
S='/tmp/claude-0/s/083671405296/scratchpad/shots/'; V='/home/user/project-vega/art/characters/vega/'; K=1024/700; BG=(104,110,122)
n=cut(V+'stance/neutral.jpg'); off=Image.new('L',n.size,0); d=ImageDraw.Draw(off)
d.polygon([(int(x*K),int(y*K)) for x,y in ((384,100),(470,100),(470,290),(389,290),(387,258),(361,258),(361,170),(372,160),(384,150))],fill=255)
a=np.asarray(n).copy(); a[...,3]=np.where(np.asarray(off)>0,0,a[...,3]); n=Image.fromarray(a,'RGBA')
g=np.asarray(Image.open(S+'stand_grey.png').convert('RGB')).astype(float); ex=g[...,1]-np.maximum(g[...,0],g[...,2]); full=np.median(ex[:40,:40]); al=1-np.clip(ex/full,0,1); ref=np.median(g[:40,:40].reshape(-1,3),0); c=(g-(1-al)[...,None]*ref)/np.maximum(al,.05)[...,None]; c=c.mean(2,keepdims=True).repeat(3,2)
part=Image.new('L',(1024,1024),0); ImageDraw.Draw(part).polygon([(int(x*K),int(y*K)) for x,y in ((341,126),(406,126),(406,244),(422,262),(422,298),(396,298),(385,288),(371,290),(366,300),(330,300),(330,256),(360,253),(360,217),(341,213))],fill=255)
al=np.where(np.asarray(part)>0,al,0); doll=Image.fromarray(np.dstack([c,al*255]).clip(0,255).astype('uint8'),'RGBA')
s=1.216; w=int(1024*s); doll=doll.resize((w,w),Image.LANCZOS); x=int((343-333*s)*K); y=int((108-17-163*s)*K) # her drawn shoulders are higher than the doll's: the stock stands on top of them, not before the shoulder blade (a stranger, January 2)
o=Image.new('RGB',(1024,1024),BG); lay=Image.new('RGBA',(1024,1024),(0,0,0,0)); lay.paste(doll,(x,y),doll); o.paste(lay,(0,0),lay); o.paste(n,(0,0),n)
front=lay.copy(); m=np.asarray(front).copy(); yy,xx=np.mgrid[:1024,:1024]; m[...,3]=np.where((xx>372*K)|(yy>160*K)&(xx>361*K),m[...,3],0); front=Image.fromarray(m,'RGBA'); o.paste(front,(0,0),front)
o=o.crop((220,20,1004,804+0)).resize((1024,1024),Image.LANCZOS) if False else o; o.save(V+'run3/guide/stand-downrange-c.jpg',quality=95); z=o.crop((430,60,700,460)).resize((675,1000),Image.LANCZOS); q=Image.new('RGB',(1690,1000)); q.paste(o.resize((1000,1000)),(0,0)); q.paste(z,(1010,0)); q.save(S+'ab.jpg',quality=92)
