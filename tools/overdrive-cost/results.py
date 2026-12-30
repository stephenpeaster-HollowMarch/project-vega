"""Validate phase order, resident texture deltas, submissions and draw counts."""
import json
import sys
from pathlib import Path
from statistics import median

rows = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
cycle = ['hidden', 'glass', 'charged', 'drain', 'strike', 'marks', 'clear']
labels = ['button_init', 'surge_init'] + cycle * 2
uploads = {
    0: [(1024, 1024)],
    1: [(1088, 1088)],
    2: [(1590, 2832), (530, 177), (232, 133)],
}
assert len(rows) == 4 * len(labels)
pages = [rows[i:i+len(labels)] for i in range(0, len(rows), len(labels))]
for hero, page in zip([0, 1, 1, 0], pages):
    for i, (who, label, delta, cpu, first, draws, counts, events) in enumerate(page):
        assert who == hero and label == labels[i] and first >= cpu >= 0
        assert [tuple(e[1:]) for e in events if e[0] == 'texImage2D'] == uploads.get(i, [])
        assert delta > 0 if i in uploads else delta == 0
        assert draws == [0, 0, *([0, 2, 3, 2, 5, 5, 2] * 2)][i]
        if label in ('strike', 'marks'):
            assert counts == ([3, 2, 4] if label == 'strike' else [2, 2, 8])
            sizes = [e[1] for e in events if e[0].startswith('draw')]
            assert sorted(sizes) == sorted(counts + [1, 1])
        elif i:
            assert counts == [0, 0, 0]
        if i >= 9:
            assert all(e[0] != 'linkProgram' for e in events)
print('phase, added MiB, median sync ms, median through draw ms, per-page draw ms, links')
for group in zip(*pages):
    assert len({r[2] for r in group}) == 1
    times = [r[4]/1000 for r in group]
    print(group[0][1], round(group[0][2]/2**20, 3),
          median(r[3] for r in group)/1000, round(median(times), 2), times,
          [sum(e[0]=='linkProgram' for e in r[-1]) for r in group])
