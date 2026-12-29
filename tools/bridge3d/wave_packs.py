"""Offline pilot for Godot 4.7 Web packs. Writes to a fresh directory only."""
import argparse
from pathlib import Path
import re
import struct

U32 = struct.Struct("<I")
ENTRY = struct.Struct("<QQ16sI")


def group(name):
    if name == "stage/queen_baked.res":
        return "wave2"
    match = re.match(r"(?:stage/|\.godot/imported/)(queen|thresher)(?:\.glb|_.*\.(?:jpg|png))", name)
    if not match:
        return "core"
    return "wave3" if match[1] == "thresher" else "wave2"


def read(raw):
    magic, version, major, minor, _, flags, base, start = struct.unpack_from("<4s5IQQ", raw)
    if (magic, version, major, minor, flags, base) != (b"GDPC", 4, 4, 7, 2, 112):
        raise ValueError("Expected standalone unencrypted Godot 4.7 PCK v4")
    count, = U32.unpack_from(raw, start)
    pos = start + 4
    files = {}
    for _ in range(count):
        length, = U32.unpack_from(raw, pos)
        pos += 4
        name = raw[pos:pos+length]
        pos += length
        offset, size, digest, flags = ENTRY.unpack_from(raw, pos)
        pos += ENTRY.size
        if name in files or flags or base+offset+size > start:
            raise ValueError("Unsupported pack entry")
        files[name] = (digest, raw[base+offset:base+offset+size])
    return files


def split(source, dest):
    raw = source.read_bytes()
    files = read(raw)
    dest.mkdir()
    verified = {}
    for part in ("core", "wave2", "wave3"):
        payload = bytearray(raw[:112])
        index = bytearray()
        count = 0
        for name, (digest, data) in files.items():
            if group(name.rstrip(b"\0").decode()) != part:
                continue
            count += 1
            index.extend(U32.pack(len(name)) + name)
            index.extend(ENTRY.pack(len(payload)-112, len(data), digest, 0))
            payload.extend(data)
            payload.extend(bytes(-len(payload) % 16))
        if not count:
            raise ValueError(f"No files for {part}")
        struct.pack_into("<Q", payload, 32, len(payload))
        path = dest / (part + ".pck")
        path.write_bytes(payload + U32.pack(count) + index)
        verified.update(read(path.read_bytes()))
        print(part, count, path.stat().st_size)
    if verified != files:
        raise ValueError("Split contents differ from source")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("dest", type=Path)
    args = parser.parse_args()
    split(args.source, args.dest)
