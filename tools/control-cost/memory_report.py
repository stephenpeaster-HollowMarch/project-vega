"""Validate the full three-run log and compare memory at matching boundaries."""
import json
import sys
from pathlib import Path

detached = sys.argv[3:] == ['--detached']
rows = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
log = Path(sys.argv[2]).read_text()
if 'BBEND memory' not in log or 'ERROR' in log or log.count('BBMARK deploy') != 3:
    sys.exit('Incomplete browser test')
if detached:
    if log.count('BBWIN Bridge secured') != 3 or 'BBKEY 1 270 480' not in log:
        sys.exit('Missing victory or viewport evidence')
    previous = -1
    for row in rows:
        state, clock = row['audio']
        if state != 'running' or clock <= previous:
            sys.exit('Audio clock did not advance')
        previous = clock
        groups = row['byType']
        if not {'renderer', 'gpu-process'} <= groups.keys() or sum(groups.values()) != row['pss']:
            sys.exit('Incomplete process breakdown')
runs = [[r for r in rows if r['sample'][0] == n] for n in range(1, 4)]
if sum(runs, []) != rows:
    sys.exit('Unexpected run order')
for run in runs:
    if [r['sample'][1] for r in run] != ['battle'] * 29 + ['finish', 'board', 'menu']:
        sys.exit('Expected 29 ten-second points plus victory, board and menu')
    if {r['sample'][2] for r in run[:29]} != {0, 1, 2}:
        sys.exit('Missing wave')
    for i, row in enumerate(run[:29]):
        if abs(row['sample'][3] - 10*i) > .2:
            sys.exit('Checkpoint time mismatch')
    if any((not detached and not r.get('wasm')) or not r.get('pss') for r in run):
        sys.exit('Incomplete memory sample')
if len({tuple(run[-3]['sample'][2:5]) for run in runs}) != 1:
    sys.exit('Different finish states')

def values(row):
    tex, buf, nodes, resources, objects = row['sample'][5:]
    if detached:
        groups = row['byType']
        return [row['pss']/1024, groups['renderer']/1024, groups['gpu-process']/1024,
                tex/2**20, buf/2**20, nodes, resources, objects]
    return [row['pss']/1024, row['wasm']/2**20, row['js']/2**20, row['backing']/2**20,
            tex/2**20, buf/2**20, nodes, resources, objects]

columns = 'renderer GPU' if detached else 'WASM JS backing'
print('point run PSS', columns, 'textures buffers nodes resources objects (MiB or counts)')
for index in [0, 10, 18, 26, -3, -2, -1, None]:
    for i, run in enumerate(runs, 1):
        if index is None:
            name = 'max'
            data = [max(col) for col in zip(*map(values, run))]
        else:
            name = run[index]['sample'][1] if index < 0 else f'{index*10}s'
            data = values(run[index])
        print(name, i, *(round(x, 2) for x in data))
