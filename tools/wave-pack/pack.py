"""Partition a disposable unencrypted Godot 4.7 Web export without recompressing assets."""
import gzip
import json
import shutil
import struct
import subprocess
import sys
from pathlib import Path


def read(data):
    magic, version, _, _, _, flags, base, directory = struct.unpack_from('<4s5I2Q', data)
    assert (magic, version, flags) == (b'GDPC', 4, 2)
    count, = struct.unpack_from('<I', data, directory)
    position = directory + 4
    files = {}
    for _ in range(count):
        length, = struct.unpack_from('<I', data, position)
        end = position + 4 + length
        name = data[position+4:end].rstrip(b'\0').decode()
        offset, size = struct.unpack_from('<QQ', data, end)
        start = base + offset
        assert name not in files and start + size <= directory
        files[name] = (data[position:end], data[end+8:end+36], data[start:start+size])
        position = end + 36
    return data[:base], files


def write(header, files):
    out = bytearray(header)
    index = bytearray(struct.pack('<I', len(files)))
    for prefix, meta, content in files.values():
        index.extend(prefix + struct.pack('<Q', len(out)-len(header)) + meta)
        out.extend(content)
        out.extend(bytes(-len(out) % 16))
    struct.pack_into('<Q', out, 32, len(out))
    out.extend(index)
    assert read(bytes(out))[1] == files
    return out



def classify(name):
    if not name.startswith('.godot/imported/') or not name.endswith(('.ctex','.scn')):
        return 0
    key = Path(name).name
    if key.startswith(('queen.', 'queen_Color_', 'hive.', 'vega_hip.', 'nyx_hip.')):
        return 1
    if key.startswith(('thresher.', 'thresher_', 'yard.', 'drum_cap.', 'drum_skin.')):
        return 2
    return 0


source, dest = map(Path, sys.argv[1:])
assert not dest.exists()
original = (source/'index.pck').read_bytes()
header, entries = read(original)
parts = [{k:v for k,v in entries.items() if classify(k)==i} for i in range(3)]
assert [len(p) for p in parts[1:]] == [5,6], [list(p) for p in parts[1:]]
assert {k:v for part in parts for k,v in part.items()} == entries
shutil.copytree(source, dest, ignore=shutil.ignore_patterns('index.pck*'))
manifest = {}
for i, files in enumerate(parts):
    raw = write(header, files)
    if not i:
        path = dest/'index.pck'
        path.write_bytes(raw)
        with (dest/'index.pck.gz').open('wb') as out:
            subprocess.run(['gzip','-6nc',path], stdout=out, check=True)
        size=(dest/'index.pck.gz').stat().st_size
    else:
        wire = gzip.compress(raw,compresslevel=6,mtime=0)
        size = len(wire)
        chunks = []
        for n in range(0,size,262144):
            name = f'index.w{i}.{len(chunks)}.dat'
            (dest/name).write_bytes(wire[n:n+262144])
            chunks.append(name)
        manifest[i] = dict(size=size,raw=len(raw),chunks=chunks)
    print(i,len(files),len(raw),size)
page = dest/'index.html'
html = page.read_text()
size = '"index.pck":'+str(len(original))
assert html.count(size)==1
html = html.replace(size, '"index.pck":'+str((dest/'index.pck').stat().st_size))
driver = 'window.waveManifest='+json.dumps(manifest)+';'+Path(__file__).with_name('loader.js').read_text()
page.write_text(html.replace('</body>', '<script>'+driver+'</script></body>'))
