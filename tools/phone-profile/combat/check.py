"""Compare boss poses, combat effects or shield film samples against an equally trained control."""
import json
from pathlib import Path
import sys

runs = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
assert [r['mode'] for r in runs] == ['train','plain','early']
if any('restored' in r for r in runs):
    trained = runs[0]['initial'] + len(runs[0]['late'])
    assert [r.get('restored') for r in runs] == [None, trained, trained]
    print('restored programs per restart', trained)
films = 'rise2 guard march chop sweep charge wait lift drop shatter'.split()
film_mode = 'film' in runs[0]['rows'][0]
effects = [name for name in 'fire lightning score coins flood gates'.split() for _ in range(2)]
effect_mode = 'effect' in runs[0]['rows'][0]
expected = len(effects) if effect_mode else len(films) if film_mode else 9
for run in runs:
    rows = run['rows']
    assert len(rows) == expected and len({a['hash'] for a in rows}) == expected
    if effect_mode:
        assert [a['effect'] for a in rows] == effects
    elif film_mode:
        assert [a['film'] for a in rows] == films
        assert all(a['position'] > .03 and 0 < a['frames'] < 15 for a in rows)
    assert all((a['w'],a['h']) == (270,480) for a in rows)
    assert sum(a['misses'] for a in rows) == len(run['late'])
    print(run['mode'], 'initial misses', run['initial'], 'late misses', len(run['late']))
    if 'issuedAtEntry' in run:
        print('raw link submissions through entry',run['issuedAtEntry'])
print('sample, plain/early misses, hits, link wait ms, elapsed ms, equal pixels')
differences = 0
for i, (training, plain, early) in enumerate(zip(*(run['rows'] for run in runs))):
    equal = training['hash'] == plain['hash'] == early['hash']
    differences += not equal
    if effect_mode:
        label = f'{effects[i]} frame {1+i%2}'
    elif film_mode:
        assert len({(a['frames'], a['position']) for a in (training, plain, early)}) == 1
        label = f"{films[i]} {plain['frames']} frames"
    else:
        label = ['Dreadnought','Queen','Thresher'][i//3] + ' ' + str([.2,1,4][i%3])
    print(label,
          *(f'{plain[k]:.1f}/{early[k]:.1f}' for k in ['misses','hits','wait','elapsed']), equal)
assert not differences, f'{differences} mismatches'
