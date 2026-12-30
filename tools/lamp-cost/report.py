"""Compare synchronized Wave 2 readbacks in balanced blocks."""
import json
from pathlib import Path
from statistics import median
import sys

CASES = ("zero", "four", "eight", "crowd", "troop", "goods", "film", "barrier")


def read(path):
    lines = Path(path).read_text().splitlines()
    if lines.count("CPU DONE") != 1 or any("ERROR" in line or "CPU FAIL" in line for line in lines):
        raise ValueError(f"Failed or incomplete probe: {path}")

    def rows(name):
        prefix = f"CPU {name} "
        return [json.loads(s[len(prefix):]) for s in lines if s.startswith(prefix)]

    counts, = rows("fixture")
    pixels, = rows("pixels")
    blocks = rows("block")
    if counts != [2048, 24, 2, 20, True] or len(blocks) != 12:
        raise ValueError(f"Unexpected fixture or sample count: {path}")
    if set(pixels) != set(CASES) or len(set(pixels.values())) != len(CASES):
        raise ValueError("Lighting cases must all produce distinct frames")
    for block in blocks:
        if set(block) != set(CASES) or min(block.values()) <= 0:
            raise ValueError(f"Invalid timing: {path}")
    return pixels, blocks


def report(paths):
    if not paths:
        raise ValueError("Supply browser logs")
    reference = None
    for path in paths:
        pixels, blocks = read(path)
        if reference and pixels != reference:
            raise ValueError(f"Different rendered states: {path}")
        reference = pixels
        print(path, "median ms / paired change vs zero ms / paired MAD ms / slower blocks")
        for key in CASES:
            values = [b[key] / 1000 for b in blocks]
            delta = [(b[key] - b["zero"]) / 1000 for b in blocks]
            center = median(delta)
            mad = median(abs(d - center) for d in delta)
            print(key, round(median(values), 2), round(center, 2), round(mad, 2),
                  sum(d > 0 for d in delta))


if __name__ == "__main__":
    report(sys.argv[1:])
