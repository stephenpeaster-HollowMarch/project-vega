"""The two parts boss 1 wears in the sword fight, as solid shapes: the torn sleeve on his right arm and the clamp on his left.
parts.py <out folder> writes sleeve.glb and clamp.glb (colours only as a hint for the painter, UV comes later from the painted views)."""
import json, math, struct, sys
import numpy as np
RED, STEEL, DARK, RUST = (.66, .13, .14), (.36, .37, .41), (.13, .13, .15), (.34, .25, .21)
class Shape:
    def __init__(self): self.p, self.c = [], []
    def tri(self, a, b, c, col): self.p += [a, b, c]; self.c += [col] * 3
    def quad(self, a, b, c, d, col): self.tri(a, b, c, col); self.tri(a, c, d, col)
def at(r, a, y): return (r * math.sin(a), y, r * math.cos(a)) # a = 0 looks at us
def drum(s, r0, r1, y0, y1, col, n=32, cap0=None, cap1=None): # y0 above y1
    for k in range(n):
        a, b = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        s.quad(at(r0, a, y0), at(r1, a, y1), at(r1, b, y1), at(r0, b, y0), col)
        if cap0: s.tri((0, y0, 0), at(r0, a, y0), at(r0, b, y0), cap0)
        if cap1: s.tri((0, y1, 0), at(r1, b, y1), at(r1, a, y1), cap1)
def box(s, mid, way, half, col): # way: 3 axes, half: 3 lengths
    ax = [np.array(w, float) * h for w, h in zip(way, half)]; m = np.array(mid, float)
    for k in range(3):
        u, v, w = ax[k], ax[(k + 1) % 3], ax[(k + 2) % 3]
        for g in (1, -1):
            q = [m + g * u + e * v + f * w for e, f in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; q = q if g > 0 else q[::-1]; s.quad(*map(tuple, q), col)
def tube(s, pts, r, col, n=6):
    pts = [np.array(p, float) for p in pts]; rings = []
    for i, p in enumerate(pts):
        d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]; d /= np.linalg.norm(d); u = np.cross(d, (.3, .2, 1)); u /= np.linalg.norm(u); v = np.cross(d, u); rings.append([tuple(p + r * (math.cos(2 * math.pi * k / n) * u + math.sin(2 * math.pi * k / n) * v)) for k in range(n)])
    for a, b in zip(rings, rings[1:]):
        for k in range(n): s.quad(a[k], a[(k + 1) % n], b[(k + 1) % n], b[k], col)
    for k in range(1, n - 1): s.tri(rings[-1][0], rings[-1][k], rings[-1][k + 1], col)
def sleeve():
    s = Shape(); rng = np.random.default_rng(4)
    drum(s, .315, .315, 0, -.10, STEEL, cap0=STEEL); drum(s, .24, .24, .012, 0, STEEL, cap0=STEEL); drum(s, .315, .27, -.10, -.11, DARK); drum(s, .27, .27, -.11, -.72, DARK)
    # five thick plates, each with a ridge, torn below
    edge = [[.00, -.72, .14, -.80, .30, -.93, .46, -.86, .62, -.70, .80, -.80, 1.0, -.66], [.00, -.62, .15, -.74, .38, -1.0, .52, -.95, .70, -.78, .86, -.84, 1.0, -.70], [.00, -.78, .18, -.97, .34, -.90, .50, -.72, .66, -.82, .84, -1.02, 1.0, -.88], [.00, -.80, .16, -.70, .36, -.88, .55, -1.0, .72, -.90, .88, -.74, 1.0, -.78], [.00, -.66, .20, -.86, .42, -.98, .60, -.82, .78, -.90, .90, -.96, 1.0, -.76]]
    top = [[0, -.17, .25, -.12, .30, -.19, .72, -.19, .78, -.12, 1, -.16], [0, -.13, .30, -.13, .36, -.20, 1, -.18], [0, -.18, .6, -.18, .66, -.11, 1, -.14], [0, -.12, .4, -.16, .46, -.21, .8, -.20, 1, -.13], [0, -.16, .2, -.11, .5, -.13, .56, -.19, 1, -.17]]
    for k in range(5):
        a0 = 2 * math.pi * (k - .5) / 5 + .03; a1 = 2 * math.pi * (k + .5) / 5 - .03; U = sorted(set([round(i / 12, 4) for i in range(13)] + edge[k][::2] + top[k][::2])); lean = .02 + .05 * rng.random()
        def skin(u, v, deep):
            y = np.interp(u, top[k][::2], top[k][1::2]) * (1 - v) + np.interp(u, edge[k][::2], edge[k][1::2]) * v; d = -y
            r = .385 + .075 * min(d / .45, 1) + lean * max(d - .5, 0) * 2; flat = math.cos(abs(u - .5) * 2 * math.pi / 5 * .9); r = r * (1 - .55 * (1 - flat) * 1.0) # flatter between the corners, a ridge in the middle
            r += .018 * max(0, 1 - abs(u - .5) * 7); return at(r - deep, a0 + (a1 - a0) * u, y)
        V = [i / 8 for i in range(9)]
        for u0, u1 in zip(U, U[1:]):
            for v0, v1 in zip(V, V[1:]):
                s.quad(skin(u0, v0, 0), skin(u0, v1, 0), skin(u1, v1, 0), skin(u1, v0, 0), RED); s.quad(skin(u0, v0, .055), skin(u1, v0, .055), skin(u1, v1, .055), skin(u0, v1, .055), DARK)
            s.quad(skin(u0, 1, 0), skin(u0, 1, .055), skin(u1, 1, .055), skin(u1, 1, 0), RUST); s.quad(skin(u0, 0, .055), skin(u0, 0, 0), skin(u1, 0, 0), skin(u1, 0, .055), RED)
        for v0, v1 in zip(V, V[1:]): s.quad(skin(0, v0, .055), skin(0, v1, .055), skin(0, v1, 0), skin(0, v0, 0), RUST); s.quad(skin(1, v0, 0), skin(1, v1, 0), skin(1, v1, .055), skin(1, v0, .055), RUST)
    # the broken machine ring inside
    drum(s, .30, .335, -.66, -.72, STEEL); drum(s, .335, .345, -.72, -.97, RUST); drum(s, .345, .29, -.97, -.975, STEEL)
    for k in range(32): a, b = 2 * math.pi * k / 32, 2 * math.pi * (k + 1) / 32; s.quad(at(.29, b, -.975), at(.29, a, -.975), at(.27, a, -.70), at(.27, b, -.70), DARK)
    for k in range(11):
        a = 2 * math.pi * (k + .3) / 11; h = .09 + .05 * rng.random(); w = .045 + .03 * rng.random(); out = (math.sin(a), 0, math.cos(a)); side = (math.cos(a), 0, -math.sin(a)); box(s, at(.35, a, -.86 - .06 * rng.random()), (side, (0, 1, 0), out), (w, h, .028), RUST)
    for k in range(7):
        a = 2 * math.pi * (k + .15) / 7; L = .20 + .14 * rng.random(); bend = .10 * (rng.random() - .3); pts = [at(.335 + bend * (t ** 2), a + .22 * (rng.random() - .5) * t, -.95 - L * t) for t in (0, .2, .45, .7, .9, 1)]; tube(s, pts, .021, STEEL)
    s.p = [(x * 1.06, y * .84, z * 1.06) for x, y, z in s.p] # short and stocky, as on the sheet
    return s
def clamp():
    """A band for a forearm along y, ring radius 1, the disc toward us (+z)."""
    s = Shape(); n = 40; h, t = .33, .16
    for k in range(n):
        a, b = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n; R, r = 1 + t, 1.0
        s.quad(at(R, a, h), at(R, a, -h), at(R, b, -h), at(R, b, h), STEEL); s.quad(at(r, b, h), at(r, b, -h), at(r, a, -h), at(r, a, h), DARK); s.quad(at(r, a, h), at(R, a, h), at(R, b, h), at(r, b, h), STEEL); s.quad(at(r, b, -h), at(R, b, -h), at(R, a, -h), at(r, a, -h), STEEL)
    def disc(r, z0, z1, col, mid=(0, 0), m=40):
        for k in range(m):
            a, b = 2 * math.pi * k / m, 2 * math.pi * (k + 1) / m; p = lambda q, rr, z: (mid[0] + rr * math.cos(q), mid[1] + rr * math.sin(q), z)
            s.quad(p(a, r, z0), p(b, r, z0), p(b, r - .035 * (r > .5), z1), p(a, r - .035 * (r > .5), z1), col); s.tri((mid[0], mid[1], z1), p(a, r - .035 * (r > .5), z1), p(b, r - .035 * (r > .5), z1), col)
    disc(.92, 1.0, 1.30, STEEL)
    for k in range(6): a = 2 * math.pi * (k + .5) / 6; disc(.075, 1.29, 1.335, DARK, (.72 * math.cos(a), .72 * math.sin(a)), 12)
    for side in (-1, 1):
        a = side * 1.28; out = (math.sin(a), 0, math.cos(a)); w = (math.cos(a), 0, -math.sin(a)); box(s, at(1.19, a, 0), (w, (0, 1, 0), out), (.22, .40, .10), STEEL)
    return s
def elbow():
    """The round joint of his right elbow, as at his knees: a hinge along z, radius 1, a grey disc with a slot on each side."""
    s = Shape(); n = 40; p = lambda a, r, z: (r * math.cos(a), r * math.sin(a), z)
    R = [(.60, -1.0), (.66, -.93), (.70, -.86), (.92, -.86), (1.0, -.78), (1.0, -.55), (.90, -.50), (.90, -.24), (.97, -.20), (.97, .20), (.90, .24), (.90, .50), (1.0, .55), (1.0, .78), (.92, .86), (.70, .86), (.66, .93), (.60, 1.0)]
    C = [STEEL, DARK, STEEL, STEEL, STEEL, DARK, DARK, DARK, STEEL, DARK, DARK, DARK, STEEL, STEEL, STEEL, DARK, STEEL]
    for k in range(n):
        a, b = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        for (r0, z0), (r1, z1), c in zip(R, R[1:], C): s.quad(p(a, r0, z0), p(b, r0, z0), p(b, r1, z1), p(a, r1, z1), c)
        s.tri((0, 0, 1.0), p(a, .60, 1.0), p(b, .60, 1.0), STEEL); s.tri((0, 0, -1.0), p(b, .60, -1.0), p(a, .60, -1.0), STEEL)
    for z in (1, -1): box(s, (0, 0, z), ((.8, .6, 0), (-.6, .8, 0), (0, 0, 1)), (.44, .075, .03), DARK)
    return s
def collar():
    """The whole round red collar of his right forearm, along y, radius 1. Its ends are closed by dark rings, the arm goes through."""
    s = Shape(); n = 48; r = [(.80, .62), (.93, .60), (1.0, .50), (1.0, .17), (.955, .13), (.955, -.13), (1.0, -.17), (1.0, -.50), (.93, -.60), (.80, -.62)]
    for (r0, y0), (r1, y1), c in zip(r, r[1:], (STEEL, RED, RED, DARK, STEEL, DARK, RED, RED, STEEL)): drum(s, r0, r1, y0, y1, c, n)
    for k in range(n): a, b = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n; s.tri((0, .55, 0), at(.56, a, .60), at(.56, b, .60), DARK); s.tri((0, -.55, 0), at(.56, b, -.60), at(.56, a, -.60), DARK) # closed, nobody looks through it
    for k in range(n): a, b = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n; s.quad(at(.55, b, .60), at(.55, a, .60), at(.80, a, .62), at(.80, b, .62), DARK); s.quad(at(.55, a, -.60), at(.55, b, -.60), at(.80, b, -.62), at(.80, a, -.62), DARK)
    for k in range(10):
        a = 2 * math.pi * (k + .5) / 10; out = (math.sin(a), 0, math.cos(a)); side = (math.cos(a), 0, -math.sin(a)); box(s, at(.985, a, .335 if k % 2 else -.335), (side, (0, 1, 0), out), (.10, .085, .035), STEEL)
    return s
def save(s, path):
    p = np.array(s.p, '<f4'); c = np.array([list(v) + [1] for v in s.c], '<f4'); f = p.reshape(-1, 3, 3); n = np.cross(f[:, 1] - f[:, 0], f[:, 2] - f[:, 0]); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9; n = np.repeat(n, 3, 0).astype('<f4')
    uv = np.zeros((len(p), 2), '<f4'); parts = [p, n, c, uv]; blob = b''.join(x.tobytes() for x in parts); views, off = [], 0
    for x in parts: views.append({'buffer': 0, 'byteOffset': off, 'byteLength': x.nbytes}); off += x.nbytes
    acc = [{'bufferView': i, 'componentType': 5126, 'count': len(p), 'type': k} for i, k in enumerate(('VEC3', 'VEC3', 'VEC4', 'VEC2'))]; acc[0].update(min=p.min(0).tolist(), max=p.max(0).tolist())
    j = json.dumps({'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': [{'mesh': 0}], 'meshes': [{'primitives': [{'attributes': {'POSITION': 0, 'NORMAL': 1, 'COLOR_0': 2, 'TEXCOORD_0': 3}}]}], 'accessors': acc, 'bufferViews': views, 'buffers': [{'byteLength': len(blob)}]}).encode(); j += b' ' * (-len(j) % 4)
    open(path, 'wb').write(struct.pack('<4sII', b'glTF', 2, 20 + len(j) + 8 + len(blob)) + struct.pack('<I4s', len(j), b'JSON') + j + struct.pack('<I4s', len(blob), b'BIN\0') + blob); print(path, len(p) // 3, 'triangles', np.round(p.min(0), 2), np.round(p.max(0), 2))
if __name__ == '__main__':
    save(sleeve(), sys.argv[1] + '/sleeve.glb'); save(clamp(), sys.argv[1] + '/clamp.glb'); save(collar(), sys.argv[1] + '/collar.glb'); save(elbow(), sys.argv[1] + '/elbow.glb')
