#!/usr/bin/env python3
"""Cuts Vega's big sheets into rows, one picture each. A phone unpacks a sheet in one
go and stands still meanwhile; rows are fetched one by one in the menu instead.
Same pixels: vega_run.png -> vega_run_0.png ... Run after changing a sheet."""
import json, sys
from pathlib import Path
from PIL import Image
H = Path(__file__).parent
for who, name in [a.split('_') if '_' in a else ('vega', a) for a in sys.argv[1:] or ('run', 'fall', 'up', 'nyx_fall')]:
    d = json.loads((H / f'{who}_{name}.json').read_text()); im = Image.open(H / f'{who}_{name}.png')
    cuts = sorted((c for v in d.values() if isinstance(v, list) and v and isinstance(v[0], list) and len(v[0]) >= 6 for c in v), key=lambda c: c[1])
    starts, end = [], 0
    for c in cuts:
        if c[1] >= end: starts.append(c[1])
        end = max(end, c[1] + c[3])
    rows = []
    for i, top in enumerate(starts):
        low = max(c[1] + c[3] for c in cuts if c[1] >= top and (i + 1 == len(starts) or c[1] < starts[i + 1])); tall = (low - top + 4 + 3) // 4 * 4
        page = Image.new('RGBA', (im.width, tall)); page.paste(im.crop((0, top, im.width, min(im.height, top + tall if i + 1 == len(starts) else min(top + tall, starts[i + 1])))), (0, 0)); page.save(H / f'{who}_{name}_{i}.png', optimize=True); rows.append([top, tall])
    d['rows'] = rows; (H / f'{who}_{name}.json').write_text(json.dumps(d)); print(name, rows)
