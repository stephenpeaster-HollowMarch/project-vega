#!/usr/bin/env python3
"""The announcer names the power-up she walks through (Stephen, January 1, 204). announcer_names.py <recording of the eight names, in the order of NAMES>
Cut in the silences, through the same hall as his other lines, as loud as "Not enough coins!"."""
import os, subprocess, sys, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); A = HERE + '/../../assets/audio/'; SR = 44100
NAMES = ['barricade', 'spread', 'orbital', 'armor', 'breaker', 'reinforce', 'overcharge', 'traps'] # the order of Powers.LIST
def rd(p): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', p, '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True).stdout, '<f4').astype(float)
def loud(x): h = 2205; return np.sqrt(np.convolve(x ** 2, np.ones(h) / h, 'same')).max()
x = rd(sys.argv[1]); h = 882; e = np.sqrt(np.convolve(x ** 2, np.ones(h) / h, 'same')); on = np.where(e > .03 * e.max())[0]; gap = np.where(np.diff(on) > .28 * SR)[0]
parts = list(zip(np.r_[on[0], on[gap + 1]], np.r_[on[gap], on[-1]])); assert len(parts) == len(NAMES), parts
want = loud(rd(A + 'a_broke.ogg'))
for n, (a, b) in zip(NAMES, parts):
    w = x[max(0, a - 700):b + 2600].copy(); f = 220; w[:f] *= np.linspace(0, 1, f); w[-f * 3:] *= np.linspace(1, 0, f * 3); w.astype('<f4').tofile('w.f32')
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', 'w.f32', 'w.wav'], check=True)
    subprocess.run([sys.executable, HERE + '/announcer.py', 'w.wav', 'o.wav', '3.5'], check=True); y = rd('o.wav'); keep = min(len(y) / SR, len(w) / SR + .75)
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', 'o.wav', '-af', f'volume={want / loud(y):.3f},alimiter=limit=0.95,atrim=0:{keep:.2f},afade=t=out:st={keep - .5:.2f}:d=0.5', '-ac', '1', '-c:a', 'libvorbis', '-q:a', '4', A + 'p_' + n + '.ogg'], check=True)
    z = rd(A + 'p_' + n + '.ogg'); print(n, round(len(z) / SR, 2), 's loud', round(loud(z) / want, 2), os.path.getsize(A + 'p_' + n + '.ogg'))
