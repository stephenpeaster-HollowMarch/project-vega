"""Compare ABBA trials only after verifying the same battle on each frame."""
from pathlib import Path
from statistics import median
import json
import sys

def read(filename, aspect):
    lines = Path(filename).read_text().splitlines()
    if lines.count("CPU DONE") != 1 or any("ERROR" in s or "FAIL" in s for s in lines):
        raise ValueError(f"{filename}: failed or incomplete run")
    trace, = [json.loads(s[10:]) for s in lines if s.startswith("CPU trace ")]
    width, height, spare, msaa, rows = trace
    if height*9 != aspect*width or spare != (aspect-16)*30 or msaa != 2:
        raise ValueError(f"{filename}: unexpected viewport, spare height or MSAA")
    if [r[0] for r in rows] != list(range(25,49)):
        raise ValueError(f"{filename}: incomplete frame sequence")
    for i, elapsed, ticks, draw, hp, alive, enemies, shown, shots in rows:
        if min(elapsed, hp, alive, shots) <= 0 or enemies < alive or shown != 24:
            raise ValueError(f"{filename}: invalid battle at frame {i}")
    print(f"{filename} {width}x{height} median ms",
          *(f"{label}={median(r[col] for r in rows)/1000:.2f}"
            for col,label in enumerate(["interval","ticks","draw"],1)))
    return width, rows

if len(sys.argv) != 5:
    raise SystemExit("Expected logs in 16, 19, 19, 16 order")
trials = [read(path, aspect) for path,aspect in zip(sys.argv[1:], (16,19,19,16))]
width, baseline = trials[0]
for w, rows in trials[1:]:
    if w != width:
        raise ValueError("Mixed canvas widths")
    for a,b in zip(baseline, rows):
        if a[4:] != b[4:]:
            raise ValueError(f"Different workload at frame {a[0]}: {a[4:]} vs {b[4:]}")
print(f"Matched {len(baseline)} frames per run, {baseline[0][5]} to {baseline[-1][5]} enemies")
for i,j in [(0,1),(3,2)]:
    pairs = list(zip(trials[i][1], trials[j][1]))
    print(f"Pair {i+1}/{j+1}: median tall minus standard "
          f"{median(b[1]-a[1] for a,b in pairs)/1000:+.2f} ms, "
          f"{median(b[1]/a[1]-1 for a,b in pairs):+.1%}, "
          f"taller slower on {sum(b[1]>a[1] for a,b in pairs)}/{len(pairs)} frames")
