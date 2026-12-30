"""Verify the change of dependencies and compare completed campaign traces."""
import gzip
from pathlib import Path
import struct
import sys

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'music-ready'))
from boundary_report import measure


def entries(blob):
    magic,version,_,_,_,flags,base,pos=struct.unpack_from('<4s5I2Q',blob)
    assert (magic,version,flags)==(b'GDPC',4,2)
    count,=struct.unpack_from('<I',blob,pos)
    pos+=4
    files={}
    for _ in range(count):
        size,=struct.unpack_from('<I',blob,pos)
        end=pos+4+size
        name=blob[pos+4:end].rstrip(b'\0').decode()
        offset,length=struct.unpack_from('<QQ',blob,end)
        assert name not in files
        files[name]=blob[base+offset:base+offset+length]
        pos=end+36
    return files


def inspect(root):
    root=root/'retained'
    opening=entries((root/'index.pck').read_bytes())
    assert not any(name.startswith('build/') for name in opening)
    assert 'stage/queen_cache.res' not in opening
    sizes=[(root/'index.pck.gz').stat().st_size]
    packs=[opening]
    for wave in [1,2]:
        chunks=sorted(root.glob(f'index.w{wave}.*.dat'),key=lambda p:int(p.name.split('.')[2]))
        wire=b''.join(p.read_bytes() for p in chunks)
        sizes.append(len(wire))
        packs.append(entries(gzip.decompress(wire)))
    print('wire bytes',sizes,sum(sizes))
    return packs


old,new,baseline,trial=map(Path,sys.argv[1:])
a,b=inspect(old),inspect(new)
assert a[2]==b[2]
scene,=[key for key in a[1] if key.startswith('.godot/imported/queen.glb-')]
print("raw Queen scene and baked resource bytes",len(a[1][scene]),len(b[1]["stage/queen_cache.res"]))
assert a[1].keys()-b[1].keys()=={scene}
assert b[1].keys()-a[1].keys()=={'stage/queen_cache.res'}
assert all(a[1][key]==b[1][key] for key in a[1] if key!=scene)
assert a[0].keys()-b[0].keys()=={'stage/queen.glb.import'}
assert not b[0].keys()-a[0].keys()
assert {key for key in b[0] if b[0][key]!=a[0][key]}=={'stage/queen.gdc'}
assert measure(baseline,'retained')==measure(trial,'retained')
print('Matched route and audio sequence')
