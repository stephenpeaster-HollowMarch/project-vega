# software preview of a glb: textured z-buffer
import json,struct,sys,io
import numpy as np
from PIL import Image
def load(p):
    d=open(p,'rb').read(); L=struct.unpack('<I',d[12:16])[0]; j=json.loads(d[20:20+L]); b=d[28+L:]
    T={5120:'i1',5121:'u1',5122:'i2',5123:'u2',5125:'u4',5126:'f4'}; N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
    def acc(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; t=np.dtype(T[a['componentType']]); n=N[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); s=v.get('byteStride') or t.itemsize*n
        r=np.lib.stride_tricks.as_strided(np.frombuffer(b,t,offset=o,count=((a['count']-1)*s)//t.itemsize+n),(a['count'],n),(s,t.itemsize)).astype(float)
        if a.get('normalized'): r/=np.iinfo(t).max
        return r
    P=j['meshes'][0]['primitives'][0]; at=P['attributes']; m=j['materials'][0]['pbrMetallicRoughness']['baseColorTexture']['index']; v=j['bufferViews'][j['images'][j['textures'][m]['source']]['bufferView']]
    n=j['nodes'][0]; pos=acc(at['POSITION'])*np.array(n.get('scale',[1,1,1]))+np.array(n.get('translation',[0,0,0]))
    return pos,acc(at['TEXCOORD_0']),acc(P['indices']).astype(int).reshape(-1,3),Image.open(io.BytesIO(b[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']])).convert('RGB')
def draw(p,uv,t,tex,yaw,pitch,W=620,H=520):
    c,s=np.cos(yaw),np.sin(yaw); R=np.array([[c,0,s],[0,1,0],[-s,0,c]]); c,s=np.cos(pitch),np.sin(pitch); R=np.array([[1,0,0],[0,c,-s],[0,s,c]])@R
    q=p@R.T; k=.92*min(W/1.05,H/.75); X=q[:,0]*k+W/2; Y=H/2-q[:,1]*k; Z=q[:,2]; T=np.asarray(tex.resize((1024,1024)))/255.; im=np.ones((H,W,3))*.45; zb=np.full((H,W),-9.)
    for a,b,c in t:
        x0,x1=max(0,int(min(X[a],X[b],X[c]))),min(W-1,int(max(X[a],X[b],X[c]))+1); y0,y1=max(0,int(min(Y[a],Y[b],Y[c]))),min(H-1,int(max(Y[a],Y[b],Y[c]))+1)
        if x1<=x0 or y1<=y0: continue
        gx,gy=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1)); D=(Y[b]-Y[c])*(X[a]-X[c])+(X[c]-X[b])*(Y[a]-Y[c])
        if abs(D)<1e-6: continue
        u=((Y[b]-Y[c])*(gx-X[c])+(X[c]-X[b])*(gy-Y[c]))/D; v=((Y[c]-Y[a])*(gx-X[c])+(X[a]-X[c])*(gy-Y[c]))/D; w=1-u-v; z=u*Z[a]+v*Z[b]+w*Z[c]
        ok=(u>=-.01)&(v>=-.01)&(w>=-.01)&(z>zb[y0:y1+1,x0:x1+1])
        if not ok.any(): continue
        tu=(u*uv[a,0]+v*uv[b,0]+w*uv[c,0]); tv=(u*uv[a,1]+v*uv[b,1]+w*uv[c,1]); col=T[np.clip((tv*1023).astype(int),0,1023),np.clip((tu*1023).astype(int),0,1023)]
        im[y0:y1+1,x0:x1+1][ok]=col[ok]; zb[y0:y1+1,x0:x1+1][ok]=z[ok]
    return Image.fromarray((im*255).astype('uint8'))
if __name__=='__main__':
    n=sys.argv[1]; p,uv,t,tex=load(n+'.glb'); print(p.min(0),p.max(0)); o=Image.new('RGB',(1860,1040))
    for i,(y,q) in enumerate([(0,0),(np.pi/2,0),(-np.pi/2,0),(np.pi,0),(-np.pi/2+.45,.35),(np.pi/2-.45,.35)]): o.paste(draw(p,uv,t,tex,y,q),(i%3*620,i//3*520))
    o.save(sys.argv[2]); tex.save(n+'_tex.png')
