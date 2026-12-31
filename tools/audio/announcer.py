#!/usr/bin/env python3
"""The announcer in the arena (Stephen, December 31: like the big fighting games, our own
voice; his word on the echo: "tone down the reverb a bit"). announcer.py <in> <out.ogg|wav> [semitones down] : deeper, pressed, warm, big hall."""
import sys, subprocess, numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
SR = 44100; src, out = sys.argv[1:3]; down = float(sys.argv[3]) if len(sys.argv) > 3 else 1.5; k = 2 ** (-down / 12)
raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', src, '-af', f'aresample={SR},asetrate={round(SR * k)},aresample={SR},atempo={1 / k:.5f}', '-ac', '1', '-f', 'f32le', '-'], capture_output=True, check=True).stdout
x = np.frombuffer(raw, '<f4').astype(float); on = np.where(np.abs(x) > .02 * np.abs(x).max())[0]; x = x[max(0, on[0] - 400):on[-1] + 4000]
band = lambda y, a, b: sosfilt(butter(2, [a, b], 'band', fs=SR, output='sos'), y); low = lambda y, c: sosfilt(butter(2, c, fs=SR, output='sos'), y)
x = x / np.abs(x).max(); x = x + .55 * band(x, 90, 210) + .35 * band(x, 2200, 4800)
# pressed: loud and quiet parts move together
e = np.sqrt(low(x ** 2, 14).clip(1e-9)); g = np.minimum(1, (e / .16).clip(1e-3) ** -.55); x = np.tanh(1.5 * x * g) * .8
# the hall: two hard walls, then a long dark tail
n = int(1.9 * SR); t = np.arange(n) / SR; rng = np.random.default_rng(5); wet = []
for side in (0, 1):
    ir = rng.normal(size=n) * np.exp(-t / .24) * np.minimum(1, t / .02); ir = low(ir, 3400) + .4 * low(ir, 900); ir /= np.sqrt((ir ** 2).sum()); w = np.zeros(n)
    for d, a in (((.047, .16), (.121, .09)) if side == 0 else ((.059, .15), (.137, .08))): w[int(d * SR)] += a
    late = np.zeros(n); q = int(.03 * SR); late[q:] = ir[:-q] * .15; wet.append(fftconvolve(x, w + late))
y = np.stack(wet, 1); y[:len(x)] += x[:, None] * .92; y /= np.abs(y).max() / .89; f = int(.05 * SR); y[-f:] *= np.linspace(1, 0, f)[:, None]
subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-'] + (['-c:a', 'libvorbis', '-q:a', '5'] if out.endswith('ogg') else []) + [out], input=y.astype('<f4').tobytes(), check=True)
