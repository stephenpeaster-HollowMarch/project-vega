#!/usr/bin/env python3
"""Puts one drawing that was finished alone back on its sheet. Only where it really differs:
the rest of the sheet keeps its own pixels. put_back.py <sheet> <drawing> x0 y0 x1 y1 [low: only above this y]"""
import sys, cv2, numpy as np
f, g = sys.argv[1:3]; x0, y0, x1, y1 = map(int, sys.argv[3:7]); low = int(sys.argv[7]) if len(sys.argv) > 7 else y1
a = cv2.imread(f).astype(np.float32); w, h = x1 - x0, y1 - y0; s = max(w, h); d = cv2.resize(cv2.imread(g), (s, s), interpolation=cv2.INTER_AREA).astype(np.float32)[(s - h) // 2:(s - h) // 2 + h, (s - w) // 2:(s - w) // 2 + w]; b = a[y0:y1, x0:x1]
gb, gd = [cv2.cvtColor(v.astype(np.uint8), cv2.COLOR_BGR2GRAY).astype(np.float32) for v in (b, d)]; (dx, dy), _ = cv2.phaseCorrelate(gd, gb); d = cv2.warpAffine(d, np.float32([[1, 0, dx], [0, 1, dy]]), (w, h), borderMode=cv2.BORDER_REPLICATE)
diff = np.abs(cv2.GaussianBlur(d, (0, 0), 2) - cv2.GaussianBlur(b, (0, 0), 2)).max(2) > 16; m = cv2.morphologyEx(diff.astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); m = cv2.morphologyEx(cv2.dilate(m, np.ones((15, 15), np.uint8)), cv2.MORPH_CLOSE, np.ones((25, 25), np.uint8)); m[low - y0:] = 0
m = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 2.5)[..., None]; a[y0:y1, x0:x1] = b * (1 - m) + d * m; cv2.imwrite(f, a.clip(0, 255).astype(np.uint8), [1, 95]); print(f, 'moved %.2f %.2f, share %.2f' % (dx, dy, m.mean()))
