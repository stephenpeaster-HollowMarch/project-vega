#!/usr/bin/env python3
"""The end of Vega's film: from picture 565 on the soldiers behind her jumped from one place to another, six times (Stephen, number 113).
She keeps every one of her own pictures. Only what is BEHIND her stays the last calm picture. calm_end.py <film in> <film out> [preview.jpg]"""
import subprocess, sys
import cv2, numpy as np
W, H, LAST = 720, 1280, 564
a, b = sys.argv[1:3]
r = subprocess.Popen(['ffmpeg', '-v', 'error', '-i', a, '-f', 'rawvideo', '-pix_fmt', 'bgr24', '-'], stdout=subprocess.PIPE)
w = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'bgr24', '-s', f'{W}x{H}', '-r', '24', '-i', '-', '-i', a, '-map', '0:v', '-map', '1:a', '-c:a', 'copy', '-vf', 'scale=out_color_matrix=bt709:out_range=tv', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-c:v', 'libx264', '-preset', 'medium', '-crf', '20', '-pix_fmt', 'yuv420p', '-g', '48', '-movflags', '+faststart', '-f', 'mp4', b], stdin=subprocess.PIPE)
def her(f, near):
    """Her outline. near: the outline of the picture before, she never moves far."""
    s = cv2.resize(f, (W // 2, H // 2), interpolation=cv2.INTER_AREA); hsv = cv2.cvtColor(s, cv2.COLOR_BGR2HSV)
    blue = ((hsv[..., 0] > 95) & (hsv[..., 0] < 128) & (hsv[..., 1] > 110)).astype(np.uint8)
    m = np.full(s.shape[:2], cv2.GC_PR_BGD, np.uint8)
    if near is None:
        m[:, 50:330] = cv2.GC_PR_FGD; m[:60] = cv2.GC_BGD; m[330:600, 95:150] = cv2.GC_FGD; m[520:, 85:170] = cv2.GC_FGD; m[130:180, 90:120] = cv2.GC_FGD
    else:
        n = cv2.resize(near, (W // 2, H // 2)) > 127; m[:] = cv2.GC_BGD
        m[cv2.dilate(n.astype(np.uint8), np.ones((13, 13))) > 0] = cv2.GC_PR_BGD; m[n] = cv2.GC_PR_FGD; m[cv2.erode(n.astype(np.uint8), np.ones((15, 15))) > 0] = cv2.GC_FGD
    m[(blue > 0) & (m != cv2.GC_FGD)] = cv2.GC_BGD
    if near is None: m[:190, :76][m[:190, :76] == cv2.GC_PR_FGD] = cv2.GC_PR_BGD
    cv2.grabCut(s, m, None, np.zeros((1, 65)), np.zeros((1, 65)), 4, cv2.GC_INIT_WITH_MASK)
    o = ((m == cv2.GC_FGD) | (m == cv2.GC_PR_FGD)).astype(np.uint8); o = cv2.morphologyEx(o, cv2.MORPH_OPEN, np.ones((3, 3)))
    k, lab, st, _ = cv2.connectedComponentsWithStats(o); o = (lab == 1 + np.argmax(st[1:, 4])).astype(np.uint8) * 255
    return cv2.resize(o, (W, H), interpolation=cv2.INTER_LINEAR)
n, size, near, show = 0, W * H * 3, None, []
while True:
    raw = r.stdout.read(size)
    if len(raw) < size: break
    if n >= LAST:
        f = np.frombuffer(raw, np.uint8).reshape(H, W, 3)
        near = her(f, near)
        if n == LAST:
            behind = f.copy() # the fine tips of her hair stay in it, she moves too little for a double edge
        else:
            m = cv2.GaussianBlur(cv2.erode(near, np.ones((3, 3))).astype(np.float32) / 255, (0, 0), 1.1)[..., None]
            out = (f * m + behind * (1 - m)).clip(0, 255).astype(np.uint8); raw = out.tobytes()
        if n in (564, 566, 576, 586, 595): show.append((np.frombuffer(raw, np.uint8).reshape(H, W, 3), near))
    w.stdin.write(raw); n += 1
w.stdin.close(); w.wait(); print(n, 'pictures')
if len(sys.argv) > 3: cv2.imwrite(sys.argv[3], np.vstack([np.hstack([p for p, _ in show]), cv2.cvtColor(np.hstack([m for _, m in show]), cv2.COLOR_GRAY2BGR)]))
