"""Validate paired stock/BC7 browser runs. Supply logs in ABBA order."""
import json
from pathlib import Path
import sys

if len(sys.argv) != 5:
    sys.exit("Supply stock1 blocks1 blocks2 stock2 log paths")
reference = None
for file, mode in zip(sys.argv[1:], ['stock', 'blocks', 'blocks', 'stock']):
    lines = Path(file).read_text().splitlines()
    rows = [json.loads(line[len('CPU film '):]) for line in lines if line.startswith('CPU film ')]
    if len(rows) != 25 or 'CPU DONE' not in lines or any(row[0] != mode for row in rows):
        sys.exit(f'{file} incomplete or unexpected mode')
    # Raw loads bypass ResourceLoader. Compare renderer memory instead of cache keys.
    frames = [(r[1], r[2], r[5], r[7]) for r in rows]
    if reference is None:
        reference = frames
    for index, (expected, actual) in enumerate(zip(reference, frames)):
        if expected != actual:
            sys.exit(f'{file} frame {index} expected {expected}, got {actual}')
    print(file, 'submit ms', rows[0][3]/1000, 'readback inclusive ms', rows[0][4]/1000)
print('All 25 frame hashes and texture memory samples matched across four runs.')
