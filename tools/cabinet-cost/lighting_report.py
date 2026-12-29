"""Summarize paired readback timings from the --lighting export."""
import json
from pathlib import Path
from statistics import median
import sys

scenes = ['title', 'vega', 'nyx', 'dive', 'pull', 'scores']
for filename in sys.argv[1:]:
    lines = Path(filename).read_text().splitlines()
    records = [json.loads(s.removeprefix('CPU light ')) for s in lines if s.startswith('CPU light ')]
    order = (1, 0, 0, 1) if records and records[0][1] == 1 else (0, 1, 1, 0)
    expected = [[scene, i] for scene in scenes for i in order]
    if ('CPU DONE' not in lines or any('ERROR' in s or 'FAIL' in s for s in lines)
            or [r[:2] for r in records] != expected or any(len(r[2]) != 4 for r in records)):
        raise ValueError(f'{filename}: failed or incomplete comparison')
    print(filename, 'median ms through readback (baseline, candidate)')
    for scene in scenes:
        rows = [r for r in records if r[0] == scene]
        if len({r[3] for r in rows}) != 1:
            raise ValueError(f'{filename}: {scene} changed pixels')
        print(scene, [median(t for _, v, times, _ in rows if v == i for t in times)/1000
                      for i in (0, 1)])
