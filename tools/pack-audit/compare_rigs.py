"""Check stock and film-only Web probe logs, in alternating pair order."""
import json
from pathlib import Path
import sys

from audit import entries


def verify_packs(stock_path, lean_path):
    stock, lean = (Path(p).read_bytes() for p in (stock_path, lean_path))
    if len(lean) >= len(stock):
        raise ValueError("Expected a smaller film-only pack")

    def payload(pack):
        return {name: memoryview(pack)[pos:pos+size]
                for name, pos, size, _ in entries(pack)
                if name.endswith((".ctex", ".ogv", ".oggvorbisstr", ".gdshader", ".json"))}

    a, b = payload(stock), payload(lean)
    if not any(n.endswith(".ctex") for n in a) or a != b:
        raise ValueError("Media, shader or data payload differs")
    print(len(stock) - len(lean), "bytes saved,", len(a), "matching payloads")


def read(path):
    lines = Path(path).read_text().splitlines()
    if lines.count("CPU DONE") != 1 or any("ERROR" in s or "CPU FAIL" in s for s in lines):
        raise ValueError(f"Incomplete run: {path}")
    def field(name):
        prefix = f"CPU {name} "
        value, = [s[len(prefix):] for s in lines if s.startswith(prefix)]
        return json.loads(value)
    lean, load, build = field("setup")
    poses, frames = field("poses"), field("frames")
    first = field("first")
    if len(poses) != 160 or len(set(frames)) != 8 or len(frames) != 8:
        raise ValueError(f"Missing motion or frames: {path}")
    if not (load > 0 and build > 0 and first >= load + build):
        raise ValueError(f"Invalid timers: {path}")
    return lean, poses, frames, (load, build, first)


def compare(paths):
    if len(paths) != 4:
        raise ValueError("Supply four logs in ABBA order")
    runs = [read(p) for p in paths]
    modes = [r[0] for r in runs]
    if modes not in ([True, False, False, True], [False, True, True, False]):
        raise ValueError("Expected two opposite-order pairs")
    print("milliseconds: bridge load, setup, first draw")
    for path, (_, poses, frames, times) in zip(paths, runs):
        print(path, *(round(t/1000, 1) for t in times))
        if poses != runs[0][1]:
            raise ValueError(f"Pose mismatch: {path}")
        if frames != runs[0][2]:
            raise ValueError(f"Frame mismatch: {path}")
    for i in (0, 2):
        stock, lean = sorted(runs[i:i+2], key=lambda r: r[0])
        print("lean minus stock", *(round((a-b)/1000, 1) for a, b in zip(lean[3], stock[3])))
    print("Matched 160 poses and eight frame hashes per launch")


if __name__ == "__main__":
    if len(sys.argv) != 7:
        raise SystemExit("compare_rigs.py STOCK.pck LEAN.pck A.log B.log B.log A.log")
    verify_packs(*sys.argv[1:3])
    compare(sys.argv[3:])
