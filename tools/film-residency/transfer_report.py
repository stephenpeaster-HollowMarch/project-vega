"""Summarize complete RESIDENT=1 cold launch pairs without mixing renderers."""
import json
import sys
from statistics import mean

rows = [json.loads(line) for line in sys.stdin if line.strip()]
if [r['mode'] for r in rows] != ['stock', 'blocks', 'blocks', 'stock']:
    sys.exit('Expected one stock / blocks / blocks / stock sequence')
for row in rows:
    if not row.get('samples') or row['mask']:
        sys.exit('Run with RESIDENT=1 and no extension mask')
    for field in ('texture', 'hash', 'uploads'):
        if row[field] != rows[0][field]:
            sys.exit(f'Mismatched {field}')
labels = {'ms': 'navigation', 'end': 'PCK response', 'peakRssKiB': 'peak RSS', 'peakPssKiB': 'peak PSS'}
print('metric                    stock    blocks     delta    pair 1    pair 2')
for field, unit, scale in [('ms', 's', 1000), ('end', 's', 1000), ('submit', 'ms', 1000),
                           ('wire', 'MiB', 2**20), ('decoded', 'MiB', 2**20),
                           ('wasm', 'MiB', 2**20), ('peakRssKiB', 'MiB', 1024),
                           ('peakPssKiB', 'MiB', 1024)]:
    a, b, c, d = (row[field] / scale for row in rows)
    stock, blocks = mean((a, d)), mean((b, c))
    print(f'{labels.get(field, field):<15} {unit:<4} {stock:9.2f} {blocks:9.2f} {blocks-stock:+9.2f} '
          f'{b-a:+9.2f} {c-d:+9.2f}')
