"""keep_imports.py <build folder> <folder of the live page>
Godot writes the same model a little differently at every import, so players
would load it again. Where source and settings are the same as in the live
version, the file that is live is used again.
keep_imports.py note <build folder> <web folder> writes down what a page was made from."""
import sys,pathlib,re,json,hashlib,struct,base64
def sources(build):
    out={}
    for note in pathlib.Path(build).rglob('*.import'):
        if '.godot' in note.parts or not note.with_suffix('').exists(): continue
        text=note.read_text(); h=hashlib.sha256(re.sub(r'(?m)^uid=.*$','',text).encode()+note.with_suffix('').read_bytes()).hexdigest()
        out[str(note.relative_to(build))]=[h,sorted(set(re.findall(r'res://(\.godot/imported/[^"]+)',text)))]
    return out
if sys.argv[1]=='note': json.dump(sources(sys.argv[2]),open(sys.argv[3]+'/sources.json','w')); sys.exit()
build,live=map(pathlib.Path,sys.argv[1:3])
j=json.loads((live/'pieces.json').read_text()); b=base64.b64decode(j['head'])+b''.join((live/n).read_bytes() for n,_ in j['parts'])
base,at=struct.unpack('<QQ',b[24:40]); many=struct.unpack('<I',b[at:at+4])[0]; at+=4; files={}
for _ in range(many):
    n=struct.unpack('<I',b[at:at+4])[0]; path=b[at+4:at+4+n].rstrip(b'\0').decode(); at+=4+n
    start,size=struct.unpack('<QQ',b[at:at+16]); at+=36; files[path]=b[start+base:start+base+size]
was=json.loads((live/'sources.json').read_text()); kept=0; changed=0
for name,(h,made) in sources(build).items():
    if was.get(name,[''])[0]!=h: changed+=1; continue
    for f in made:
        if f in files and (build/f).exists() and (build/f).read_bytes()!=files[f]: (build/f).write_bytes(files[f]); kept+=1
print('kept',kept,'files of the live version,',changed,'have a new source')
