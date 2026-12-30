"""Compare adjacent trials in each Chromium process independently."""
import json
from pathlib import Path
from statistics import median
import sys

for path in sys.argv[1:]:
    lines = Path(path).read_text().splitlines()
    assert lines[-1] == "CPU DONE" and not any("ERROR" in x for x in lines)
    blocks = []
    parity = []
    for line in lines:
        if line.startswith("CPU block "):
            data, flags = line.removeprefix("CPU block ").split(" match ")
            blocks.append(json.loads(data))
            parity.append(flags.split())
    assert len(blocks) == 18
    print(path)
    for i, name in enumerate(("stock", "single", "grouped")):
        assert all(b[name][3] == (0, 1, 10)[i] for b in blocks)
        if i:
            print(name, "identical frames", sum(f[i-1] == "true" for f in parity))
        for field, label in [(1, "draw"), (2, "total")]:
            ms = [b[name][field]/1000 for b in blocks]
            diff = [(b[name][field]-b["stock"][field])/1000 for b in blocks]
            delta = median(diff)
            mad = median(abs(t-delta) for t in diff)
            print(f"{name} {label} {median(ms):.2f} ms, paired {delta:+.2f}, MAD {mad:.2f}")
