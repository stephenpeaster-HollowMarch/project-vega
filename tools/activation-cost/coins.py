"""Summarize paired command construction times, excluding image readback."""
import json
from pathlib import Path
from statistics import median
import sys

for path in sys.argv[1:]:
    lines = Path(path).read_text().splitlines()
    assert lines[-1] == 'CPU DONE' and not any('ERROR' in x for x in lines)
    rows = [json.loads(x.removeprefix('CPU coin ')) for x in lines if x.startswith('CPU coin ')]
    assert len(rows) == 128 and all(len(r) == 2 and min(r) >= 0 for r in rows)
    print(path)
    for group in [rows, rows[::2], rows[1::2]]:
        old, new = zip(*group)
        delta = [(a-b)/1000 for a,b in group]
        print(len(group), 'frames, median ms', median(old)/1000, median(new)/1000,
              'paired saving', round(median(delta), 3), 'faster', sum(x > 0 for x in delta))
