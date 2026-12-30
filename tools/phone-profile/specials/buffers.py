"""Check byte identity, VAO use and submitted crowd counts."""
import json
from pathlib import Path
from statistics import median
import sys

report = json.loads(Path(sys.argv[1]).read_text())
rows = report['rows']
assert report['mode'] == 'buffers'
extra = {1,159,160,161,299,300,301,350,351,352,471}
assert [(r['hero'],r['frame']) for r in rows] == [
    (hero,f) for hero,last in enumerate((420,471))
    for f in range(-60,last+1) if f%6 == 0 or f in extra]
for r in rows:
    assert r['bytes']['34962'] == r['arrayBytes']
    assert r['slots'] >= r['live'] and r['allies'] == 24
    for group, expected in enumerate((r['slots'],r['allies'])):
        assert len(r['matched'][group]) == 1 and r['matched'][group][0] > 0, r
        assert set(r['counts'][group]) == {expected}, r
    assert r['matched'][0] != r['matched'][1]
    assert set(r["differentFields"]) <= {12,13,14,15}
    assert r['arrayBytes'] >= r['instanceBytes'] >= 50688
    r['uniform'] = r['bytes']['35345']
    r['otherArray'] = r['arrayBytes']-r['instanceBytes']
    r['tail'] = (1024-r['slots'])*48
    r['total'] = sum(r['bytes'].values())
for group in (0,1):
    print('buffer IDs', sorted({r['matched'][group][0] for r in rows}))
keys = 'live slots tail instanceBytes otherArray uniform total'.split()
print('hero phase samples', *keys)
for hero, stop in enumerate((300,351)):
    for phase,lo,hi in [('lead',-60,0),('special',0,stop),('after',stop,472)]:
        part=[r for r in rows if r['hero']==hero and lo<=r['frame']<hi]
        print(hero,phase,len(part),*(median(r[k] for r in part) for k in keys))
    for f in (0,160,stop):
        r=next(r for r in rows if r['hero']==hero and r['frame']==f)
        print(hero,'frame',f,*(r[k] for k in keys))
