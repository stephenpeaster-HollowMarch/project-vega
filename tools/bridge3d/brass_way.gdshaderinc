// The way of one empty shell, the same for the brass and for its shadow.
#include "gold.gdshaderinc"
uniform float clock;
const float PULL = 24.0;
const float LASTS = 2.1; // seconds until it is gone
const float RADIUS = 0.085;
float rnd(float n) { return fract(sin(n * 91.3458 + 3.1) * 47453.5453); }
mat3 around(vec3 a, float t) {
 float c = cos(t), s = sin(t), k = 1.0 - c;
 return mat3(vec3(a.x * a.x * k + c, a.x * a.y * k + a.z * s, a.x * a.z * k - a.y * s), vec3(a.x * a.y * k - a.z * s, a.y * a.y * k + c, a.y * a.z * k + a.x * s), vec3(a.x * a.z * k + a.y * s, a.y * a.z * k - a.x * s, a.z * a.z * k + c));
}
// Where it is and how it is turned. Returns its size, nothing before and after.
float way_of(mat4 told, out vec3 p, out mat3 spin) {
 vec3 from = told[3].xyz, push = told[0].xyz;
 float s = clock - told[1].x, seed = told[1].y, size = told[1].z;
 float floor_at = RADIUS * size * 2.0 * 0.9;
 // Three arcs, each lower, then it rolls out.
 float up = push.y, high = max(from.y - floor_at, 0.0);
 float first = (up + sqrt(up * up + 2.0 * PULL * high)) / PULL;
 float down = PULL * first - up;
 float hop1 = down * 0.42, t1 = 2.0 * hop1 / PULL, hop2 = hop1 * 0.36, t2 = 2.0 * hop2 / PULL;
 vec2 flat_way = push.xz;
 float y; vec2 gone; float rolled = 0.0;
 if (s < first) { y = from.y + up * s - 0.5 * PULL * s * s; gone = flat_way * s; }
 else if (s < first + t1) { float u = s - first; y = floor_at + hop1 * u - 0.5 * PULL * u * u; gone = flat_way * (first + 0.55 * u); }
 else if (s < first + t1 + t2) { float u = s - first - t1; y = floor_at + hop2 * u - 0.5 * PULL * u * u; gone = flat_way * (first + 0.55 * t1 + 0.34 * u); }
 else { float u = s - first - t1 - t2; rolled = 1.0 - exp(-u * 4.0); y = floor_at; gone = flat_way * (first + 0.55 * t1 + 0.34 * t2 + 0.055 * rolled); }
 p = vec3(from.x + gone.x, y, from.z + gone.y);
 // It tumbles in the air and slower after every knock, and ends on its side.
 float rest = first + t1 + t2;
 float todo = max(0.0, rest - s);
 float angle = todo * (13.0 + 9.0 * rnd(seed)) * mix(1.0, 0.55, step(first, s));
 vec3 axis = normalize(vec3(rnd(seed + 1.0) - 0.5, rnd(seed + 2.0) - 0.5, 0.35 + rnd(seed + 3.0)));
 float turn = rnd(seed + 4.0) * 6.2831853;
 mat3 lie = around(vec3(0.0, 1.0, 0.0), turn) * around(vec3(0.0, 0.0, 1.0), 1.5707963);
 spin = around(axis, angle) * lie * around(vec3(0.0, 1.0, 0.0), rolled * 5.0);
 return s < 0.0 || s > LASTS ? 0.0 : size * (1.0 - smoothstep(LASTS - 0.25, LASTS, s));
}
