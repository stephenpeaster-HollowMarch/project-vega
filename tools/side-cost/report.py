"""Compare paired readbacks for isolated pickup layers and a shadow fetch guard."""
import json
from pathlib import Path
from statistics import median
import sys

for filename in sys.argv[1:]:
    lines = Path(filename).read_text().splitlines()
    rows = [json.loads(line[9:]) for line in lines if line.startswith("CPU side ")]
    by_key = {(step, mode): (x, goods, beams, us, digest)
              for step, mode, x, goods, beams, us, digest in rows}
    if len(rows) != 144 or len(by_key) != 144 or 'CPU DONE' not in lines:
        sys.exit(f'{filename} incomplete')
    samples = {x: [] for x in [90, 270, 450]}
    for step in range(24):
        group = [by_key[step, mode] for mode in range(6)]
        x = group[0][0]
        if any(row[:3] != (x, 20, 20) for row in group):
            sys.exit(f'Unexpected layout {step}: {group}')
        if group[4][-1] != group[5][-1]:
            sys.exit(f'Shadow candidate differs at {step}')
        if any(row[-1] == group[0][-1] for row in group[1:]):
            sys.exit(f'Invisible layer at {step}: {group}')
        blank, beam, body, shadow, full, guarded = [row[3] for row in group]
        samples[x].append([beam-blank, body-blank, shadow-blank, full-blank, full-guarded])
    print(filename, 'camera / beams / bodies / shadows / full / saved (ms)')
    for x, data in samples.items():
        print(x, *(round(median(values)/1000, 2) for values in zip(*data)))
