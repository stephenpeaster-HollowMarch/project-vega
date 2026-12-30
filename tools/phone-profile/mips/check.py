"""Verify Web upload parity and compare actual exported texture payloads."""
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from pack import directory

root, original = map(Path, sys.argv[1:])
pck = root / 'build/web/index.pck'
rows = [json.loads(line) for line in (root/'rows').read_text().splitlines()]
spec = {'raiders': (1536,256,48), 'allies': (2304,2304,0)}
assert [row[0] for row in rows] == list(spec)*2
assert rows[:2] == rows[2:]
for name, trim, baked, count, (submitted, levels) in rows[:2]:
    w,h,expected = spec[name]
    assert trim == baked == expected
    assert count == submitted == len(levels) == max(w,h).bit_length()
    for level, data in enumerate(levels):
        assert data == [level,max(w>>level,1),max(h>>level,1),0,0,0], (name,data)
    print(name,count,'levels identical, trim',trim)


def entry(path, key):
    [(start,end)] = [(s,e) for s,(e,n) in directory(path).items() if n == key]
    with path.open('rb') as f:
        f.seek(start)
        return f.read(end-start)


def imported(folder, name):
    config = (root/folder/(name+'.png.import')).read_text()
    key = re.search(r'^path="res://([^"]+)"',config,re.M)[1]
    payload = entry(pck,key)
    if folder == 'stage':
        assert payload == entry(original,key)
    return len(payload)


for name in spec:
    old, new = (imported(folder,name) for folder in ('stage','baked'))
    print(name, 'stock, baked, difference (bytes):', old, new, new-old)
