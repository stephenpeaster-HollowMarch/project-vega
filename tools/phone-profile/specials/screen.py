"""Verify draw-based screen copies separately from WebGL framebuffer blits."""
import json
from pathlib import Path
import sys

report = json.loads(Path(sys.argv[1]).read_text())
rows = report['rows']
assert report['mode'] == 'screen'
extra = {1,159,160,161,299,300,301,350,351,352,471}
assert [(r['hero'],r['frame']) for r in rows] == [
    (hero,f) for hero,last in enumerate((420,471))
    for f in range(-60,last+1) if f%6 == 0 or f in extra]
rect = [0,0,270,480]
unit = [0,0,1,1]
copies = [0,0]
for r in rows:
    hero, frame = r['hero'], r['frame']
    active = 0 <= frame < (300,403)[hero]
    events = r['events']
    scene, resolve, *middle, display, final = events
    assert [e['kind'] for e in events] == ['pass','blit'] + ['pass']*len(middle) + ['pass','blit']
    assert resolve['read'] == scene['draw'] and resolve['samples'] == 4
    assert resolve['v'] == rect*2 + [0x4100,0x2600]
    assert final['samples'] == 0 and final['draw'] == 0 and final['read'] == display['draw']
    assert final['v'] == rect*2 + [0x4000,0x2600]
    assert display['section'] == {'copy_section':[0,1,1,-1]}
    assert all(e['viewport']==rect for e in [scene,*middle,display])
    assert len(middle) == 2*int(active), (hero,frame,events)
    if active:
        copy, fx = middle
        assert copy['section'] == {'copy_section':unit,'source_section':unit}
        assert resolve['draw'] == fx['draw'] != copy['draw']
        assert fx['color'] in copy['inputs'] and copy['color'] in fx['inputs']
        assert fx['color'] in display['inputs']
        copies[hero] += 1
print('frames',len(rows),'full copies Vega/Nyx',*copies,'inactive',len(rows)-sum(copies))
print('per frame: one 4x color+depth resolve, one display transfer')
