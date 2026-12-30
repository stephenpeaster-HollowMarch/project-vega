"""Read-only comparison of source frame pixels and exported payloads."""
import gzip
import json
from pathlib import Path
import sys
from PIL import Image
import numpy as np
from pck import entries_of

root = Path(sys.argv[1])
entries = entries_of(root/'build/web/index.pck')
rows = [json.loads(line) for line in (root/'build/results.jsonl').read_text().splitlines()]
order = ['vega_old','nyx_old','vega_new','nyx_new']
assert [row[0] for row in rows] == order + order[::-1]

def pixels(image, frame):
    x,y,w,h = frame[:4]
    assert x>=0 and y>=0 and x+w<=image.shape[1] and y+h<=image.shape[0]
    return image[y:y+h,x:x+w]

for hero in ('vega','nyx'):
    scenes,images = [],[]
    for tag in ('old','new'):
        name = hero+'_'+tag
        scene = json.loads(entries['stage/'+name+'.json'])['scene']
        image = Image.open(root/'stage'/(name+'.png'))
        assert image.mode == 'RGBA' and list(image.size)==scene['size']
        scenes.append(scene['clips'])
        images.append(np.asarray(image))
        payload = [data for path,data in entries.items() if Path(path).name.startswith(name+'.')]
        assert len(payload)==3
        data = b''.join(payload)
        mem = set()
        for key,w,h,delta,cold,warm,draw,(calls,elapsed,sync,error) in rows:
            if key!=name: continue
            assert (w,h)==image.size and error==0 and draw>=cold>0
            assert len(calls)==1 and calls[0][:3]==['texImage2D',w,h]
            mem.add(delta)
        assert len(mem)==1
        print(name,'raw, gzip, texture',len(data),len(gzip.compress(data,compresslevel=6,mtime=0)),mem.pop())
    old,new = scenes
    assert set(old)-set(new)=={'win'} and set(new)=={'hop','fall'}
    hidden = 0
    for clip in new:
        assert len(old[clip])==len(new[clip])
        for a,b in zip(old[clip],new[clip]):
            assert a[2:]==b[2:]
            left,right = pixels(images[0],a),pixels(images[1],b)
            diff = (left!=right).any(axis=2)
            assert not (diff & ((left[:,:,3]!=0) | (right[:,:,3]!=0))).any()
            hidden += int(diff.sum())
    print('different transparent pixels',hidden)
    print(hero,'removed',len(old['win']),'verified',sum(map(len,new.values())))
