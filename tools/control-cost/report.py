"""Separate concurrent browser requests from elapsed navigation milestones."""
import json
import sys
from pathlib import Path
from statistics import mean

order = ('ready bridge-loaded bridge-enter fort supplies boss boss-rigs heroes yard '
         'bridge-ready menu-built sound-built arcade-built menu-open first-draw '
         'coin-ready coin-in pick-ready pressed deploy playing steer moved').split()
samples = []
for name in sys.argv[1:]:
    data = json.loads(Path(name).read_text())
    marks = data['marks']
    requests = data['resources']
    assets = {path: (end-start, wire, decoded) for path, start, end, wire, decoded in requests}
    assert len(assets) == len(requests)
    end = max(t for path, _, t, _, _ in requests if path in ['/index.pck', '/index.wasm'])
    times = {'download barrier': end}
    times.update({key: marks[key] for key in order})
    previous = 0
    costs = {}
    for key, value in times.items():
        assert value >= previous, (name, key, previous, value)
        costs[key] = value - previous
        previous = value
    samples.append((assets, costs))
    print(name, 'first-draw / coin-ready / playing / moved (ms)',
          *(round(marks[k]) for k in ('first-draw', 'coin-ready', 'playing', 'moved')))
print('request, mean elapsed ms, encoded and decoded bytes (concurrent)')
for path in sorted(samples[0][0], key=lambda p: -samples[0][0][p][1]):
    values = [a[path] for a, _ in samples]
    assert len({v[1:] for v in values}) == 1
    print(path, round(mean(v[0] for v in values)), *values[0][1:])
print('ranked intervals ending at marker, ms per run')
for key in sorted(samples[0][1], key=lambda k: -mean(c[k] for _, c in samples)):
    print(key, *(round(c[key], 1) for _, c in samples))
