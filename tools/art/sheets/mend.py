#!/usr/bin/env python3
"""December 31: the wasp's far arm in the fourth large view, taken from the fifth, and Nyx's
sheet without ruler lines, with the pair of small poses whole. mend.py <pose-nyx-pair.jpg>"""
import cv2, sys, numpy as np
R = 'art/sheets/'; K = 2720 / 1900.
def ink(a, t=14): bg = np.median(a[1500:1526, 1200:1800].reshape(-1, 3), 0); return np.abs(cv2.medianBlur(a, 3).astype(int) - bg).max(2) > t, bg
if 1:
    a = cv2.imread(R + 'wasp.jpg'); m, bg = ink(a)
    pts = (np.array([(1488, 455), (1488, 330), (1505, 238), (1528, 232), (1570, 250), (1592, 268), (1572, 330), (1540, 366), (1500, 452)]) * K).astype(np.int32)
    poly = np.zeros(m.shape, np.uint8); cv2.fillPoly(poly, [pts], 1); arm = (poly > 0) & m
    dx, dy = int(-342 * K), int(5 * K); M = np.float32([[1, 0, dx], [0, 1, dy]]); moved = cv2.warpAffine(a, M, (a.shape[1], a.shape[0])); mm = cv2.warpAffine(arm.astype(np.uint8), M, (a.shape[1], a.shape[0])) > 0
    # What stands in front of the arm stays: abdomen, body, legs, wing. The faded arm goes.
    x0, x1, y0, y1 = [int(v * K) for v in (1186, 1262, 259, 322)]; hsv = cv2.cvtColor(a, cv2.COLOR_BGR2HSV); front = m.copy(); fade = np.zeros_like(m)
    belly = np.zeros(m.shape, np.uint8); cv2.fillPoly(belly, [(np.array([(1262, 285), (1235, 290), (1212, 315), (1196, 360), (1192, 400), (1198, 440), (1330, 440), (1330, 285)]) * K).astype(np.int32)], 1)
    f8 = np.zeros(m.shape, np.uint8); cv2.fillPoly(f8, [(np.array([(1184, 236), (1209, 236), (1213, 262), (1262, 264), (1262, 324), (1184, 324)]) * K).astype(np.int32)], 1); fade = f8 > 0; fade &= belly == 0; a[fade & m] = bg; front[fade] = False
    front = cv2.erode(front.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0; put = mm & ~front; a[put] = moved[put]; cv2.imwrite(R + 'wasp.jpg', a, [1, 95])
a = cv2.imread(R + 'nyx.jpg'); m, bg = ink(a, 9)
for y in (int((698 - 642) * K), int((1354 - 642) * K)):
    for yy in range(y - 9, y + 10):
        row = a[yy].astype(int); up, dn = a[max(0, yy - 14)].astype(int), a[yy + 14].astype(int); u, d_ = np.abs(up - bg).max(1) < 9, np.abs(dn - bg).max(1) < 9; faint = np.abs(row - bg).max(1) < 60; a[yy][u & d_] = ((up + dn) // 2)[u & d_]; a[yy][faint & u & ~d_] = up[faint & u & ~d_]; a[yy][faint & d_ & ~u] = dn[faint & d_ & ~u]
bgp = np.median(a[1500:1526, 1000:1500].reshape(-1, 3), 0)
mm2, _ = ink(a, 11); k, lab = cv2.connectedComponents(cv2.morphologyEx(mm2.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8))); mine = cv2.dilate((lab == np.bincount(lab[1150:1300, 90:140][mm2[1150:1300, 90:140]]).argmax()).astype(np.uint8), np.ones((5, 5), np.uint8)) > 0; box = np.zeros_like(mine); box[1085:1526, 180:946] = 1; a[box & ~mine] = bgp
p = cv2.imread(sys.argv[1]); d = np.abs(p.astype(float) - np.median(p[:12].reshape(-1, 3), 0)).max(2) > 22; ys, xs = np.where(d); q = p[ys.min():ys.max() + 1, xs.min():xs.max() + 1].astype(np.float32) * (bgp / np.median(p[:12].reshape(-1, 3), 0)); q = cv2.resize(q, None, fx=372. / q.shape[0], fy=372. / q.shape[0], interpolation=cv2.INTER_AREA)
h, w = q.shape[:2]; X, Y = 500, 1500 - h; a[Y:Y + h, X:X + w] = np.clip(np.where((np.abs(q - bgp).max(2) > 5)[..., None], q, a[Y:Y + h, X:X + w]), 0, 255); cv2.imwrite(R + 'nyx.jpg', a, [1, 95]); print(X, X + w)
