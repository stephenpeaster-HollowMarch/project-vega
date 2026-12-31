#!/usr/bin/env python3
"""December 31: the heavy laser from the side: his far leg was washed out as if one could see through it.
It takes the colours of the near leg (middle and spread of each channel), a touch darker, as far things are."""
import cv2, numpy as np
R = 'art/sheets/heavy-laser.jpg'; a = cv2.imread(R).astype(np.float32); bg = np.median(a[1500:1526, 1200:1800].reshape(-1, 3), 0)
def area(pts):
    m = np.zeros(a.shape[:2], np.uint8); cv2.fillPoly(m, [np.array(pts, np.int32) + (1180, 80)], 1)
    return (m > 0) & (np.abs(a - bg).max(2) > 22)
# Points as seen in the cut-out that begins at 1180, 80.
far = area([(232, 566), (262, 572), (285, 600), (272, 660), (262, 745), (285, 765), (325, 800), (325, 836), (246, 836), (240, 822), (212, 796), (196, 770), (204, 700), (212, 674), (226, 650), (230, 596)])
near = area([(110, 640), (190, 660), (200, 700), (180, 780), (250, 850), (90, 870), (100, 700)])
f, n = a[far], a[near]
new = (a - f.mean(0)) / f.std(0) * n.std(0) * .95 + n.mean(0) * .84
w = cv2.GaussianBlur(far.astype(np.float32), (0, 0), .8)[..., None]
cv2.imwrite(R, (a * (1 - w) + new.clip(0, 255) * w).clip(0, 255).astype(np.uint8), [1, 95])
