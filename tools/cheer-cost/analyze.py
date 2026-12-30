"""Summarize matched phone-viewport readbacks, preserving launch boundaries."""
import json
from pathlib import Path
from statistics import median, quantiles
import sys

for path in sys.argv[1:]:
    lines = Path(path).read_text().splitlines()
    assert lines[-1] == 'CPU DONE' and not any('ERROR' in line for line in lines)
    assert any('instances 256' in line for line in lines)
    rows = [json.loads(line.removeprefix('CPU pair ')) for line in lines
            if line.startswith('CPU pair ')]
    assert [r[0] for r in rows] == list(range(64))
    print(path)
    for i, label in enumerate(('run', 'cheer'), 1):
        values = [r[i]/1000 for r in rows]
        assert min(values) > 0
        print(f'{label} median {median(values):.2f} p95 {quantiles(values, n=20, method="inclusive")[-1]:.2f}')
    diff = [(c-r)/1000 for _, r, c in rows]
    delta = median(diff)
    mad = median(abs(d-delta) for d in diff)
    print(f'paired delta {delta:+.2f} MAD {mad:.2f} run-first {median(diff[::2]):+.2f} cheer-first {median(diff[1::2]):+.2f}')
