"""Read unencrypted Godot 4.7 PCK entries without unpacking files."""
from pathlib import Path
import struct


def entries_of(path):
    blob = Path(path).read_bytes()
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
        entries[name] = blob[start:start+length]
        pos = end+36
    return entries
