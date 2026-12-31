"""Check the effects draw trace against the uninstrumented draw order."""
import json
from pathlib import Path
import sys

from matrix import check, TYPE


def read(path):
    return [json.loads(line) for line in Path(path).read_text().splitlines()]


def analyze(runs, reference):
    check(runs)
    trial = runs[1]
    positions = [(e['idx'], e['sample']) for e in trial['order']]
    assert positions == [(e['idx'], e['sample']) for e in reference['order']]
    for i, row in enumerate(trial['rows']):
        old = reference['rows'][i]
        assert row['hash'] == old['hash']
        sequence = row['phases']['render']['sequence']
        keys = [key for key, _ in sequence]
        assert keys == [key for key, _ in old['phases']['render']['sequence']]
        draws = row['draws']
        assert [d['name'] for d in draws] == [k for k in keys if k.startswith('draw')]
        for d in draws:
            assert 0 <= d['request'] < len(positions)
            assert positions[d['request']][1] <= i
            assert len(d['viewport']) == 4
            assert d['instances'] >= 0 and d['count'] >= 0
        if i > 1:
            continue
        print('fire sample', i, 'draw program target viewport mode count instances')
        n = 0
        new_programs = []
        pending = False
        for key, ms in sequence:
            if key.startswith('draw'):
                d = draws[n]
                n += 1
                pending = True
                idx, requested = positions[d['request']]
                if requested == i and idx not in new_programs:
                    new_programs.append(idx)
                print(n, idx, d['target'], d['viewport'],
                      d['mode'], d['count'], d['instances'])
            elif key == TYPE and pending:
                print('first type query after draw', n, round(ms, 1), 'ms',
                      'programs requested this sample in preceding group', new_programs)
                new_programs.clear()
                pending = False


if __name__ == '__main__':
    analyze(read(sys.argv[1]), read(sys.argv[2])[1])
