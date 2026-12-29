"""Summarize one sword Web probe and check post-fight release."""
import json
from pathlib import Path
import re
from statistics import median
import sys

text = Path(sys.argv[1]).read_text()
if "CPU DONE" not in text or "FAIL" in text or "ERROR" in text:
    raise ValueError("incomplete or failed launch")
mem = {key: int(n) for key, n in re.findall(r"CPU MEM (\w+) textures=(\d+)", text)}
print("texture bytes above baseline", {k: v - mem["before"] for k, v in mem.items()})
print("block, median sync ms, median draw interval ms, max draw interval ms")
for row in re.findall(r"^CPU DATA (.*)$", text, re.M):
    name, sync, gaps, shown = json.loads(row)
    if name == "load":
        print("preload sync ms", sync)
    print(name, round(median(sync), 1), round(median(gaps), 1), max(gaps))
if "CPU retained false" not in text:
    raise ValueError("last texture is still referenced")
