"""Compare fully submitted effects runs, with and without the shader type probe."""
import json
from pathlib import Path
import sys

def load(filename, candidate):
    runs = [json.loads(line) for line in Path(filename).read_text().splitlines()]
    assert [r['mode'] for r in runs] == ['train', 'plain', 'early']
    early = runs[-1]
    assert early.get('typeTest', False) == candidate
    assert early['issuedAtEntry'] == early['restored'] == 192
    assert early['initial'] == 0 and not early['misses'] and not early['late']
    assert all(r['delay'] == early['delay'] for r in runs)
    hashes = [tuple(row['hash'] for row in r['rows']) for r in runs]
    assert len(set(hashes)) == 1 and len(set(hashes[0])) == 12
    for row in early['rows']:
        if not row['hits']:
            continue
        calls = [phase['calls'] for phase in row['phases'].values()]
        key = 'getShaderParameter(0x8b4f)'
        assert any(key in c for c in calls) != candidate
        print(row['effect'], 'elapsed, type, link status, scissor state',
              round(row['elapsed'],1), *(round(sum(c.get(k,{}).get('total',0) for c in calls),1)
              for k in (key, 'getProgramParameter(0x8b82)', 'getParameter(0xc11)')))
    return early['delay'], early['order'], hashes[0]

assert load(sys.argv[1], False) == load(sys.argv[2], True)
