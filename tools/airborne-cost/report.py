"""Pool paired lighting query timings from runs at the same CPU rate, excluding readback."""
import json
from pathlib import Path
from statistics import median
import sys

if not sys.argv[1:]:
    raise SystemExit("Supply one or more logs for a single CPU rate")
blocks = {count: [[], []] for count in (2, 8)}
for filename in sys.argv[1:]:
    lines = Path(filename).read_text().splitlines()
    if lines.count("CPU DONE") != 1 or any("ERROR" in s or "FAIL" in s for s in lines):
        raise SystemExit(f"{filename}: failed or incomplete run")
    for count, series in blocks.items():
        prefix = f"CPU samples {count} "
        rows = [s[len(prefix):] for s in lines if s.startswith(prefix)]
        if len(rows) != 1:
            raise SystemExit(f"{filename}: expected one block for {count} lights")
        data = json.loads(rows[0])
        if len(data) != 2 or any(len(row) != 24 or min(row) <= 0 for row in data):
            raise SystemExit(f"{filename}: invalid samples")
        for dest, row in zip(series, data):
            dest.extend(row)

for count, data in blocks.items():
    print(count, "lights,", len(data[0]), "paired samples")
    for name, series in zip(["control", "candidate"], data):
        deltas = [b-a for a,b in zip(data[0], series)]
        wins = sum(delta < 0 for delta in deltas)
        print(f"{name}: median {median(series)/16:.0f} us, paired change {median(deltas)/16:+.0f} us, faster in {wins}")
