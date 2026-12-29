"""Compare two disposable stages and their browser logs. Baseline first."""
import json
from pathlib import Path
from statistics import median
import sys

def textures(stage):
    result = {}
    pack = (stage / "build/web/index.pck").read_bytes()
    for file in (stage / ".godot/imported").glob("*.ctex"):
        data = file.read_bytes()
        if data in pack:
            result[file.name] = data
    return result

def run(path):
    lines = Path(path).read_text().splitlines()
    if lines.count("CPU DONE") != 1 or any("ERROR" in s or "FAIL" in s for s in lines):
        raise ValueError(f"Failed or incomplete browser log {path}")
    frames, = [json.loads(s[11:]) for s in lines if s.startswith("CPU frames ")]
    loads, = [json.loads(s[10:]) for s in lines if s.startswith("CPU loads ")]
    if len(set(frames)) != 6:
        raise ValueError("Expected six different frames")
    return frames, loads["dreadnought_parts.glb"] / 1000

if len(sys.argv) < 5 or len(sys.argv) % 2 != 1:
    raise SystemExit("verify.py BASE_STAGE TEST_STAGE BASE_LOG TEST_LOG [BASE_LOG TEST_LOG ...]")
base, test = map(textures, map(Path, sys.argv[1:3]))
missing = base.keys() - test.keys()
if len(missing)!=2 or not all(any(n.startswith("dreadnought_parts_"+p+"_") for n in missing) for p in ("NormalGL","ORM")):
    raise ValueError(f"Unexpected removed textures: {missing}")
if not test or any(data != base.get(name) for name,data in test.items()):
    raise ValueError("Texture changed or added")
print(len(test), "identical imported textures,", sum(len(base[n]) for n in missing), "bytes removed")
samples = [run(path) for path in sys.argv[3:]]
if any(frames!=samples[0][0] for frames,_ in samples):
    raise ValueError("Rendered boss changed")
for label, rows in zip(("baseline","candidate"),(samples[::2],samples[1::2])):
    times = [t for _,t in rows]
    print(label, times, "median ms", median(times))
