"""Analyze compositor submission timestamps and sampled browser PSS, not device FPS."""
import json
from pathlib import Path
from statistics import median
import sys

runs = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
assert len({r['version'] for r in runs}) == 1
print('Chromium', runs[0]['version'])
assert len(runs) == 12
period = 1000 / 24
for mode in ('replace', 'swap', 'joined'):
    trials = [r for r in runs if r['mode'] == mode]
    assert [r['end'] for r in trials] == [3, 4, 4, 3]
    gaps, skipped, starts, peaks = [], [], [], []
    for r in trials:
        f = r['frames']
        assert len(r['samples']) >= 10 and min(r['samples']) > 0
        peaks.append((max(r['samples'])-r['base']) / 1024)
        cuts = []
        for i in range(4):
            shot = [row for row in f if row[0] == i]
            indices = [row[1] for row in shot]
            assert indices == sorted(set(indices)) and 0 <= indices[0] <= indices[-1] == 35
            skipped.append(36-len(indices))
            if i:
                starts.append(indices[0])
                if shot[0][2] <= expected:
                    print('overlapping display estimates', i, round(shot[0][2]-expected, 1))
                cuts.append(shot[0][3]-last)
            expected, last = shot[-1][2:]
        assert all(gap > 0 for gap in cuts)
        gaps.extend(cuts)
        print(mode, r['end'], [round(x, 1) for x in cuts])
    print('median gap / excess / max ms', *(round(x, 1) for x in
          (median(gaps), median(gaps)-period, max(gaps))))
    print('ending gaps A/B/B/A', [round(x, 1) for x in gaps[2::3]])
    print('unobserved frames, cuts missing frame zero', sum(skipped), sum(x > 0 for x in starts))
    print('peak PSS MiB above blank / above blobs / absolute',
          round(max(peaks), 1), round(max(peaks)-(r['loaded']-r['base'])/1024, 1),
          round(max(peaks)+r['base']/1024, 1))
