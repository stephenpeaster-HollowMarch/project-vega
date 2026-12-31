#!/usr/bin/env python3
"""The end of Vega's film: from picture 565 on the soldiers behind her jumped from one place to another, six times (Stephen, number 113).
The calm pictures just before it go on instead, back and forth, so she keeps winking and breathing. calm_end.py <film in> <film out>"""
import subprocess, sys
import numpy as np
W, H, LAST, LOW = 720, 1280, 564, 554
a, b = sys.argv[1:3]
r = subprocess.Popen(['ffmpeg', '-v', 'error', '-i', a, '-f', 'rawvideo', '-pix_fmt', 'yuv420p', '-'], stdout=subprocess.PIPE)
w = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'yuv420p', '-s', f'{W}x{H}', '-r', '24', '-i', '-', '-i', a, '-map', '0:v', '-map', '1:a', '-c:a', 'copy', '-c:v', 'libx264', '-preset', 'slow', '-crf', '21', '-pix_fmt', 'yuv420p', '-g', '48', '-movflags', '+faststart', '-f', 'mp4', b], stdin=subprocess.PIPE)
size, keep, n = W * H * 3 // 2, {}, 0
walk = list(range(LAST - 1, LOW - 1, -1)) + list(range(LOW + 1, LAST + 1))
while True:
    f = r.stdout.read(size)
    if len(f) < size: break
    if LOW <= n <= LAST: keep[n] = f
    w.stdin.write(f if n <= LAST else keep[walk[(n - LAST - 1) % len(walk)]]); n += 1
w.stdin.close(); w.wait(); print(n, 'pictures')
