"""Report sampled process memory separately from rendering counters."""
from pathlib import Path
import json
import sys

for path in sys.argv[1:]:
    lines = Path(path).read_text().splitlines()
    assert 'CPU DONE' in lines and not any('FAIL' in x or 'ERROR' in x for x in lines)

    def get(name):
        prefix = f'CPU {name} '
        row, = [line.removeprefix(prefix) for line in lines if line.startswith(prefix)]
        return json.loads(row)

    wave, initial, peak, last, lights, effects = get('boss')
    n, start, high, end = get('rss')
    assert wave in (1, 2) and n >= 100 and high >= max(start, end)
    assert lights and effects and peak[0] > 0
    print(path, 'wave', wave+1, 'lights', lights, 'effect instances', effects)
    print('RSS MiB initial, sampled peak, final, increase',
          [round(k/1024, 2) for k in (start, high, end, high-start)])
    for i, label in enumerate(('textures', 'buffers')):
        print(label, 'MiB before bridge, sampled peak, final',
              [round(row[i]/1048576, 2) for row in (initial, peak, last)])
