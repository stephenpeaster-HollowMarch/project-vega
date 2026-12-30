"""Audit candidate later-wave payloads in the measured 542048b Godot export."""
import base64
import hashlib
import json
from pathlib import Path
import sys

from pack import directory, read_runs

# Source-reviewed candidates only. Keep import metadata and shared code in core.
groups = {
    'W2 Queen': ('queen.glb-', 'queen_Color_', 'queen.ogg-', 'hive.png-', 'hive_crimson.png-'),
    'W3 Thresher': ('thresher.glb-', 'thresher_Color_', 'thresher_NormalGL_',
                    'drum_cap.jpg-', 'drum_skin.jpg-', 'yard.png-'),
    'W3 train': ('train_loco.glb-', 'train_loco_0.jpg-', 'train_wagon.glb-',
                 'train_wagon_0.jpg-', 'h_train.ogg-'),
}
pack, manifest, trace = map(Path, sys.argv[1:])
files = directory(pack)
pieces = json.loads(manifest.read_text())
rows = [json.loads(line) for line in trace.read_text().splitlines()]
assert [r['warm'] for r in rows] == [False, True]
assert all(next(m for m in r['marks'] if m['name']=='copy')['bytes'] ==
           pieces['size'] == pack.stat().st_size for r in rows)
runs = [read_runs(r,files) for r in rows]
seen = [{name for _,name,_ in spans} for spans in runs]

chunks = []
with pack.open('rb') as f:
    header = base64.b64decode(pieces['head'])
    assert f.read(len(header)) == header
    for filename, size in pieces['parts']:
        start = f.tell()
        payload = f.read(size)
        assert len(payload) == size
        assert filename == 'p_' + hashlib.sha256(payload).hexdigest()[:12] + '.bin'
        chunks.append((start, f.tell()))
    assert f.tell() == pieces['size']

candidate = set()
for group, prefixes in groups.items():
    total = touched = 0
    group_files = set()
    for prefix in prefixes:
        matches = [(pos,end,n) for pos,(end,n) in files.items()
                   if n.startswith('.godot/imported/' + prefix)]
        assert len(matches) == 1, prefix
        pos,end,name = matches[0]
        assert name not in candidate
        candidate.add(name)
        group_files.add(name)
        hits = sum(name in names for names in seen)
        total += end-pos
        if hits:
            touched += end-pos
        print(prefix, end-pos, 'bytes, boots reading entry:', hits)
    print(group, total, 'bytes, entries touched by startup:', touched)

    for row, spans in zip(rows, runs):
        marks = {m['name']:m['ms'] for m in row['marks']}
        stage = [s for s in spans if marks['ready'] <= s[0] < marks['stage']]
        stop = (marks['stage'], None, None)
        duration = sum(y[0]-x[0] for x,y in zip(stage,stage[1:]+[stop]) if x[1] in group_files)
        print('replay', row['warm'], 'stage windows ms', round(duration,1))

mixed = exclusive = 0
for start,stop in chunks:
    members = {n for pos,(end,n) in files.items() if pos < stop and end > start}
    if members & candidate:
        if members <= candidate:
            exclusive += stop-start
        else:
            mixed += 1
print(len(chunks),'chunks,',mixed,'mixed,',exclusive,'candidate-only chunk bytes')
