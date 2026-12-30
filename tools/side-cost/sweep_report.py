"""Median paired readback deltas in milliseconds, grouped by launch."""
import json
from pathlib import Path
from statistics import median
import sys

for name in sys.argv[1:]:
    lines = Path(name).read_text().splitlines()
    rows = [json.loads(line.removeprefix('CPU sweep ')) for line in lines if line.startswith('CPU sweep ')]
    by_key = {(stage, rep, mode): (us, digest, t) for stage, rep, mode, us, digest, t in rows}
    if len(rows) != 168 or len(by_key) != 168 or 'CPU DONE' not in lines:
        sys.exit(f'Incomplete sweep in {name}')
    deltas = []
    for stage in range(6):
        for mode in range(7):
            if len({by_key[stage, rep, mode][1] for rep in range(4)}) != 1:
                sys.exit(f'Unstable frame in {name}, stage {stage} mode {mode}')
        for rep in range(4):
            group = [by_key[stage, rep, mode] for mode in range(7)]
            if group[5][1] != group[6][1] or group[5][1] == group[0][1]:
                sys.exit(f'Invalid stock/guard in {name} at {stage} {rep}')
            blank, opaque, blend, single, small, full, guarded = [row[0] for row in group]
            deltas.append([opaque-blank, blend-opaque, single-blend, small-blank,
                           full-blank, full-single, guarded-blank, full-guarded])
    print(name, 'opaque, blending, first read, small, full, remaining work, guarded, saved')
    print(*(round(median(col)/1000, 2) for col in zip(*deltas)))
