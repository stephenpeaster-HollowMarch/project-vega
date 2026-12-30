"""Reject missing draws, early loads or mismatched Web framebuffer bytes."""
import json
from pathlib import Path
import sys

labels = ['init', 'gate0', 'gate1', 'transition']
labels += [f'{step}{side}' for side in range(2) for step in ('warning','approach','near','clear')]
rows = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
assert len(rows) == len(labels)*4
pages = [rows[i:i+len(labels)] for i in range(0, len(rows), len(labels))]
stock = pages[0]
for mode, page in zip((0, 1, 1, 0), pages):
    for i, (variant,label,sync,draw,delta,cached,calls,digest) in enumerate(page):
        assert (variant,label) == (mode,labels[i])
        assert draw >= sync >= 0
        assert cached == [not mode or i >= 3]*2
        assert calls == [0,2,2,2,3,3,3,0,3,3,3,0][i]
        assert digest == stock[i][-1], (mode,label,digest,stock[i][-1])
        if not mode or i >= 3:
            assert delta == stock[0][4]
        else:
            assert 0 < delta == pages[1][0][4] < stock[0][4]
    assert len({page[i][-1] for i in (0,1,2,5,6,9,10)}) == 7
    print(mode, 'initial MiB',round(page[0][4]/2**20,3),
          'init/transition/first warning sync ms',*[page[i][2]/1000 for i in (0,3,4)])
print('deferred texture bytes',stock[0][4]-pages[1][0][4])

if len(sys.argv)>2:
    split = [json.loads(line) for line in Path(sys.argv[2]).read_text().splitlines()]
    assert len(split) == 22
    for mode, page in [(1,split[:12]), (2,split[12:])]:
        sequence = labels if mode==1 else [labels[0],*labels[3:]]
        assert [r[1] for r in page] == sequence
        for variant,label,sync,draw,delta,cached,calls,digest in page:
            assert variant == mode and draw >= sync >= 0
            index = labels.index(label)
            assert [delta,cached] == pages[1][index][4:6]
            # A direct start never showed a laser gate during the transition.
            expected = stock[0 if mode==2 and index==3 else index]
            assert [calls,digest] == expected[6:], (mode,label)
        print('split mode',mode,'verified',len(page),'captures')
