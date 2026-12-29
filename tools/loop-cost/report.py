"""Read one or more console logs. Times in milliseconds, offsets in seconds."""
import json
import sys
from pathlib import Path
from statistics import median

for path in sys.argv[1:]:
    lines = Path(path).read_text().splitlines()
    rows = [json.loads(s.split("CPU LOOP ", 1)[1]) for s in lines if "CPU LOOP " in s]
    if "CPU DONE" not in lines or [r["name"] for r in rows] != ["menu", "battle", "boss"]:
        raise ValueError(f"Incomplete probe in {path}")
    print(path, "track intended offset restart-delay baseline-median boundary-max")
    for row in rows:
        starts = row["starts"]
        native = starts[0][2]
        if len(starts) != (1 if native else 2) or row["rateScale"] != 1:
            raise ValueError(f"Unexpected source or pitch in {path}: {starts}")
        offset = starts[0][3] if native else starts[1][0]
        delay = "native" if native else round(starts[1][1], 1)
        baseline = [g for t, g in row["gaps"] if -1000 <= t < -250]
        # Include the frame that crosses +250 ms even if it ends very late.
        window = []
        for t, gap in row["gaps"]:
            if t >= -250:
                window.append(gap)
            if t >= 250:
                break
        if not baseline or t < 250:
            raise ValueError(f"Insufficient frame coverage in {path}")
        print(row["name"], round(row["expected"], 4), round(offset, 4), delay,
              round(median(baseline), 1), round(max(window), 1))
