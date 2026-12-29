"""Summarize a complete run.cjs log. Reject missing blocks or failed checks."""
import json
import statistics
import sys
from pathlib import Path

lines = Path(sys.argv[1]).read_text().splitlines()
if "CPU DONE" not in lines or any("ERROR" in line or "CPU FAIL" in line for line in lines):
    raise SystemExit("Incomplete run")
for key, count in [('lamp_count', 8), ('goods_count', 14)]:
    blocks = [s.split(' ', 3) for s in lines if s.startswith('CPU '+key+' ')]
    if [int(b[2]) for b in blocks] != [count, 0, 0, count]:
        raise SystemExit('Unexpected sample order for '+key)
    times = [json.loads(b[3]) for b in blocks]
    if not all(len(t)==10 and min(t)>0 for t in times):
        raise SystemExit('Missing frame samples')
    med = [statistics.median(t)/1000 for t in times]
    print(key, "block medians (ms)", med, "paired on minus off (ms)",
          round(med[0]-med[1],2), round(med[3]-med[2],2))
    print("Pooled median on/off (ms)", statistics.median(times[0]+times[3])/1000,
          statistics.median(times[1]+times[2])/1000)
samples = json.loads(next(s.split(' ',2)[2] for s in lines if s.startswith('CPU knock26 ')))
if len(samples)<20:
    raise SystemExit('Missing body samples')
print('26 bodies, median and range (us)', statistics.median(samples), min(samples), max(samples))
