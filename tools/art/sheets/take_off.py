#!/usr/bin/env python3
"""Takes small drawings with a visible fault off the sheets (December 31): a reference
must not show anything that is wrong. Better five right poses than six with one wrong.
A drawing goes as a whole: every connected piece that lies mostly inside the box."""
import cv2, numpy as np
OFF = {'soldier': [(2440, 1025, 2690, 1255), (545, 1255, 830, 1520)], 'heavy-laser': [(2425, 1255, 2690, 1505), (600, 990, 840, 1250), (100, 1275, 310, 1515), (585, 1255, 830, 1515)], 'vega': [(75, 1262, 262, 1520), (468, 1255, 700, 1520)],
       'nyx': [(372, 1070, 598, 1525)], 'wasp': [(862, 1150, 1300, 1525)], 'brute': [(700, 1178, 1045, 1525)], 'hive-queen': [(422, 1150, 1188, 1525)],
       'thresher': [(668, 1200, 1000, 1525)], 'crawler': [(712, 1185, 1040, 1490), (1900, 1155, 2215, 1462)]}
WALL = {'nyx': [(384, 1070, 1525), (599, 1070, 1525)], 'hive-queen': [(1190, 1190, 1525)]}   # where two drawings touch
import sys
for n, boxes in OFF.items():
    if sys.argv[1:] and n not in sys.argv[1:]: continue
    p = 'art/sheets/%s.jpg' % n; a = cv2.imread(p); g = cv2.medianBlur(a, 5).astype(int); bg = np.median(a[1500:1526, 1200:1800].reshape(-1, 3), 0)
    ink = (np.abs(g - bg).max(2) > 11).astype(np.uint8); ink = cv2.morphologyEx(ink, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
    for x, y0, y1 in WALL.get(n, []): ink[y0:y1, x - 1:x + 1] = 0
    k, lab, st, mid = cv2.connectedComponentsWithStats(ink); gone = np.zeros(ink.shape, np.uint8)
    for i in range(1, k):
        x, y, w, h, area = st[i]
        for x0, y0, x1, y1 in boxes:
            inside = max(0, min(x + w, x1) - max(x, x0)) * max(0, min(y + h, y1) - max(y, y0))
            if inside > .60 * w * h: gone[lab == i] = 1
    gone = cv2.dilate(gone, np.ones((13, 13), np.uint8)); keep = np.zeros_like(gone); keep[(ink > 0) & (cv2.erode(gone, np.ones((13, 13), np.uint8)) == 0)] = 1; gone[keep > 0] = 0
    flat = np.broadcast_to(bg, a.shape).copy(); small = cv2.resize(np.where(ink[..., None] > 0, 0, a).astype(np.float32), None, fx=.05, fy=.05, interpolation=cv2.INTER_AREA); wt = cv2.resize((ink == 0).astype(np.float32), None, fx=.05, fy=.05, interpolation=cv2.INTER_AREA)
    s1, w1 = cv2.GaussianBlur(small, (0, 0), 6), cv2.GaussianBlur(wt, (0, 0), 6); paper = cv2.resize(s1 / np.maximum(w1, .05)[..., None], (a.shape[1], a.shape[0]), interpolation=cv2.INTER_CUBIC)
    a[gone > 0] = np.clip(paper, 0, 255).astype(np.uint8)[gone > 0]; cv2.imwrite(p, a, [1, 95]); print(n, int(gone.sum()))
