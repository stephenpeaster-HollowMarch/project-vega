"""Compare two validated three-game memory sessions at matched menu returns."""
import json
import subprocess
import sys
from pathlib import Path

if len(sys.argv) != 5:
    sys.exit('Supply suspended.jsonl suspended.log active.jsonl active.log')

def read(path, log):
    subprocess.run([sys.executable, Path(__file__).with_name('memory_report.py'), path, log],
                   check=True, stdout=subprocess.DEVNULL)
    return [json.loads(line) for line in Path(path).read_text().splitlines()]

control, active = read(*sys.argv[1:3]), read(*sys.argv[3:])
legacy = all('audio' not in row for row in control)
if legacy:
    print('Legacy control, suspension inferred from launch settings. Clock unavailable.')
previous = -1
for a, b in zip(control, active):
    if a['sample'][1] == 'finish' and a['sample'][2:5] != b['sample'][2:5]:
        sys.exit('Different victory states')
    if not legacy and a.get('audio') != ['suspended', 0]:
        sys.exit('Unexpected audio state in control')
    state, clock = b['audio']
    if state != 'running' or clock <= previous:
        sys.exit('Audio clock did not advance')
    previous = clock
    if sum(b['byType'].values()) != b['pss']:
        sys.exit('Incomplete process breakdown')

print('Menu PSS (MiB), changes between consecutive returns')
for label, series in [
    ('suspended', [a['pss'] for a in control]),
    ('active', [b['pss'] for b in active]),
    ('renderer', [b['byType']['renderer'] for b in active]),
    ('GPU', [b['byType']['GPU'] for b in active]),
    ('audio service', [b['byType'].get('audio.mojom.AudioService') for b in active]),
]:
    if None in series[31::32]:
        print(label, 'unavailable')
        continue
    menus = [kib / 1024 for kib in series[31::32]]
    print(label, *(round(x, 2) for x in menus), 'changes',
          *(round(y-x, 2) for x, y in zip(menus, menus[1:])))
