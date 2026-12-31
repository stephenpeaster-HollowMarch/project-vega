#!/usr/bin/env python3
"""The last boss walks out of the gate (Stephen, December 31: "menacing sounds from the boss as it
comes out during the silence between tracks", "somewhat slow, menacing, and deliberate"). Growl and
furnace in the dark, one thud for every foot that comes down, louder as he nears, then the roar
until fight and music break in at 6 seconds. STEPS as in src/tunes.gd."""
import numpy as np, subprocess
from scipy.signal import butter, sosfilt
SR = 44100; D = 'tools/audio/mix/rise/'; END = 6.0; STEPS = (.75, 1.65, 2.55, 3.45, 4.35)
def rd(n):
    x = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', D + n, '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, '<f4').astype(float); on = np.where(np.abs(x) > .02 * np.abs(x).max())[0]; return x[on[0]:] / np.abs(x).max()
y = np.zeros(int(6.9 * SR)); t = np.arange(len(y)) / SR
def put(x, at, g, fade=.3): i = int(at * SR); x = x[:len(y) - i].copy(); n = min(len(x), int(fade * SR)); x[-n:] *= np.linspace(1, 0, n); y[i:i + len(x)] += x * g
g, r, s = rd('g.mp3'), rd('r.mp3'), rd('s.mp3'); put(g, 0, .62, 1.2); put(g[int(.2 * SR):], 2.9, .45, 1.2)
foot = s[int(.67 * SR):int(1.5 * SR)].copy(); foot[:220] *= np.linspace(0, 1, 220); hit = np.argmax(np.abs(foot)) / SR; tk = np.arange(int(.7 * SR)) / SR
thud = np.sin(2 * np.pi * (34 * tk + 26 * (1 - np.exp(-tk * 14)) / 14)) * np.exp(-tk * 6.5)
for n, at in enumerate(STEPS): put(foot, max(0, at - hit), .55 + .11 * n, .4); put(thud, at, .55 + .12 * n, .2)
at = STEPS[-1] + .2; put(r, at, 1.0, .9)
sub = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((36, .5), (41.5, .3))) * np.clip(t / 5, 0, 1) ** 1.4 * np.clip((END + .25 - t) / .3, 0, 1); y += sub * .4
y *= np.clip((6.85 - t) / .8, 0, 1); y = np.tanh(1.25 * y); y /= np.abs(y).max() / .9
print('roar at %.2f' % at, 'peaks', [round(float(np.sqrt((y[int(k * SR):int((k + .5) * SR)] ** 2).mean())), 2) for k in np.arange(0, 6.5, .5)])
subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '4', 'assets/audio/thresher_rise.ogg'], input=y.astype('<f4').tobytes(), check=True)
