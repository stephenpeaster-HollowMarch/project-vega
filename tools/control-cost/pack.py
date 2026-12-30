"""Account for the bytes inside this unencrypted Godot 4.7 Web PCK."""
import sys
from collections import Counter
from pathlib import Path
from struct import unpack

path = Path(sys.argv[1])
classes = Counter()
files = Counter()
with path.open('rb') as src:
    magic, version, major, minor, patch, flags, base, directory = unpack('<4s5I2Q', src.read(40))
    if (magic, version, flags) != (b'GDPC', 4, 2):
        sys.exit('Expected unencrypted Godot PCK v4 with relative offsets')
    src.seek(directory)
    count, = unpack('<I', src.read(4))
    for _ in range(count):
        length, = unpack('<I', src.read(4))
        name = src.read(length).rstrip(b'\0').decode()
        offset, size, tag = unpack('<QQ16xI', src.read(36))
        assert base + offset + size <= directory and name not in files
        files[name] = size
        classes[Path(name).suffix] += size
classes['directory, header and alignment'] = path.stat().st_size - sum(files.values())
assert len(files) == count and min(classes.values()) >= 0
for table in (classes, files):
    for key, size in table.most_common(15):
        print(size, key)
