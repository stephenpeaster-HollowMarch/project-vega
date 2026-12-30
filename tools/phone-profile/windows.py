"""Rank shared read windows without assigning the full gap to file I/O."""
import json
from collections import defaultdict
from pathlib import Path
import sys
from pack import directory, read_runs


def windows(row, files, first, last):
    marks = {m['name']: m for m in row['marks']}
    assert marks['copy']['bytes'] == pack.stat().st_size
    start, end = marks[first], marks[last]
    events = [(start['ms'], '<setup>', start['uploads'])]
    events.extend(x for x in read_runs(row, files) if start['ms'] <= x[0] < end['ms'])
    events.append((end['ms'], '<end>', end['uploads']))
    out = defaultdict(lambda: [0., 0, 0., 0.])
    for (t, name, i), (stop, _, j) in zip(events, events[1:]):
        assert t <= stop and i <= j
        block = row['uploads'][i:j]
        total = out[name]
        total[0] += stop-t
        total[1] += len(block)
        total[2] += sum(u[6] for u in block)
        total[3] += sum(r[2] for r in row.get('readbacks',[]) if t <= r[1] < stop)
    if 'readbacks' in row:
        elapsed = sum(v[3] for v in out.values())
        calls = ('readPixels','getBufferSubData')
        expected = sum(end['calls'].get(k,[0,0])[1]-start['calls'].get(k,[0,0])[1] for k in calls)
        assert abs(elapsed-expected) < .01
    assert abs(sum(v[0] for v in out.values())-(end['ms']-start['ms'])) < .01
    assert sum(v[1] for v in out.values()) == end['uploads']-start['uploads']
    return out


trace, pack = map(Path, sys.argv[1:])
files = directory(pack)
rows = [json.loads(line) for line in trace.read_text().splitlines()]
assert [r['warm'] for r in rows] == [False, True]
columns = 4 if all('readbacks' in row for row in rows) else 3
for first,last in [('main','ready'),('ready','stage')]:
    cold, warm = [windows(row,files,first,last) for row in rows]
    assert cold.keys() == warm.keys()
    print(first,last,'| ms learning/replay | texture calls learning/replay | texture API ms learning/replay | readback ms learning/replay (if captured)')
    for suffix in ['.gdc','.ctex','.scn','.import']:
        print(suffix, [round(sum(v[0] for k,v in d.items() if k.endswith(suffix)),1) for d in (cold,warm)])
    for key in sorted(warm,key=lambda k: min(cold[k][0],warm[k][0]),reverse=True)[:12]:
        print(Path(key).name.split('.png-')[0], *(f'{a:.1f}/{b:.1f}' for a,b in zip(cold[key][:columns],warm[key][:columns])))

# Match the two atlas readbacks against the full mip chains that follow.
for row in rows:
    if 'readbacks' not in row:
        continue
    marks = {m['name']:m['ms'] for m in row['marks']}
    chains = []
    for op, t, dt, w, h, i in row['readbacks']:
        if op != 'readPixels' or not marks['ready'] <= t < marks['stage']:
            continue
        if (w,h) not in [(1536,256),(2304,2304)]:
            print("other stage readPixels",w,h,round(dt,1))
            continue
        levels = max(w,h).bit_length()
        chain = row['uploads'][i:i+levels]
        assert len(chain) == levels
        for level,u in enumerate(chain):
            assert u[1:4] == [max(1,w>>level), max(1,h>>level), True] and u[7] == level
        print('replay', row['warm'], w,h,'read ms',round(dt,1),
              'levels',levels,'upload API ms',round(sum(u[6] for u in chain),1))
        chains.append((w,h))
    assert chains == [(1536,256),(2304,2304)]
