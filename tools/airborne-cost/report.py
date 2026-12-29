"""Compare CPU draw submission only, excluding readback and rendering."""
import json
from pathlib import Path
from statistics import median
import sys

lines = Path(sys.argv[1]).read_text().splitlines()
if "CPU DONE" not in lines or any("ERROR" in s or "FAIL" in s for s in lines):
    raise SystemExit("Failed or incomplete run")
for count in (2,8):
    prefix = f"CPU samples {count} "
    data = json.loads(next(s[len(prefix):] for s in lines if s.startswith(prefix)))
    if len(data)!=4 or any(len(series)!=24 or min(series)<=0 for series in data):
        raise SystemExit("Invalid samples")
    print(count, 'lights')
    for name, series in zip(['control','candidate','control without dust','control without lighting'],data):
        deltas = [b-a for a,b in zip(data[0],series)]
        print(f'{name}: median {median(series):.0f} us, paired change {median(deltas):+.0f} us')
