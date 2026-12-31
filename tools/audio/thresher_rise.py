#!/usr/bin/env python3
"""The last boss comes out (Stephen, December 31: "menacing sounds from the boss as it comes out
during the silence between tracks"). Growl and furnace from the start, heavy steps, and the
roar that swells until fight and music break in at 4.5 seconds."""
import numpy as np, subprocess
from scipy.signal import butter, sosfilt
SR = 44100; D = 'tools/audio/mix/rise/'; END = 4.5
def rd(n):
    x = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', D + n, '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, '<f4').astype(float); on = np.where(np.abs(x) > .02 * np.abs(x).max())[0]; return x[on[0]:] / np.abs(x).max()
y = np.zeros(int(5.3 * SR)); t = np.arange(len(y)) / SR
def put(x, at, g, fade=.3): i = int(at * SR); x = x[:len(y) - i].copy(); n = min(len(x), int(fade * SR)); x[-n:] *= np.linspace(1, 0, n); y[i:i + len(x)] += x * g
g, r, s = rd('g.mp3'), rd('r.mp3'), rd('s.mp3'); put(g, 0, .75, 1.2); put(s, .35, .8, .8); lead = np.abs(r); peak = np.argmax(np.convolve(lead, np.ones(4410) / 4410, 'same')) / SR; at = float(np.clip(3.3 - peak, 1.2, 2.6)); put(r, at, .95, .5)
sub = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((36, .5), (41.5, .3))) * np.clip(t / 3.6, 0, 1) ** 1.6 * np.clip((END + .25 - t) / .3, 0, 1); y += sub * .55
y *= np.clip((5.25 - t) / .55, 0, 1); y = np.tanh(1.25 * y); y /= np.abs(y).max() / .9
print('roar at %.2f' % at, 'peaks', [round(float(np.sqrt((y[int(k * SR):int((k + .5) * SR)] ** 2).mean())), 2) for k in np.arange(0, 5, .5)])
subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '4', 'assets/audio/thresher_rise.ogg'], input=y.astype('<f4').tobytes(), check=True)
