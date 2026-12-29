"""Verify a synthetic full-run trace and negative cases in an imported stage."""
import base64
import json
from pathlib import Path
import subprocess
import sys
import tempfile


def check(stage, source):
    record = json.loads(source.read_text())
    state = record["state"]
    taps = base64.b64decode(state["taps"], validate=True)
    first = next(i for i, tap in enumerate(taps) if tap)
    with tempfile.TemporaryDirectory() as folder:
        path = Path(folder) / "trace.json"
        for name, payload, status, message in [
            ("original", taps, 0, "Matched "),
            ("truncated", taps[:-1], 2, "Invalid tap trace"),
            ("missing foe", taps[:first] + b"\xff" + taps[first+1:], 2, "Invalid tap target"),
            ("dropped tap", taps[:first] + b"\0" + taps[first+1:], 2, "Invalid tap target"),
        ]:
            state["taps"] = base64.b64encode(payload).decode()
            path.write_text(json.dumps(record))
            result = subprocess.run(
                ["godot", "--headless", "--path", stage, "-s", "tests/replay.gd", "--", path],
                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=30,
            )
            if result.returncode != status or message not in result.stdout:
                raise RuntimeError(f"{name} failed: {result.stdout}")
            print(name, "passed")


if __name__ == "__main__":
    check(Path(sys.argv[1]), Path(sys.argv[2]))
