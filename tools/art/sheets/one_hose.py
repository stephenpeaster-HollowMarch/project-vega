#!/usr/bin/env python3
"""December 31: the heavy laser has ONE hose to the backpack. Both back views showed a second
one on the picture's left. It goes, and arm, gap and barrel behind it are filled in."""
import cv2, numpy as np
R = 'art/sheets/heavy-laser.jpg'; a = cv2.imread(R); Z = 4
def view(x0, y0, hose, arm, stub, grey_x, swatch):
    c = cv2.resize(a[y0:y0 + 190, x0:x0 + 130], None, fx=Z, fy=Z, interpolation=cv2.INTER_CUBIC); k = Z / 2.98
    P = lambda l: (np.array(l, float) * k).astype(np.int32)
    m = np.zeros(c.shape[:2], np.uint8); cv2.fillPoly(m, [P(hose)], 1); m = cv2.dilate(m, np.ones((int(15 * k), int(15 * k)), np.uint8)); m[:int(stub[0][1] * k)] = 0; am = np.zeros_like(m); cv2.fillPoly(am, [P(arm)], 1); bg = np.median(c[int(300 * k):int(340 * k), 2:20].reshape(-1, 3), 0); o = c.astype(float); gx = int(grey_x * k); q = [int(v * k) for v in swatch]; flat = np.minimum(np.median(c[q[1]:q[3], q[0]:q[2]].reshape(-1, 3), 0) * (1.12 if x0 < 2000 else 1.5), 215)
    for y in range(m.shape[0]):
        xs = np.where(m[y])[0]
        if not len(xs): continue
        l, r = xs[0], xs[-1]
        for x in xs:
            if am[y, x]:
                o[y, x] = flat * (1.06 - .16 * (y / (400 * k)))
            elif y > 425 * k: o[y, x] = c[y, gx - 6:gx].mean(0)
            else: o[y, x] = bg
    o = o.astype(np.uint8); edge = np.zeros_like(m); cv2.polylines(edge, [P(arm[1:-1])], False, 1, max(2, int(5 * k)), cv2.LINE_AA); o[(edge > 0) & (m > 0)] = (60, 40, 30)
    cv2.line(o, tuple(P([stub[0]])[0]), tuple(P([stub[1]])[0]), (28, 24, 24), int(7 * k), cv2.LINE_AA)
    a[y0:y0 + 190, x0:x0 + 130] = cv2.resize(o, (130, 190), interpolation=cv2.INTER_AREA)
view(1700, 330, [(158, 214), (246, 214), (236, 260), (222, 330), (214, 395), (232, 440), (262, 456), (300, 428), (306, 474), (268, 505), (222, 518), (180, 502), (156, 462), (152, 400), (160, 330), (166, 260)], [(150, 200), (150, 352), (214, 388), (268, 414), (320, 330), (300, 200)], ((160, 212), (244, 212)), 140, (240, 240, 285, 320))
view(2190, 330, [(300, 226), (384, 226), (378, 290), (356, 350), (334, 410), (342, 446), (384, 452), (388, 478), (350, 516), (306, 520), (274, 490), (266, 440), (278, 370), (302, 300)], [(270, 200), (270, 380), (330, 410), (366, 420), (420, 330), (384, 200)], ((302, 224), (382, 224)), 256, (170, 290, 235, 325))
cv2.imwrite(R, a, [1, 95])
