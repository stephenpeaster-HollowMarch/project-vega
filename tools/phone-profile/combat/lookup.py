"""Compare request order and pixels for the effects fixture with both probes."""
import json
from pathlib import Path
from sys import argv

def read(filename, inline):
    runs = [json.loads(line) for line in Path(filename).read_text().splitlines()]
    assert [r['mode'] for r in runs] == ['train', 'plain', 'early']
    train, plain, early = runs
    order = early['order']
    n = train['initial'] + len(train['late'])
    assert n == len(order) == early['restored'] == plain['restored']
    # This fixture uses each saved program exactly once.
    assert sorted(e['idx'] for e in order) == list(range(n))
    assert all(('ms' in e) == inline for e in order)
    assert [e['ahead'] for e in order] == sorted(e['ahead'] for e in order)
    assert [e['idx'] for e in order if e['miss']] == [m['idx'] for m in early['misses']]
    assert sum(e['sample'] == -1 for e in order) == train['initial']
    print('inline' if inline else 'deferred', 'post-run analysis ms', round(early['analysisMs'], 2))
    for i in range(-1, len(early['rows'])):
        part = [e for e in order if e['sample'] == i]
        missed = sum(e['miss'] for e in part)
        if i >= 0:
            r = early['rows'][i]
            assert missed == r['misses'] and len(part)-missed == r['hits']
        else:
            assert missed == early['initial']
        if part:
            print('startup' if i < 0 else r['effect'], 'requests', len(part),
                  'first index', part[0]['idx'], 'ahead submissions', part[0]['ahead'],
                  'misses', missed, 'inline ms', round(sum(e.get('ms',0) for e in part), 2))
    hashes = [tuple(s['hash'] for s in r['rows']) for r in runs]
    assert len(set(hashes)) == 1 and len(set(hashes[0])) == 12
    return hashes[0], [(e['sample'], e['idx']) for e in order]

assert read(argv[1], True) == read(argv[2], False)
