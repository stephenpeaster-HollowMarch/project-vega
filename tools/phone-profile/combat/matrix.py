"""Check matched effects trials, charging preflight to its actual sample."""
from collections import Counter
from pathlib import Path
import json
import sys

TYPE = 'getShaderParameter(0x8b4f)'
LINK = 'getProgramParameter(0x8b82)'
SCISSOR = 'getParameter(0xc11)'
EFFECTS = 'fire lightning score coins flood gates'.split()


def check(runs):
    training, *trials = runs
    names = [r['trial'] for r in runs]
    placement = names == ['train', 'link1', 'block1', 'block2', 'link2']
    assert placement or names == ['train', 'baseline', 'types', 'preflight', 'combined']
    assert training['mode'] == 'train' and training['initial'] == 158 and len(training['late']) == 34
    hashes = [s['hash'] for s in training['rows']]
    assert len(hashes) == len(set(hashes)) == 12
    reference = [(e['sample'], e['idx']) for e in trials[0]['order']]
    assert sorted(idx for _, idx in reference) == list(range(192))
    print('trial sample elapsed preflight inclusive type link scissor block_index other_GL outside_GL')
    for r in trials:
        name = r['trial']
        cached = name in ('types', 'combined')
        preflight = placement or name in ('preflight', 'combined')
        assert r['mode'] == 'early' and r['delay'] == 16000
        assert r['restored'] == r['issuedAtEntry'] == 192
        assert not r['misses'] and not r['late'] and r['initial'] == 0
        assert [(e['sample'], e['idx']) for e in r['order']] == reference
        assert [s['hash'] for s in r['rows']] == hashes
        assert r.get('typeTest', False) == cached
        assert ('completion' in r) == preflight
        waits = [0]*12
        if preflight:
            assert r['completion']['preflight']
            checks = r['completion']['checks']
            assert [c['index'] for c in checks] == list(range(12))
            assert checks[0]['waiting'] == 34
            waits = [c['ms'] for c in checks]
            link_ms = block_ms = 0
            for event in r['order']:
                if event['sample'] >= 0:
                    assert event['check']['checkedAt'] == 0 and event['check']['linked'] is True
                    check = event['check']
                    assert ('blockWait' in check) == name.startswith('block')
                    link_ms += check['wait']
                    block_ms += check.get('blockWait', 0)
            assert link_ms + block_ms <= waits[0] + 0.001
            if placement:
                print(name, 'link_ms', round(link_ms, 1), 'block_ms', round(block_ms, 1))
        totals = Counter()
        for i, row in enumerate(r['rows']):
            assert row['effect'] == EFFECTS[i//2] and (row['w'],row['h']) == (270,480)
            assert row['misses'] == 0 and row['hits'] == sum(s == i for s, _ in reference)
            calls = Counter()
            for phase in row['phases'].values():
                calls.update({k:v['total'] for k,v in phase['calls'].items()})
            if row['hits']:
                assert (TYPE in calls) != cached
            outside = row['elapsed'] - sum(calls.values())
            assert outside >= -0.001
            values = [row['elapsed'], waits[i], row['elapsed']+waits[i],
                      calls.pop(TYPE, 0), calls.pop(LINK, 0), calls.pop(SCISSOR, 0),
                      calls.pop('getUniformBlockIndex', 0), sum(calls.values()), outside]
            totals.update(dict(enumerate(values)))
            if row['hits']:
                print(name, row['effect'], *(round(v, 1) for v in values))
        print(name, 'all', *(round(totals[i], 1) for i in range(9)))


if __name__ == '__main__':
    check([json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()])
