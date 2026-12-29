"""Summarize serial browser runs, rejecting incomplete traces."""
import json
import sys
from pathlib import Path
from statistics import median

samples = {}
for name in sys.argv[1:]:
    lines = Path(name).read_text().splitlines()
    if lines.count("CPU DONE") != 1 or any("FAIL" in line or "ERROR" in line for line in lines):
        raise SystemExit(f"{name}: incomplete or failed run")
    pages = 0
    seen = set()
    for line in lines:
        if line.startswith("CPU sample "):
            path, *row = json.loads(line[11:])
            if path in seen or len(row) != 10:
                raise SystemExit(f"{name}: invalid sample")
            samples.setdefault(path, []).append(row)
            seen.add(path)
        if line.startswith("CPU pages "):
            pages = int(line[10:])
        if line.startswith("CPU trace "):
            pilot, pickup, vega, rows = json.loads(line[10:])
            if pickup <= 0:
                raise SystemExit(f"{name}: no pickup")
            def intervals(phase):
                return [row[1] / 1000 for row in rows if row[0] == phase]
            start = intervals("start")
            print(f"{name} pilot={pilot} warmed={pages} vega_scene={vega} pickup={pickup:.3f}s "
                  f"select_max={max(intervals('select')):.1f} press={start[0]:.1f} "
                  f"deploy={start[-1]:.1f} start_total={sum(start):.1f} "
                  f"unarmed_max={max(intervals('unarmed')):.1f} ms")
            seen.add("play")
    if seen != {"play"} and len(seen) != 6:
        raise SystemExit(f"{name}: expected six sheets or one playthrough")

if samples:
    print("Median ms except frames: sheet n load GL read decode submit worker frames copy create GL")
    for path, rows in samples.items():
        print(path, len(rows), *(round(median(col) / (1 if i == 6 else 1000), 1)
                                for i, col in enumerate(zip(*rows))))
