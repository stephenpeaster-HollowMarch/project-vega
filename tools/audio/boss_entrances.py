#!/usr/bin/env python3
"""Every boss comes out of the gate to his own sounds only (Stephen, December 31: "menacing
sounds from the boss as it comes out during the silence between tracks", "Every boss should have
a similar dramatic entrance"). Six seconds, then fight and music break in. STEPS as in src/tunes.gd.
Thresher: growl and furnace, five thuds, a roar. Dreadnought: he boots up in the dark, four steps
of a colossus, a blast of his horn. Queen: wings that come nearer out of the tunnel, then a shriek."""
import numpy as np, subprocess
from scipy.signal import butter, sosfilt
SR = 44100; D = 'tools/audio/mix/entrances/'; END = 6.0
STEPS = ((.95, 2.05, 3.15, 4.25), (1.1, 3.3, 4.2), (.75, 1.65, 2.55, 3.45, 4.35))
def rd(n):
    x = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', D + n + '.mp3', '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, '<f4').astype(float); on = np.where(np.abs(x) > .02 * np.abs(x).max())[0]; return x[on[0]:] / np.abs(x).max()
t = np.arange(int(6.9 * SR)) / SR; tk = np.arange(int(.7 * SR)) / SR
def put(y, x, at, g, fade=.3, rise=0.0):
    i = int(at * SR); x = x[:len(y) - i].copy(); n = min(len(x), int(fade * SR)); x[-n:] *= np.linspace(1, 0, n)
    if rise: k = min(len(x), int(rise * SR)); x[:k] *= np.linspace(0, 1, k)
    y[i:i + len(x)] += x * g
def thud(f): return np.sin(2 * np.pi * (f * tk + 26 * (1 - np.exp(-tk * 14)) / 14)) * np.exp(-tk * 6.5)
def steps(y, foot, at, low, g):
    hit = np.argmax(np.abs(foot)) / SR
    for n, a in enumerate(at): put(y, foot, max(0, a - hit), g + .11 * n, .4); put(y, thud(low), a, g + .12 * n, .2)
def sub(y, f1, f2, g): y += sum(np.sin(2 * np.pi * f * t) * a for f, a in ((f1, .5), (f2, .3))) * np.clip(t / 5, 0, 1) ** 1.4 * np.clip((END + .25 - t) / .3, 0, 1) * g
def save(y, name):
    y = y * np.clip((6.85 - t) / .8, 0, 1); y = np.tanh(1.25 * y); y /= np.abs(y).max() / .9
    print(name, [round(float(np.sqrt((y[int(k * SR):int((k + .5) * SR)] ** 2).mean())), 2) for k in np.arange(0, 6.5, .5)])
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '4', 'assets/audio/%s.ogg' % name], input=y.astype('<f4').tobytes(), check=True)
# the Dreadnought
y = np.zeros(len(t)); put(y, rd('boot'), 0, .62, 1.4, .25); foot = rd('foot'); foot = foot[:int(1.0 * SR)]; steps(y, foot, STEPS[0], 30, .58); put(y, rd('horn'), STEPS[0][-1] + .25, 1.0, .9); sub(y, 32, 38.5, .45); save(y, 'dread_rise')
# the Queen
y = np.zeros(len(t)); w = rd('wings'); near = np.interp(t[:len(w)], (0, 1.1, 3.1, 3.3, 4.2, 5.5), (.18, .45, .95, .55, 1.0, .45)); put(y, w * near, 0, .85, .8, .5)
put(y, rd('shriek'), STEPS[1][2] - .05, 1.0, .9); whoosh = np.random.default_rng(3).normal(size=int(1.0 * SR)); u = np.linspace(0, 1, len(whoosh)); whoosh = sosfilt(butter(2, [300, 2600], 'band', fs=SR, output='sos'), whoosh) * np.sin(np.pi * u) ** 2; put(y, whoosh / np.abs(whoosh).max(), STEPS[1][1], .55); sub(y, 46, 51, .35); save(y, 'queen_rise')
# the Thresher
y = np.zeros(len(t)); g, r, s = rd('g'), rd('r'), rd('s'); put(y, g, 0, .62, 1.2); put(y, g[int(.2 * SR):], 2.9, .45, 1.2); foot = s[int(.67 * SR):int(1.5 * SR)].copy(); foot[:220] *= np.linspace(0, 1, 220)
steps(y, foot, STEPS[2], 34, .55); put(y, r, STEPS[2][-1] + .2, 1.0, .9); sub(y, 36, 41.5, .4); save(y, 'thresher_rise')
