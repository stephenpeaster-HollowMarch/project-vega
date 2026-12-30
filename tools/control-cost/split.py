"""Partition a disposable unencrypted Godot 4.7 Web export without recompressing assets."""
import json
import re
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
    if re.fullmatch(r'stage/sword_\w+\.ogv', name):
        return 1
    if re.fullmatch(r'assets/arcade/(nyx|vega)_(pant|rise|sulk)\.ogv', name):
        return 1
    if re.fullmatch(r'\.godot/imported/(nyx|vega)_hip\.png-\w+\.ctex', name):
        return 2
    return 0


source, dest = map(Path, sys.argv[1:])
assert not dest.exists()
original = (source/'index.pck').read_bytes()
header, entries = read(original)
parts = [{k:v for k,v in entries.items() if classify(k)==i} for i in range(3)]
assert [len(p) for p in parts[1:]] == [11, 2], list(parts[1])+list(parts[2])
assert {k:v for part in parts for k,v in part.items()} == entries
shutil.copytree(source, dest, ignore=shutil.ignore_patterns('index.pck*'))
later = [key for part in parts[1:] for key in part]
for i, files in enumerate([parts[0]] + [{key:entries[key]} for key in later]):
    name = 'index'+(str(i) if i else '')
    path = dest/(name+'.pck')
    path.write_bytes(write(header, files))
    zipped = path.with_suffix('.pck.gz')
    with zipped.open('wb') as stream:
        subprocess.run(['gzip','-6nc',path], stdout=stream, check=True)
    print(name, len(files), path.stat().st_size, zipped.stat().st_size)

page = dest/'index.html'
html = page.read_text()
size = '"index.pck":'+str(len(original))
assert html.count(size) == 1
html = html.replace(size, '"index.pck":'+str((dest/'index.pck').stat().st_size))
driver = 'window.packNames='+json.dumps(later)+';'+Path(__file__).with_name('split.js').read_text()
page.write_text(html.replace('</body>', '<script>'+driver+'</script></body>'))
