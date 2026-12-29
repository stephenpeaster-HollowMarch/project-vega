"""Report the first two draws separately from the rest of each rise."""
import json
from pathlib import Path
from statistics import median
import sys


def report(path):
    lines = Path(path).read_text().splitlines()
    if lines.count("CPU DONE") != 1 or any("ERROR" in s or "FAIL" in s for s in lines):
        raise ValueError("Incomplete run")
    frames = []
    for line in lines:
        if not line.startswith("CPU RISE "):
            continue
        times, calls = line[9:].split(" ", 1)
        attempt, idx, overhead, sync, wait, draw = json.loads(times)
        if (attempt, idx) != divmod(len(frames), 8):
            raise ValueError("Unexpected frame sequence")
        gl = json.loads(calls)
        links = sum(v[0] for k,v in gl.items() if k.startswith("link:"))
        if links:
            print("links", {k:v[0] for k,v in gl.items() if k.startswith("link:")})
        frames.append([sync, wait, draw, sync+wait+draw, links, sum(v[1] for v in gl.values())])
    if len(frames) != 16:
        raise ValueError("Missing frames")
    print(path, "sync, wait for pre-draw, draw, sum, links, tracked GL ms")
    for offset, name in ((0, "cold"), (8, "repeat")):
        rows = frames[offset:offset+8]
        for label, data in zip(("1", "2", "median 3-8"), [*rows[:2], map(median, zip(*rows[2:]))]):
            print(name, label, *(round(x, 1) for x in data))


for log in sys.argv[1:]:
    report(log)
