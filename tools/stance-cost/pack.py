"""Count the two optional sheets and their metadata inside the test PCK."""
import gzip
from pathlib import Path
import struct
import sys

blob = Path(sys.argv[1]).read_bytes()
magic, version, _, _, _, flags, base, offset = struct.unpack_from('<4s5I2Q', blob)
assert (magic, version, flags) == (b'GDPC',4,2)
count, = struct.unpack_from('<I',blob,offset)
pos = offset + 4
entries = {}
for _ in range(count):
    size, = struct.unpack_from('<I',blob,pos)
    end = pos + 4 + size
    name = blob[pos+4:end].rstrip(b'\0').decode()
    where,length = struct.unpack_from('<QQ',blob,end)
    start = base+where
    assert name not in entries and start+length<=offset
    if Path(name).name.startswith(('vega_run.', 'vega_stance.')):
        entries[name] = blob[start:start+length]
    pos = end+36
for name,data in entries.items():
    print(name,len(data))
assert len(entries)==6
payload = b''.join(entries.values())
print('payload bytes, gzip estimate',len(payload),len(gzip.compress(payload,compresslevel=6,mtime=0)))
