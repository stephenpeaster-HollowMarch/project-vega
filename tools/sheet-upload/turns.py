"""Check four fresh pages and compare paired first-use timings in milliseconds."""
import json
import sys
from pathlib import Path
from statistics import median

rows = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
quarters = [f'q{i}' for i in range(4)]
sizes = {'turns': (4096, 3840), 'vega_start': (1471, 977), 'nyx_start': (1477, 982),
         **dict.fromkeys(quarters, (2048, 1920))}
assert len(rows) == 4 * len(sizes)
pages = []
for offset in range(0, len(rows), len(sizes)):
    page = {}
    for key, w, h, memory, cold, warm, draw, (calls, elapsed, sync, error) in rows[offset:offset+len(sizes)]:
        assert key not in page and sizes[key] == (w, h)
        call, = calls
        assert not error and call[:3] == ['texImage2D', w, h]
        assert draw >= cold > 0 and elapsed >= 0 and sync >= 0 and memory >= w*h*4
        page[key] = (memory / 2**20, cold/1000, warm/1000, call[3], draw/1000, sync)
    assert list(page)[0] not in [list(p)[0] for p in pages]
    for label, reduce in [('largest', max), ('total', sum)]:
        page[label] = tuple(map(reduce, zip(*(page[key] for key in quarters))))
    # Separate mip tails change accounting slightly.
    assert abs(page['total'][0] - page['turns'][0]) < 0.001
    pages.append(page)

print('median MiB, cold, cached, submit, first draw, readback | cold per page')
for key in [*sizes, 'largest', 'total']:
    samples = [page[key] for page in pages]
    print(key, *[round(median(col), 3) for col in zip(*samples)],
          '|', *[round(row[1], 1) for row in samples])
