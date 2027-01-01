"""His two golden shoulder spikes are open sheets on the model: from behind one saw a flat plate. Here each gets its closed body,
in the gold it is painted with. spikes.py > tools/art/skin/spikes.json, bake_mesh.gd adds it to the body."""
import json, struct, collections, os
import numpy as np, cv2, scipy.sparse as sp, scipy.sparse.csgraph as cg
from scipy.spatial import ConvexHull
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
d = open(ROOT + '/tools/bridge3d/dreadnought.glb', 'rb').read(); l = struct.unpack('<I', d[12:16])[0]; j, b = json.loads(d[20:20 + l]), d[28 + l:]
def read(i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; t = {5126: '<f4', 5125: '<u4', 5123: '<u2'}[a['componentType']]; n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}[a['type']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); s = v.get('byteStride', 0); w = np.dtype(t).itemsize * n
    if s and s != w: return np.stack([np.frombuffer(b, t, n, o + k * s) for k in range(a['count'])])
    return np.frombuffer(b, t, n * a['count'], o).reshape(-1, n)
m = j['meshes'][0]['primitives'][0]; P = read(m['attributes']['POSITION']).astype(float); UV = read(m['attributes']['TEXCOORD_0']).astype(float); F = read(m['indices']).reshape(-1, 3).astype(int)
im = cv2.cvtColor(cv2.imread(ROOT + '/tools/bridge3d/body_skin.jpg'), cv2.COLOR_BGR2HSV); S = im.shape[0]; c = UV[F].mean(1); px = im[np.clip((c[:, 1] * S).astype(int), 0, S - 1), np.clip((c[:, 0] * S).astype(int), 0, S - 1)].astype(int)
gold = (px[:, 0] >= 12) & (px[:, 0] <= 36) & (px[:, 1] > 80) & (px[:, 2] > 95); mid = P[F].mean(1); _, w = np.unique(np.round(P * 3000).astype(int), axis=0, return_inverse=True); w = w.ravel(); out = []
for side in (1, -1):
    f = np.nonzero(gold & (mid[:, 2] * side > .20) & (mid[:, 1] > .72))[0]; e = w[F[f]]; n = w.max() + 1
    lab = cg.connected_components(sp.coo_matrix((np.ones(len(f) * 2), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 2]])), (n, n)), False)[1][e[:, 0]]; f = f[lab == collections.Counter(lab).most_common(1)[0][0]]
    q = np.unique(np.round(P[F[f]].reshape(-1, 3), 5), axis=0); tip = q[np.argmax(q @ np.array([-.6, .35, .7 * side]))]; base = q[np.linalg.norm(q - tip, axis=1) > .6 * np.linalg.norm(q - tip, axis=1).max()].mean(0)
    thick = base - np.array([-.012, .030, 0]) # the root goes down into the shoulder: a horn, not a plate
    a = np.r_[q, [thick]]; h = ConvexHull(a); o = a.mean(0); area = np.linalg.norm(np.cross(P[F[f][:, 1]] - P[F[f][:, 0]], P[F[f][:, 2]] - P[F[f][:, 0]]), axis=1); bright = f[np.argsort(-area * (px[f, 2] > 170))[:4]]
    for k, s in enumerate(h.simplices):
        t = a[s]; 
        if np.cross(t[1] - t[0], t[2] - t[0]) @ h.equations[k][:3] < 0: t = t[::-1]
        u = UV[F[bright[k % len(bright)]]]; u = u.mean(0) + (u - u.mean(0)) * .7; out.append({'at': (o + (t - o) * .97).round(5).tolist(), 'uv': u.round(5).tolist()})
print(json.dumps(out))
