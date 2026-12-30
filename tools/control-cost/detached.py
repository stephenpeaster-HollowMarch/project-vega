"""Standalone Linux Chromium repeat test. Only sample OS PSS on game log markers."""
import json
import os
import re
import subprocess
import sys
import tempfile
import signal
from pathlib import Path
from urllib.parse import unquote

import psutil


def memory(pid):
    root = psutil.Process(pid)
    groups = {}
    for process in [root, *root.children(recursive=True)]:
        args = process.cmdline()
        kind = next((s[7:] for s in args if s.startswith('--type=')), 'browser')
        data = Path(f'/proc/{process.pid}/smaps_rollup').read_text()
        kib = int(re.search(r'^Pss:\s+(\d+)', data, re.M)[1])
        groups[kind] = groups.get(kind, 0) + kib
    if not {'renderer', 'gpu-process'} <= groups.keys():
        raise RuntimeError('Missing browser process')
    return groups


def stalled(signum, frame):
    raise TimeoutError('No progress')


def monitor(proc):
    signal.signal(signal.SIGALRM, stalled)
    signal.alarm(150)
    for line in proc.stderr:
        if 'CONSOLE' not in line:
            continue
        if 'ERROR' in line or 'Uncaught' in line:
            raise RuntimeError(line)
        match = re.search(r'BBCHECK ([^" ]+)', line)
        if match:
            row = json.loads(unquote(match[1]))
            groups = memory(proc.pid)
            print(json.dumps(dict(row, byType=groups, pss=sum(groups.values()))), flush=True)
            signal.alarm(150)
        elif 'BB' in line:
            print(line.strip(), file=sys.stderr)
            if 'BBEND memory' in line:
                return
    raise RuntimeError('Chromium stopped before final menu')


with tempfile.TemporaryDirectory() as profile:
    args = [os.environ['CHROMIUM'], '--headless=new', '--enable-unsafe-swiftshader',
            '--disable-background-networking', '--no-first-run', '--disable-extensions',
            '--enable-logging=stderr', '--autoplay-policy=no-user-gesture-required',
            '--window-size=540,720', '--user-data-dir=' + profile, sys.argv[1]]
    with subprocess.Popen(args, stderr=subprocess.PIPE, text=True) as browser:
        try:
            monitor(browser)
        finally:
            signal.alarm(0)
            browser.terminate()
            browser.wait(timeout=15)
