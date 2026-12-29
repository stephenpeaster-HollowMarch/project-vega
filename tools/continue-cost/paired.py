"""Run balanced pairs of disposable exports with the same probe settings."""
import argparse
import json
import os
from pathlib import Path
from statistics import median
import subprocess
import sys

tools = Path(__file__).resolve().parent
parser = argparse.ArgumentParser()
parser.add_argument('baseline', type=Path)
parser.add_argument('candidate', type=Path)
parser.add_argument('logs', type=Path)
parser.add_argument('--scale', default='1.5')
parser.add_argument('--report-only', action='store_true')
args = parser.parse_args()
if not args.report_only:
    args.logs.mkdir(parents=True, exist_ok=False)
    if args.baseline.resolve() == args.candidate.resolve():
        parser.error('use two separate exports')

pairs = []
for number, order in enumerate(['AB', 'BA', 'BA', 'AB'], 1):
    logs = {key: args.logs/f'{key}{number}.log' for key in 'AB'}
    if not args.report_only:
        for key in order:
            web = args.baseline if key == 'A' else args.candidate
            with logs[key].open('x') as output:
                subprocess.run(['node', tools/'run.cjs', web, args.scale],
                               stdout=output, stderr=subprocess.STDOUT, check=True,
                               env={'CPU_RATE': '1', **os.environ})
    subprocess.run([sys.executable, tools/'report.py', '--compare', logs['A'], logs['B']],
                   check=True, stdout=subprocess.DEVNULL)
    pair = []
    for path in logs.values():
        lines = path.read_text().splitlines()
        row = json.loads(next(s[4:] for s in lines if s.startswith('CPU [')))
        pair.append((row[7]/1000, row[3]/1000))
    pairs.append(pair)
    print(number, order, pair, flush=True)

for i, name in enumerate(['opening digit', 'through draw']):
    old = [a[i] for a, b in pairs]
    new = [b[i] for a, b in pairs]
    savings = [a-b for a, b in zip(old, new)]
    print(name, 'ms, baseline / candidate / paired savings medians',
          [round(median(values), 2) for values in (old, new, savings)])
