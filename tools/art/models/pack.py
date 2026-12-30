# Keeps shape, normals and colour of a model, drops the rest: pack.py in.glb out.glb side
import sys,io,json,struct
import numpy as np
sys.path.insert(0,'.')
from prev import load
from PIL import Image,ImageEnhance
import prev
src,out,side=sys.argv[1],sys.argv[2],int(sys.argv[3])
p,uv,t,tex=load(src)
# weld by place to get smooth normals across seams, keep hard edges out: angle weighted
key=np.round(p*4096).astype(int); _,inv=np.unique(key,axis=0,return_inverse=True); inv=inv.ravel()
n=np.zeros((inv.max()+1,3)); a,b,c=p[t[:,0]],p[t[:,1]],p[t[:,2]]; f=np.cross(b-a,c-a)
for k in range(3): np.add.at(n,inv[t[:,k]],f)
n=n[inv]; n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
im=tex.resize((side,side),Image.LANCZOS); im=ImageEnhance.Color(im).enhance(1.25); im=ImageEnhance.Contrast(im).enhance(1.12); q=io.BytesIO(); im.save(q,'JPEG',quality=90); q=q.getvalue()
blobs=[p.astype('<f4').tobytes(),n.astype('<f4').tobytes(),uv.astype('<f4').tobytes(),t.astype('<u4' if len(p)>65535 else '<u2').tobytes(),q]
views=[];body=b''
for i,x in enumerate(blobs):
    while len(body)%4: body+=b'\0'
    v={'buffer':0,'byteOffset':len(body),'byteLength':len(x)}
    if i<3: v['target']=34962
    if i==3: v['target']=34963
    views.append(v); body+=x
while len(body)%4: body+=b'\0'
j={'asset':{'version':'2.0'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'mesh':0}],'meshes':[{'primitives':[{'attributes':{'POSITION':0,'NORMAL':1,'TEXCOORD_0':2},'indices':3,'material':0}]}],
 'accessors':[{'bufferView':0,'componentType':5126,'count':len(p),'type':'VEC3','min':p.min(0).tolist(),'max':p.max(0).tolist()},{'bufferView':1,'componentType':5126,'count':len(p),'type':'VEC3'},{'bufferView':2,'componentType':5126,'count':len(p),'type':'VEC2'},{'bufferView':3,'componentType':5125 if len(p)>65535 else 5123,'count':t.size,'type':'SCALAR'}],
 'bufferViews':views,'buffers':[{'byteLength':len(body)}],'images':[{'bufferView':4,'mimeType':'image/jpeg'}],'textures':[{'source':0}],'materials':[{'pbrMetallicRoughness':{'baseColorTexture':{'index':0},'metallicFactor':0}}]}
j=json.dumps(j).encode(); j+=b' '*(-len(j)%4)
open(out,'wb').write(struct.pack('<III',0x46546C67,2,28+len(j)+len(body))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(body),0x004E4942)+body)
print(out,len(p),len(t),28+len(j)+len(body))
