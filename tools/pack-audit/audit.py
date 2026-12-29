"""Measure Godot 4.7 Web exports without extracting game content."""
from collections import Counter, defaultdict
import gzip
import struct
import sys
from pathlib import Path


def entries(pack):
    magic, version, _, _, _, flags, base, directory = struct.unpack_from("<4s5IQQ", pack)
    if (magic, version, flags) != (b"GDPC", 4, 2) or not 0 < base <= directory < len(pack):
        raise ValueError("Expected an unencrypted standalone Godot v4 pack")
    count, = struct.unpack_from("<I", pack, directory)
    pos = directory + 4
    for _ in range(count):
        length, = struct.unpack_from("<I", pack, pos)
        pos += 4
        name = pack[pos:pos+length].rstrip(b"\0").decode()
        pos += length
        offset, size, digest, flags = struct.unpack_from("<QQ16sI", pack, pos)
        pos += 36
        if flags or base + offset + size > directory:
            raise ValueError("Unexpected pack entry " + name)
        yield name, base + offset, size, digest


def report(folder):
    for file in ("index.wasm", "index.pck"):
        raw = (folder / file).read_bytes()
        compressed = gzip.compress(raw, compresslevel=9, mtime=0)
        if gzip.decompress(compressed) != raw:
            raise ValueError("Failed round trip")
        print(file, len(raw), "gzip", len(compressed), "saved", len(raw)-len(compressed))
    totals = Counter()
    seen = defaultdict(list)
    for name, start, size, digest in entries(raw):
        totals[Path(name).suffix] += size
        seen[size, digest].append((name, start))
    print("Payload bytes", totals.most_common())
    duplicate = 0
    for (size, _), files in seen.items():
        first, offset = files[0]
        for name, start in files[1:]:
            if raw[offset:offset+size] == raw[start:start+size]:
                duplicate += size
                if size > 1024:
                    print("Identical", size, first, name)
    print("Duplicate byte upper bound", duplicate)


if __name__ == "__main__":
    report(Path(sys.argv[1]))
