"""Compare a worker startup with a matched yield and an ordinary startup."""
import re
import sys
from pathlib import Path


def sample(path, mode):
    text = Path(path).read_text()
    rows = re.findall(r"^CPU DONE (\w+) (.*)$", text, re.MULTILINE)
    if len(rows) != 1 or rows[0][0] != mode or "CPU FAIL" in text or "ERROR" in text:
        raise ValueError(f"Expected one successful {mode} launch in {path}")
    data = {k: int(v) for k, v in re.findall(r"(\w+)=(\d+)", rows[0][1])}
    times = [data[key] for key in ("pack", "entry", "construct", "loaded", "draw")]
    if times != sorted(times):
        raise ValueError(f"Non-monotonic timing in {path}")
    return data


def compare(worker, control, baseline):
    trial = sample(worker, "worker")
    held = sample(control, "control")
    normal = sample(baseline, "baseline")
    if trial["frames"] != held["frames"] or normal["frames"] != 0:
        raise ValueError("Mismatched frame counts")
    print(f'{trial["frames"]} yields. Worker minus reference in ms, negative means faster.')
    for label, ref in (("control", held), ("baseline", normal)):
        print(label, end="")
        for start, end in (("entry", "construct"), ("construct", "loaded"),
                           ("entry", "loaded"), ("entry", "draw"), ("pack", "draw")):
            delta = (trial[end] - trial[start]) - (ref[end] - ref[start])
            print(f"  {start}-{end} {delta:+d}", end="")
        print()


if __name__ == "__main__":
    compare(*sys.argv[1:])
