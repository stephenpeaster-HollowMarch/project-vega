"""Validate and summarize the two load schedules for the same exported resources."""
import json
from pathlib import Path
from statistics import median
import sys


def read(path):
    lines = Path(path).read_text().splitlines()
    if lines.count("CPU DONE") != 1 or any("FAIL" in s or "ERROR" in s for s in lines):
        raise ValueError(f"Failed or incomplete probe: {path}")

    def rows(key):
        prefix = f"CPU {key} "
        return [json.loads(s[len(prefix):]) for s in lines if s.startswith(prefix)]

    result, = rows("result")
    storage, = rows("storage")
    split, baseline, loads, frames, before, samples = result
    expected = 3 if split else 1
    if len(baseline) != 12 or len(loads) != 3 or len(frames) != expected or len(samples) != expected:
        raise ValueError(f"Unexpected timing count: {path}")
    if min(baseline + loads) <= 0 or any(f < t for f, t in zip(frames, loads if split else [sum(loads)])):
        raise ValueError(f"Invalid timing: {path}")
    if [call[-2:] for call in storage] != [[1536, 256], [1536, 256], [2048, 1024]]:
        raise ValueError(f"Unexpected WebGL storage: {path}")
    delta = [row[0]-before[0] for row in samples]
    if delta[0] <= 0 or any(b <= a for a, b in zip(delta, delta[1:])):
        raise ValueError(f"Missing texture growth: {path}")
    rss = rows("rss")
    if rss:
        (count, initial, peak, final), = rss
        if count < 100 or initial <= 0 or peak < max(initial, final):
            raise ValueError(f"Invalid renderer samples: {path}")
        print(path, "RSS KiB first/peak/end and peak change", initial, peak, final, peak-initial)
    print(path, "baseline median / loads / intervals ms / texture delta bytes",
          median(baseline)/1000, [t/1000 for t in loads], [t/1000 for t in frames], delta)
    return split, bool(rss), storage, delta[-1]


def report(paths):
    if len(paths) != 4:
        raise ValueError("Expected four logs in ABBA order")
    runs = [read(path) for path in paths]
    if [r[0] for r in runs] not in ([True, False, False, True], [False, True, True, False]):
        raise ValueError("Need two opposite-order pairs")
    if any(r[1:] != runs[0][1:] for r in runs):
        raise ValueError("Different instrumentation, texture formats or retained bytes")
    print("Matched allocations", runs[0][2])


if __name__ == "__main__":
    report(sys.argv[1:])
