"""Summarize WebGL work between existing Godot startup markers."""
import json
import sys
from pathlib import Path
from collections import Counter

rows = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
assert [r['warm'] for r in rows] == [False, True]
for row in rows:
    marks = row['marks']
    loader = ["wasm","runtime","fs","copy","main"] if "copy" in [m["name"] for m in marks] else []
    assert [m["name"] for m in marks] == ["start","issued"] + loader + ["ready","stage","built","drawn"] + [f"raf{i}" for i in range(1,8)]
    assert len(row["uploads"]) == marks[-1]["uploads"]
    print('learned shader list:', row['warm'])
    print('interval end, wall ms, shader API ms, links, texture API ms, raw payload MiB, draws')
    for a,b in zip(marks,marks[1:]):
        def delta(key, index):
            return b['calls'][key][index] - a['calls'].get(key,[0,0])[index]
        def cost(*terms):
            return sum(delta(k,1) for k in b['calls'] if any(t in k for t in terms))
        uploads = row['uploads'][a['uploads']:b['uploads']]
        sizes = Counter()
        for name,w,h,data,fmt,typ,dt,level in uploads:
            if data:
                channels = {6408:4,6407:3,6403:1,33319:2,6406:1,6409:1,6410:2,36249:4,6402:1}.get(fmt)
                unit = {5121:1,5126:4,5131:2,5123:2}.get(typ)
                if not channels or not unit:
                    raise ValueError((fmt,typ))
                sizes[w,h] += w*h*channels*unit
        draws = sum(delta(k,0) for k in b['calls'] if k.startswith('draw'))
        print(b['name'], round(b['ms']-a['ms'],1), round(cost('Shader','Program'),1),
              delta('linkProgram',0) if 'linkProgram' in b['calls'] else 0,
              round(cost('tex','Mipmap','Tex'),1), round(sum(sizes.values())/2**20,2), draws)
        if sizes:
            print('  largest shapes (MiB)', [(shape,round(n/2**20,2)) for shape,n in sizes.most_common(5)])
    assert row['stats']['hits'] > 0 if row['warm'] else row['stats']['hits'] == 0
