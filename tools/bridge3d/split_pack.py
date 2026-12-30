"""Cut the exported game into pieces that stay the same from update to update.

split_pack.py <folder with index.pck and index.wasm> <web folder>
Pieces begin where a file of the game begins and are named by their content. A
phone keeps them, and after an update it only loads the ones that changed. The
engine ships compressed. Writes pieces.json for artifact_page.py."""
import sys,struct,hashlib,gzip,json,base64,pathlib,re
src,out=map(pathlib.Path,sys.argv[1:3])
b=(src/'index.pck').read_bytes()
assert b[:4]==b'GDPC'
version=struct.unpack('<I',b[4:8])[0]; assert version==4,'the pack has a new format: %d'%version
base,table=struct.unpack('<QQ',b[24:40])
at=table; many=struct.unpack('<I',b[at:at+4])[0]; at+=4; files=[]
for _ in range(many):
    n=struct.unpack('<I',b[at:at+4])[0]; path=b[at+4:at+4+n].rstrip(b'\0').decode(); at+=4+n
    start,size=struct.unpack('<QQ',b[at:at+16]); at+=36; files.append((start+base,size,path))
files.sort(); assert files[0][0]>=base and files[-1][0]+files[-1][1]<=table
LEAST,MOST=2_500_000,13_000_000
def marker(path): return int(hashlib.md5(re.sub(r'-[0-9a-f]{32}','',path).encode()).hexdigest()[:6],16)%9==0
cuts=[base]
for start,size,path in files[1:]:
    long=start-cuts[-1]
    # A border depends on the file that stands there, so new files elsewhere never move it.
    if long>=LEAST and marker(path) or long and start+size-cuts[-1]>MOST: cuts.append(start)
cuts+=[table,len(b)]
name=lambda kind,data: kind+hashlib.sha256(data).hexdigest()[:12]+'.bin'
parts=[]
for a,z in zip(cuts,cuts[1:]):
    data=b[a:z]; n=name('p_',data); (out/n).write_bytes(data); parts.append([n,z-a])
assert b[:base]+b''.join((out/n).read_bytes() for n,_ in parts)==b
wasm=(src/'index.wasm').read_bytes(); packed=gzip.compress(wasm,9,mtime=0); n=name('e_',packed); (out/n).write_bytes(packed)
films={}
for f in sorted(out.glob('film_*.mp4')): films[f.name]=[hashlib.sha256(f.read_bytes()).hexdigest()[:12],f.stat().st_size]
json.dump({'head':base64.b64encode(b[:base]).decode(),'parts':parts,'size':len(b),'engine':[n,len(packed)],'films':films},open(out/'pieces.json','w'))
print(len(parts),'pieces, the largest',max(s for _,s in parts),'game',len(b),'engine',len(wasm),'->',len(packed))
