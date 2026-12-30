"""Read-only transfer estimate for the retained build. No output game files."""
import gzip
from pathlib import Path
import struct
import subprocess
import sys


def directory(blob):
    magic, version, _, _, _, flags, base, offset = struct.unpack_from('<4s5I2Q', blob)
    assert (magic,version,flags) == (b'GDPC',4,2)
    n, = struct.unpack_from('<I',blob,offset)
    pos = offset + 4
    entries = {}
    for _ in range(n):
        size, = struct.unpack_from('<I',blob,pos)
        end = pos + 4 + size
        name = blob[pos+4:end].rstrip(b'\0').decode()
        where,length = struct.unpack_from('<QQ',blob,end)
        start = base+where
        assert name not in entries and start+length<=offset
        entries[name] = (blob[pos:end],blob[end+8:end+36],blob[start:start+length])
        pos = end+36
    return blob[:base],entries


def repack(header,entries):
    body = bytearray(header)
    index = bytearray(struct.pack('<I',len(entries)))
    for prefix,metadata,data in entries.values():
        index.extend(prefix+struct.pack('<Q',len(body)-len(header))+metadata)
        body.extend(data)
        body.extend(bytes(-len(body)%16))
    struct.pack_into('<Q',body,32,len(body))
    body.extend(index)
    assert directory(body)[1]==entries
    return body


path = Path(sys.argv[1])
head,initial = directory((path/'index.pck').read_bytes())
chunks = sorted(path.glob('index.w2.*.dat'),key=lambda p:int(p.name.split('.')[2]))
wire = b''.join(p.read_bytes() for p in chunks)
later_head,later = directory(gzip.decompress(wire))
assert not initial.keys() & later.keys()
original = (path/'index.pck.gz').stat().st_size
assert gzip.decompress((path/'index.pck.gz').read_bytes())==repack(head,initial)
for name,(_,_,data) in initial.items():
    if any(token in name for token in ('train_', 'h_train.', 'allies_cheer.')):
        print(name,len(data))
for group in [('train_loco','train_wagon'),('train_loco','train_wagon','h_train')]:
    moved = {k:v for k,v in initial.items() if k.startswith('.godot/imported/')
             and Path(k).name.startswith(group)}
    assert len(moved)==(4 if len(group)==2 else 5)
    keep = {k:v for k,v in initial.items() if k not in moved}
    assert keep | moved == initial
    raw = repack(head,keep)
    early = len(subprocess.run(['gzip','-6nc'],input=raw,stdout=subprocess.PIPE,check=True).stdout)
    add = len(gzip.compress(repack(later_head,later | moved),compresslevel=6,mtime=0))-len(wire)
    print(group, 'initial bytes',early,'saved',original-early,'wave 3 added',add)
