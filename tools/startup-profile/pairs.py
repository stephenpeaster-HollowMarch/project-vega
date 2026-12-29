"""Compare isolated cold browser launches in alternating order."""
import argparse
import json
from pathlib import Path
import statistics
import subprocess

RUNNER = Path(__file__).with_name("run.cjs")


def sample(directory):
    log = subprocess.check_output(["node", str(RUNNER), str(directory)], text=True)
    marks = {}
    for line in log.splitlines():
        if line.startswith("CPU "):
            key, value = line[4:].rsplit(maxsplit=1)
            if key in marks:
                raise ValueError(f"Duplicate timing: {key}")
            marks[key] = int(value)
    stages = ["ready", "loaded", "created", "attached", "initialized", "main_start", "main_end",
              "title_start", "title_end", "menu", "bridge"]
    if any(marks[a] > marks[b] for a, b in zip(stages, stages[1:])):
        raise ValueError(f"Out of order: {marks}")
    return {
        "load": marks["loaded"] - marks["ready"],
        "create": marks["created"] - marks["loaded"],
        "attach": marks["attached"] - marks["created"],
        "rigs": (marks["feet_us"] + marks["nyx_feet_us"]) / 1000,
        "remaining_setup": marks["initialized"] - marks["attached"],
        "pre_draw": marks["main_start"] - marks["initialized"],
        "main_draw": marks["main_end"] - marks["main_start"],
        "play_load": marks["play_ms"],
        "scene_load": marks["scene_ms"],
        "title_draw": marks["title_end"] - marks["title_start"],
        "after_title": marks["menu"] - marks["title_end"],
        "first_draw": marks["menu"] - marks["initialized"],
        "ready_to_menu": marks["menu"] - marks["ready"],
        "second_frame": marks["bridge"] - marks["menu"],
        "deploy": marks["DONE deploy ms"],
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline", type=Path)
    parser.add_argument("candidate", type=Path)
    parser.add_argument("--pairs", type=int, default=4)
    args = parser.parse_args()
    if args.pairs < 2 or args.pairs % 2:
        parser.error("Use an even number of pairs for balanced order")
    if args.baseline.resolve() == args.candidate.resolve():
        parser.error("Specify two distinct Web exports")
    results = []
    for i in range(args.pairs):
        pair = {}
        for key in (["baseline", "candidate"] if i % 2 == 0 else ["candidate", "baseline"]):
            pair[key] = sample(getattr(args, key))
            print(json.dumps({"pair": i + 1, key: pair[key]}), flush=True)
        results.append(pair)
    for metric in results[0]["baseline"]:
        old = [p["baseline"][metric] for p in results]
        new = [p["candidate"][metric] for p in results]
        delta = [y - x for x, y in zip(old, new)]
        print(f"{metric} median ms {statistics.median(old):.2f} -> {statistics.median(new):.2f}"
              f" paired delta {statistics.median(delta):+.2f}")


if __name__ == "__main__":
    main()
