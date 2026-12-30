"""Check a matched set of unmodified and buffer-sharing Web probe logs."""
import json
from pathlib import Path
import sys


def read(path):
    lines = Path(path).read_text().splitlines()
    rows = [json.loads(s.removeprefix("CPU LOOP ")) for s in lines if s.startswith("CPU LOOP ")]
    if lines.count("CPU DONE") != 1 or any("ERROR" in s or "CPU FAIL" in s for s in lines):
        raise ValueError(f"Incomplete log {path}")
    if [r["name"] for r in rows] != ["menu", "battle", "boss"]:
        raise ValueError(f"Unexpected tracks in {path}")
    for r in rows:
        starts = r["starts"]
        if len(starts) != 2 or starts[1][0] != 0 or any(s[2] for s in starts):
            raise ValueError(f"Expected stock restart behavior in {path}")
        if r["rateScale"] != 1 or r["original"] != 0 or r["requestToStartMs"] <= 0:
            raise ValueError(f"Unexpected initial play in {path}")
    return rows


def compare(paths):
    if len(paths) != 4:
        raise ValueError("Supply four logs in ABBA order")
    logs = [read(p) for p in paths]
    modes = [rows[0]["sameBuffer"] for rows in logs]
    if modes not in ([True, False, False, True], [False, True, True, False]):
        raise ValueError("Need two reverse-order pairs")
    for mode, rows in zip(modes, logs):
        for row, ref in zip(rows, logs[0]):
            for key in ("duration", "expected", "rate", "edge", "zeroEdge"):
                if row[key] != ref[key]:
                    raise ValueError(f"Changed {key} on {row['name']}")
            if row["sameBuffer"] != mode:
                raise ValueError("Inconsistent buffer reuse")
    print("track, stock and reuse first-start ms, stock and reuse restart ms")
    for i in (0, 2):
        stock, reuse = sorted(logs[i:i+2], key=lambda rows: rows[0]["sameBuffer"])
        for a, b in zip(stock, reuse):
            print(a["name"], round(a["requestToStartMs"], 1), round(b["requestToStartMs"], 1),
                  round(a["starts"][1][1], 1), round(b["starts"][1][1], 1))


if __name__ == "__main__":
    compare(sys.argv[1:])
