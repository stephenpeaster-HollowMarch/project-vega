"""Compare two complete paired Web captures, baseline first."""
import json
import argparse
from pathlib import Path
from statistics import median


def read(path, prepared):
    lines = Path(path).read_text().splitlines()
    if 'CPU DONE' not in lines or any('FAIL' in s or 'ERROR' in s for s in lines):
        raise ValueError(f'{path}: failed or incomplete run')
    samples = [json.loads(s[4:]) for s in lines if s.startswith('CPU [')]
    prep = [json.loads(s[9:]) for s in lines if s.startswith('CPU prep ')]
    pixels = [s for s in lines if s.startswith('CPU pixels ')]
    expected = [[lap, i, sub] for lap in range(3) for i in range(10) for sub in range(2)]
    rings = [[i, r] for i in range(10) for r in (0, 44, 30, 18, 8)] if prepared else []
    if ([r[:3] for r in samples] != expected or any(len(r) != 9 for r in samples)
            or [r[:2] for r in prep] != rings or len(pixels) != 10):
        raise ValueError(f'{path}: unexpected measurement sequence')
    print(path)
    parts = [json.loads(s[10:]) for s in lines if s.startswith('CPU parts ')]
    if parts:
        if [r[:3] for r in parts] != expected or any(len(r) != 9 for r in parts):
            raise ValueError(f'{path}: missing digit timings')
        print(next(s for s in lines if s.startswith('CPU cache ')))
        for name, group in [('first', parts[:1]), ('later', parts[2:20:2]),
                            ('warm', parts[20::2])]:
            print(name, 'median ms (setup, outlines 44/30/18/8, fill)',
                  [median(v)/1000 for v in list(zip(*group))[3:]])
    for name, group in [('opening', samples[:1]), ('later digits', samples[2:20:2]),
                        ('immediate repeats', samples[1:20:2]), ('revisits', samples[20::2])]:
        print(name, 'median ms (digit, callbacks, through draw)',
              [median(v)/1000 for v in zip(*[(r[7], sum(r[4:7]), r[3]) for r in group])])
    if prep:
        print('prep ms (first five calls, worst call, total)',
              [r[2]/1000 for r in prep[:5]], max(r[2] for r in prep)/1000,
              sum(r[2] for r in prep)/1000)
    resized = [json.loads(s.removeprefix("CPU resized ")) for s in lines
               if s.startswith("CPU resized ")]
    if resized or any(s.startswith('CPU resize ') for s in lines):
        if ([r[0] for r in resized] != [320, 270, 320, 270]
                or any(len(r) != 5 or r[3] <= 0 for r in resized)
                or resized[0][1:3] == resized[1][1:3]):
            raise ValueError(f'{path}: incomplete resize sequence')
        if resized[:2] != resized[2:]:
            raise ValueError(f'{path}: pixels or atlas storage changed on return')
        print('resize atlas MiB (large, original)', [r[3]/2**20 for r in resized[:2]])
    return pixels, [r[:3]+r[4:] for r in resized]


parser = argparse.ArgumentParser()
parser.add_argument("baseline")
parser.add_argument("other", nargs="?")
parser.add_argument("--compare", action="store_true", help="second run has no preparation")
args = parser.parse_args()
baseline = read(args.baseline, False)
if args.other:
    if baseline != read(args.other, not args.compare):
        raise ValueError('pixel fingerprint mismatch')
    print('matching pixel fingerprints', len(baseline[0])+len(baseline[1]))
